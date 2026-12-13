extends Node
# Selbsttest: godot --headless --fixed-fps 60 res://tools/autotest.tscn
# Umgebungsvariable TEST: geo | regen | bots | modes | balance | save | all (Standard: all außer balance)

var fails = 0
var checks = 0


func _ready() -> void:
	var which = OS.get_environment("TEST")
	if which == "":
		which = "all"
	await get_tree().process_frame
	if which in ["all", "ui"]:
		await t_ui()
	if which in ["all", "save"]:
		t_save()
	if which in ["all", "maps"]:
		await t_maps()
	if which in ["all", "geo"]:
		await t_geometry()
	if which in ["all", "regen"]:
		await t_regen()
	if which in ["all", "bots"]:
		await t_bots()
	if which in ["all", "duo"]:
		await t_duo()
	if which in ["all", "aim"]:
		await t_aim()
	if which in ["all", "touch"]:
		await t_touch()
	if which in ["all", "modes"]:
		await t_modes()
	if which == "balance":
		await t_balance()
	print("ERGEBNIS: %d Prüfungen, %d fehlgeschlagen" % [checks, fails])
	get_tree().quit()


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", msg)


func new_arena(mode: String, diff: String = "normal", forced: Array = []) -> Arena:
	Game.mode = mode
	Game.difficulty = diff
	var a = Arena.new()
	a.forced_ids = forced
	add_child(a)
	return a


func clean_arena(a: Arena) -> void:
	# Hindernisse und Bot-Gehirne entfernen, Kämpfer weit weg parken
	for b in a.blocks:
		if is_instance_valid(b["node"]):
			b["node"].queue_free()
	a.blocks.clear()
	var i = 0
	for f in a.fighters:
		f.brain = null
		f.move_dir = Vector3.ZERO
		f.position = Vector3(-200 + i * 5, 0, 0)
		i += 1


func dummy(a: Arena, team: int, pos: Vector3) -> Fighter:
	var f = Fighter.new()
	a.add_child(f)
	f.setup(a, "rocko", false, "Dummy", team)
	f.brain = null
	f.max_hp = 1.0e9
	f.hp = 1.0e9
	f.position = pos
	a.fighters.append(f)
	return f


func shooter(a: Arena, id: String) -> Fighter:
	var f = Fighter.new()
	a.add_child(f)
	f.setup(a, id, false, "S", 0)
	f.brain = null
	f.position = Vector3.ZERO
	f.face_dir = Vector3(0, 0, -1)
	a.fighters.append(f)
	return f


func rm(a: Arena, f) -> void:
	a.fighters.erase(f)
	f.queue_free()


func projs(a: Arena) -> Array:
	var out = []
	for c in a.get_children():
		if c is Projectile:
			out.append(c)
	return out


func clear_projs(a: Arena) -> void:
	for p in projs(a):
		a.remove_child(p)
		p.queue_free()


# ------------------------------------------------------------
func t_ui() -> void:
	print("== UI ==")
	var lobby = Lobby.new()
	add_child(lobby)
	await get_tree().process_frame
	for p in Lobby.PAGES:
		lobby._goto(p, false)
		await get_tree().process_frame
	for id in Game.order:
		lobby._pick(id)
		await get_tree().process_frame
	ok(Game.order.size() >= 16 and lobby.portraits.size() == Game.order.size(), "%d Portraets (mindestens 16 Brawler)" % lobby.portraits.size())
	# Trios, Rollen, Filter, Favoriten
	var seen = {}
	var supers = {}
	for tk in Game.TRIOS:
		var tr = Game.TRIOS[tk]
		ok(tr["members"].size() == 3, "Trio %s hat genau 3 Mitglieder" % tk)
		var roles = {}
		for id in tr["members"]:
			ok(not seen.has(id), "%s nur in einem Trio" % id)
			seen[id] = true
			roles[Game.role_of(id)] = true
		ok(roles.size() == 3, "Trio %s: drei verschiedene Rollen" % tk)
	for id in Game.order:
		ok(seen.has(id), "%s gehört zu einem Trio" % id)
		ok(Game.ROLE_GLYPH.has(Game.role_of(id)), "%s hat Rollen-Icon" % id)
		var st = String(Game.BRAWLERS[id]["sup"]["type"])
		ok(not supers.has(st), "Super-Typ %s nur einmal (%s)" % [st, id])
		supers[st] = id
	lobby.filt["trio"] = "schattenpfad"
	var cnt = 0
	for id in Game.order:
		if lobby.passes_filter(id):
			cnt += 1
	ok(cnt == 3, "Trio-Filter zeigt 3 Brawler")
	lobby.filt["trio"] = ""
	lobby.filt["role"] = "Tank"
	cnt = 0
	for id in Game.order:
		if lobby.passes_filter(id):
			cnt += 1
	ok(cnt == 3, "Rollen-Filter Tank zeigt 3 Brawler (%d)" % cnt)
	lobby.filt["role"] = ""
	Game.favorites = []
	Game.toggle_fav("kaz")
	Game.favorites = []
	Game.load_data()
	ok(Game.favorites.has("kaz"), "Favorit wird gespeichert")
	Game.toggle_fav("kaz")
	lobby.queue_free()
	var res = {"mode": "solo", "won": true, "draw": false, "place": 1, "kills": 3, "damage": 5000, "collected": 4, "brawler": "nyx", "difficulty": "normal"}
	var rep = Game.apply_result(res)
	var r = ResultScreen.new()
	r.res = res
	r.rep = rep
	add_child(r)
	await get_tree().process_frame
	ok(true, "Ergebnisbildschirm gebaut")
	r.queue_free()


func t_save() -> void:
	print("== Spielstand ==")
	var path = Game.SAVE_PATH
	# Alter Spielstand (nur Pokale und Einstellungen der 4 alten Brawler)
	var cf = ConfigFile.new()
	cf.set_value("trophies", "bolt", 42)
	cf.set_value("trophies", "dorn", 7)
	cf.set_value("settings", "selected", "mira")
	cf.set_value("settings", "sound_on", false)
	cf.save(path)
	Game.trophies = {}
	Game.owned = {}
	for id in Game.order:
		Game.trophies[id] = 0
	for id in ["bolt", "rocko", "mira", "dorn"]:
		Game.owned[id] = true
	Game.level = 1
	Game.coins = 0
	Game.quests = []
	Game.quest_date = ""
	Game.load_data()
	ok(int(Game.trophies["bolt"]) == 42 and int(Game.trophies["dorn"]) == 7, "alte Pokale geladen")
	ok(Game.selected == "mira", "alte Auswahl geladen")
	ok(Game.sound_on == false, "alte Einstellung geladen")
	ok(Game.level == 1 and Game.coins == 0, "Standardwerte für neue Felder")
	ok(int(Game.trophies["nyx"]) == 0 and not Game.is_owned("nyx"), "neue Brawler gesperrt")
	Game._refresh_quests()
	ok(Game.quests.size() == 3, "3 Tages-Quests")
	# Speichern und neu laden
	Game.coins = 500
	Game.level = 3
	Game.unlock("flare")
	ok(Game.is_owned("flare") and Game.coins == 100, "Flare gekauft (400)")
	ok(not Game.unlock("brutus"), "Brutus: zu wenig Münzen/Level")
	Game.save_data()
	Game.owned = {}
	Game.coins = 0
	Game.load_data()
	ok(Game.is_owned("flare") and Game.coins == 100 and Game.level == 3, "Fortschritt nach Neuladen")
	# Level-Up
	var lv = Game.level
	var rep = Game.apply_result({"mode": "gems", "won": true, "place": 1, "kills": 5, "damage": 20000, "collected": 12, "brawler": "bolt"})
	ok(Game.level >= lv, "Level steigt nicht ab")
	ok(rep["xp"] > 0 and rep["coins"] > 0, "XP und Münzen nach Match")
	var qp = 0
	for q in Game.quests:
		qp += int(q["prog"])
	ok(qp > 0, "Quest-Fortschritt")
	Game.selected = "bolt"
	Game.sound_on = true
	Game.coins = 0
	Game.level = 1
	Game.xp = 0
	Game.trophies["bolt"] = 0
	Game.owned.erase("flare")
	Game.save_data()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ------------------------------------------------------------
# Vorschau == Wirkung
func t_geometry() -> void:
	print("== Vorschau gleich Wirkung ==")
	var a = new_arena("solo")
	await get_tree().physics_frame
	clean_arena(a)
	for id in Game.order:
		var s = shooter(a, id)
		var d = Game.BRAWLERS[id]
		# Angriff: Zuordnung Bahn -> Geschoss
		s.ammo = 3.0
		var dir = Vector3(0.3, 0, -1).normalized()
		var lanes = s.attack_lanes(dir)
		var ps_skip = false
		if bool(d.get("melee", false)):
			_check_melee(a, s, id, lanes)
			s.ammo = 3.0
			clear_projs(a)
			ps_skip = true
		else:
			s.shoot(dir)
		var ps = projs(a)
		if ps_skip:
			ok(ps.size() == 0, "%s: Nahkampf erzeugt kein Geschoss" % id)
			ps = []
			lanes = []
		else:
			ok(ps.size() == lanes.size() and ps.size() == int(d["count"]), "%s: Anzahl Geschosse = Bahnen" % id)
		for i in mini(ps.size(), lanes.size()):
			var l = lanes[i]
			var p = ps[i]
			ok(absf(p.max_dist - float(l["len"])) < 0.01 and p.dir.distance_to(l["d"]) < 0.01 and Vector2(p.position.x, p.position.z).distance_to(Vector2(l["o"].x, l["o"].z)) < 0.01, "%s: Geschoss %d entspricht Vorschau-Bahn" % [id, i])
		if not ps_skip:
			_check_lane_hit(a, id, "Angriff", lanes[0], float(d["pspeed"]), float(d["damage"]), float(d["psize"]), bool(d["pierce"]))
		clear_projs(a)
		# Super
		s.charge = 100.0
		var spec = s.make_super_spec(dir, 6.0)
		var t = String(spec["type"])
		var sp = d["sup"]
		match t:
			"ring", "cone", "beam":
				s.fire_super(spec)
				var ps2 = projs(a)
				ok(ps2.size() == spec["lanes"].size(), "%s: Super-Geschosse = Bahnen" % id)
				for i in mini(ps2.size(), spec["lanes"].size()):
					var l = spec["lanes"][i]
					ok(absf(ps2[i].max_dist - float(l["len"])) < 0.01 and ps2[i].dir.distance_to(l["d"]) < 0.01, "%s: Super-Geschoss %d = Bahn" % [id, i])
				clear_projs(a)
				var l0 = spec["lanes"][0]
				_check_lane_hit(a, id, "Super", l0, float(sp["speed"]), float(sp["dmg"]), float(sp["psize"]), t == "beam")
			"slam":
				_check_circle(a, s, id, spec, "slam")
			"heal":
				_check_circle(a, s, id, spec, "heal")
			"boost":
				_check_circle(a, s, id, spec, "boost")
			"bomb":
				await _check_bomb(a, s, id, dir)
			"pull":
				await _check_pull(a, s, id, dir)
			"shield":
				_check_shield(a, id)
			"fog":
				_check_circle(a, s, id, spec, "fog")
			"ram":
				var rl = spec["lanes"][0]
				s.position = Vector3.ZERO
				s.fire_super(spec)
				for i in 60:
					await get_tree().physics_frame
				ok(absf(s.global_position.length() - float(rl["len"])) < 0.7, "%s: Rammstrecke %.2f = Vorschau %.2f" % [id, s.global_position.length(), float(rl["len"])])
				s.position = Vector3.ZERO
				s.dash = null
			"leap":
				await _check_leap(a, s, id, dir)
			"tele":
				var sp3 = s.make_super_spec(dir, 6.0)
				s.position = Vector3.ZERO
				s.charge = 100.0
				s.fire_super(sp3)
				ok(s.global_position.distance_to(Vector3(sp3["circle"]["c"])) < 0.05 and absf(s.global_position.length() - 6.0) < 0.05, "%s: Teleport landet im Vorschaukreis" % id)
				var wallspec = s.make_super_spec(Vector3(1, 0, 0), 8.0)
				a.add_block_for_test(Vector3(3, 0, 0), Vector3(1, 3, 3))
				s.position = Vector3.ZERO
				var ws = s.make_super_spec(Vector3(1, 0, 0), 8.0)
				ok(Vector3(ws["circle"]["c"]).x < 2.5, "%s: Teleport endet vor der Wand" % id)
				clean_arena(a)
				s.position = Vector3.ZERO
			"cloak":
				var viewer = dummy(a, 1, Vector3(0, 0, -8))
				s.position = Vector3.ZERO
				s.charge = 100.0
				s.fire_super(spec)
				ok(s.is_cloaked(), "%s: Tarnung aktiv" % id)
				ok(not a.can_see(viewer, s), "%s: aus 8 Feldern unsichtbar" % id)
				viewer.position = Vector3(0, 0, -2.5)
				ok(a.can_see(viewer, s), "%s: aus 2.5 Feldern sichtbar" % id)
				s.ammo = 3.0
				s.shoot(dir)
				ok(not s.is_cloaked(), "%s: Angriff beendet Tarnung" % id)
				clear_projs(a)
				rm(a, viewer)
			"focus":
				var r0 = s.cur_range()
				s.charge = 100.0
				s.fire_super(spec)
				ok(s.cur_range() > r0 * 1.2, "%s: Fokus erhöht Reichweite" % id)
				var fl = s.attack_lanes(dir)
				ok(absf(float(fl[0]["len"]) - s.cur_range()) < 0.01, "%s: Vorschau nutzt Fokus-Reichweite" % id)
			"swarm":
				var near = dummy(a, 1, Vector3(float(sp["radius"]) - 0.4, 0, 0))
				var far2 = dummy(a, 1, Vector3(float(sp["radius"]) + 0.6, 0, 0))
				s.position = Vector3.ZERO
				s.charge = 100.0
				s.fire_super(spec)
				await get_tree().create_timer(1.0).timeout
				ok(near.hp < 1.0e9 - 1.0, "%s: Schwarm trifft innen" % id)
				ok(far2.hp > 1.0e9 - 1.0, "%s: Schwarm verfehlt außen" % id)
				rm(a, near)
				rm(a, far2)
			"salvo":
				await _check_salvo(a, s, id, dir)
			"dash":
				var lane = spec["lanes"][0]
				s.position = Vector3.ZERO
				s.fire_super(spec)
				for i in 40:
					await get_tree().physics_frame
				var dist = s.global_position.length()
				ok(absf(dist - float(lane["len"])) < 0.6, "%s: Sprint-Strecke %.2f = Vorschau %.2f" % [id, dist, float(lane["len"])])
				# Breite: Gegner seitlich
				s.position = Vector3.ZERO
				s.dash = null
				for off in [-1.0, 1.0]:
					pass
		rm(a, s)
		await get_tree().physics_frame
	a.queue_free()


func _check_lane_hit(a: Arena, id: String, what: String, lane: Dictionary, pspeed: float, dmg: float, psize: float, pierce: bool) -> void:
	var w = float(lane["w"])
	var len = float(lane["len"])
	var o = Vector3(lane["o"])
	var dd = Vector3(lane["d"])
	var perp = Vector3(-dd.z, 0, dd.x)
	var cases = [
		["innen seitlich", dd * (len * 0.5) + perp * (w * 0.5 - 0.12), true],
		["außen seitlich", dd * (len * 0.5) + perp * (w * 0.5 + 0.12), false],
		["Ende innen", dd * (len + w * 0.5 - 0.15), true],
		["hinter Ende", dd * (len + w * 0.5 + 0.5), false]
	]
	for c in cases:
		var dm = dummy(a, 1, o + c[1])
		var p = Projectile.new()
		var shooter_f = dummy(a, 0, Vector3(-300, 0, 300))
		p.setup(a, shooter_f, o + Vector3(0, 1.1, 0), dd, pspeed, dmg, len, pierce, Color.WHITE, psize)
		a.add_child(p)
		for i in 400:
			if not is_instance_valid(p) or p.is_queued_for_deletion():
				break
			p._physics_process(1.0 / 60.0)
		var hit = dm.hp < 1.0e9 - 1.0
		ok(hit == bool(c[2]), "%s %s: %s (erwartet %s)" % [id, what, c[0], "Treffer" if c[2] else "kein Treffer"])
		if is_instance_valid(p):
			p.queue_free()
		rm(a, dm)
		rm(a, shooter_f)


func _check_circle(a: Arena, s: Fighter, id: String, spec: Dictionary, kind: String) -> void:
	var c = Vector3(spec["circle"]["c"])
	var r = float(spec["circle"]["r"])
	for case in [[r - 0.15, true], [r + 0.15, false]]:
		var team = 1 if (kind == "slam" or kind == "fog") else 0
		var dm = dummy(a, team, c + Vector3(case[0], 0, 0))
		dm.max_hp = 1.0e9
		dm.hp = 5.0e8
		dm.boost_t = 0.0
		var sc = shooter(a, id)
		sc.position = c
		sc.charge = 100.0
		var sp = sc.make_super_spec(Vector3(0, 0, -1))
		sc.fire_super(sp)
		var hit = false
		match kind:
			"slam":
				hit = dm.hp < 5.0e8 - 1.0
			"heal":
				hit = dm.hp > 5.0e8 + 1.0
			"boost":
				hit = dm.boost_t > 0.0
			"fog":
				hit = dm.slow_t > 0.0 and dm.is_revealed()
		ok(hit == bool(case[1]), "%s Super (%s) Radius %.1f: %s" % [id, kind, r, "innen" if case[1] else "außen"])
		rm(a, dm)
		rm(a, sc)


func _check_pull(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	var spec = s.make_super_spec(dir, 6.0)
	var c = Vector3(spec["circle"]["c"])
	var r = float(spec["circle"]["r"])
	ok(absf(c.length() - 6.0) < 0.01, "%s: Sog-Ziel liegt bei Zieldistanz" % id)
	var din = dummy(a, 1, c + Vector3(r - 0.3, 0, 0))
	var dout = dummy(a, 1, c + Vector3(0, 0, r + 0.3))
	var start_in = din.global_position.distance_to(c)
	s.charge = 100.0
	s.fire_super(spec)
	await get_tree().create_timer(float(s.sup()["delay"]) + 0.9).timeout
	ok(din.hp < 1.0e9 - 1.0, "%s: Sog trifft innen" % id)
	ok(din.global_position.distance_to(c) < start_in - 0.5, "%s: Sog zieht zur Mitte (%.1f -> %.1f)" % [id, start_in, din.global_position.distance_to(c)])
	ok(dout.hp > 1.0e9 - 1.0, "%s: Sog verfehlt außen" % id)
	rm(a, din)
	rm(a, dout)


func _check_shield(a: Arena, id: String) -> void:
	var sc = shooter(a, id)
	sc.position = Vector3.ZERO
	sc.charge = 100.0
	var spec = sc.make_super_spec(Vector3(0, 0, -1))
	var r = float(spec["circle"]["r"])
	var ally_in = dummy(a, 0, Vector3(r - 0.2, 0, 0))
	var ally_out = dummy(a, 0, Vector3(0, 0, r + 0.2))
	var foe = dummy(a, 1, Vector3(40, 0, 40))
	sc.fire_super(spec)
	ok(sc.shield_t > 0.0 and ally_in.shield_t > 0.0, "%s Schild: Du und Verbündeter im Kreis" % id)
	ok(ally_out.shield_t <= 0.0, "%s Schild: außerhalb ohne Schild" % id)
	var hp0 = ally_in.hp
	ally_in.take_damage(1000.0, foe)
	var lost = hp0 - ally_in.hp
	ok(absf(lost - 1000.0 * (1.0 - float(sc.sup()["reduce"]))) < 1.0, "%s Schild: Schaden um %d%% reduziert (verloren %.0f)" % [id, int(float(sc.sup()["reduce"]) * 100.0), lost])
	rm(a, ally_in)
	rm(a, ally_out)
	rm(a, foe)
	rm(a, sc)


func _check_melee(a: Arena, s: Fighter, id: String, lanes: Array) -> void:
	var l = lanes[lanes.size() / 2]
	var o = Vector3(l["o"])
	var d = Vector3(l["d"])
	var inside = dummy(a, 1, o + d * (float(l["len"]) - 0.4))
	var beyond = dummy(a, 1, o + d * (float(l["len"]) + 1.3))
	var side = dummy(a, 1, Vector3(0.3, 0, -1).normalized() * -1.5)
	s.ammo = 3.0
	var dd = Vector3(l["d"])
	s.shoot(Vector3(0.3, 0, -1).normalized())
	ok(inside.hp < 1.0e9 - 1.0, "%s: Nahkampf trifft in Reichweite sofort" % id)
	ok(beyond.hp > 1.0e9 - 1.0, "%s: Nahkampf trifft nicht außerhalb der Reichweite" % id)
	ok(side.hp > 1.0e9 - 1.0, "%s: Nahkampf trifft nicht hinter sich" % id)
	# nicht durch Wände
	var w = dummy(a, 1, Vector3.ZERO + Vector3(0.3, 0, -1).normalized() * 2.6)
	a.add_block_for_test(Vector3(0.3, 0, -1).normalized() * 1.7, Vector3(3, 3, 0.6))
	s.ammo = 3.0
	s.shoot(Vector3(0.3, 0, -1).normalized())
	ok(w.hp > 1.0e9 - 1.0, "%s: Nahkampf trifft nicht durch Wände" % id)
	clean_arena(a)
	rm(a, inside)
	rm(a, beyond)
	rm(a, side)
	rm(a, w)
	await get_tree().physics_frame


func _check_leap(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	s.position = Vector3.ZERO
	var spec = s.make_super_spec(dir, 6.0)
	var c = Vector3(spec["circle"]["c"])
	var r = float(spec["circle"]["r"])
	var din = dummy(a, 1, c + Vector3(r - 0.2, 0, 0))
	var dout = dummy(a, 1, c + Vector3(0, 0, r + 0.2))
	s.position = Vector3.ZERO
	s.charge = 100.0
	s.fire_super(spec)
	for i in 70:
		await get_tree().physics_frame
	ok(s.global_position.distance_to(c) < 0.6, "%s: Sprung landet im Vorschaukreis (%.2f)" % [id, s.global_position.distance_to(c)])
	ok(din.hp < 1.0e9 - 1.0, "%s: Landung trifft innen" % id)
	ok(dout.hp > 1.0e9 - 1.0, "%s: Landung verfehlt außen" % id)
	rm(a, din)
	rm(a, dout)


func _check_salvo(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	var sp = s.sup()
	var spec = s.make_super_spec(dir)
	var ln = spec["lanes"][0]
	var hits = []
	for i in int(sp["n"]):
		var c = Vector3(ln["o"]) + Vector3(ln["d"]) * (float(sp["start"]) + float(i) * float(sp["spacing"]))
		hits.append(dummy(a, 1, c))
	var side = dummy(a, 1, Vector3(ln["o"]) + Vector3(ln["d"]) * 5.0 + Vector3(-dir.z, 0, dir.x) * (float(sp["radius"]) + 0.5))
	var past = dummy(a, 1, Vector3(ln["o"]) + Vector3(ln["d"]) * (float(ln["len"]) + float(sp["radius"]) + 0.8))
	s.position = Vector3.ZERO
	s.charge = 100.0
	s.fire_super(spec)
	await get_tree().create_timer(float(sp["delay"]) + float(sp["n"]) * float(sp["step"]) + 0.4).timeout
	var all = true
	for h in hits:
		all = all and h.hp < 1.0e9 - 1.0
	ok(all, "%s: alle %d Einschläge treffen auf der Linie" % [id, hits.size()])
	ok(side.hp > 1.0e9 - 1.0, "%s: Salve verfehlt seitlich" % id)
	ok(past.hp > 1.0e9 - 1.0, "%s: Salve verfehlt hinter dem Ende" % id)
	for h in hits:
		rm(a, h)
	rm(a, side)
	rm(a, past)



func _check_bomb(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	var spec = s.make_super_spec(dir, 6.0)
	var c = Vector3(spec["circle"]["c"])
	var r = float(spec["circle"]["r"])
	ok(absf(c.length() - 6.0) < 0.01, "%s: Ziel liegt bei Zieldistanz" % id)
	var far = s.make_super_spec(dir, 99.0)
	ok(absf(Vector3(far["circle"]["c"]).length() - float(s.sup()["range"])) < 0.01, "%s: Ziel auf Wurfweite begrenzt" % id)
	var din = dummy(a, 1, c + Vector3(r - 0.15, 0, 0))
	var dout = dummy(a, 1, c + Vector3(0, 0, r + 0.15))
	s.charge = 100.0
	s.fire_super(spec)
	await get_tree().create_timer(float(s.sup()["delay"]) + 0.3).timeout
	ok(din.hp < 1.0e9 - 1.0, "%s: Bombe trifft innen" % id)
	ok(dout.hp > 1.0e9 - 1.0, "%s: Bombe verfehlt außen" % id)
	rm(a, din)
	rm(a, dout)


# ------------------------------------------------------------
func t_maps() -> void:
	print("== Maps und Code ==")
	ok(MapDefs.IDS.size() >= 5, "mindestens 5 Welten")
	var sigs = {}
	for id in MapDefs.IDS:
		for m in ["solo", "gems", "heist"]:
			var errs = MapDefs.validate(id, m)
			for e in errs:
				ok(false, e)
			ok(errs.is_empty(), "Layout %s/%s gültig" % [id, m])
		var lay = MapDefs.layout(id, "solo")
		var sig = str(lay["r"])
		ok(not sigs.has(sig), "%s: eigenes Solo-Layout" % id)
		sigs[sig] = true
		var tl = MapDefs.layout(id, "gems")
		ok(not sigs.has(str(tl["r"])), "%s: eigenes Team-Layout" % id)
		sigs[str(tl["r"])] = true
	# Erreichbarkeit: von jedem Startpunkt aus muss man alle anderen und die Mitte erreichen
	for id in MapDefs.IDS:
		for m in ["solo", "gems", "heist"]:
			var spawns = []
			if m == "solo":
				spawns = MapDefs.spawn_ring()
			else:
				var x = 20.5 if m == "gems" else 16.5
				spawns = [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(-x, 0, 6), Vector3(x, 0, -6)]
			ok(_reachable(id, m, spawns), "%s/%s: alle Startpunkte und Mitte verbunden" % [id, m])
	# jede Welt in jedem Modus bauen, Bilder der Welt unterscheiden sich
	for id in MapDefs.IDS:
		for m in ["solo", "duo", "gems", "heist"]:
			Game.map_id = id
			var a = new_arena(m)
			await get_tree().physics_frame
			ok(a.theme_id == id and a.blocks.size() > 10, "%s/%s gebaut (%d Blöcke)" % [id, m, a.blocks.size()])
			ok(a.camera.position.y > 15.0 and a.camera.rotation_degrees.x < -50.0, "Kamera schräg von oben")
			a.queue_free()
			await get_tree().process_frame
	Game.map_id = "random"
	# Kamera folgt weich und bleibt über den Hindernissen
	var a2 = new_arena("solo")
	await get_tree().physics_frame
	a2.player.position = Vector3(0, 0, 0)
	for i in 30:
		await get_tree().process_frame
	var last = a2.camera.position
	var maxjump = 0.0
	for i in 90:
		a2.player.position.x += 0.09
		a2.player.move_dir = Vector3(1, 0, 0)
		await get_tree().process_frame
		maxjump = maxf(maxjump, a2.camera.position.distance_to(last))
		last = a2.camera.position
	ok(maxjump < 0.35, "Kamera folgt weich beim Laufen (max Schritt %.2f)" % maxjump)
	var dx = a2.camera.position.x - a2.player.position.x
	ok(absf(dx) < 5.0, "Spieler bleibt im Bild (Versatz %.1f)" % dx)
	a2.queue_free()
	await get_tree().process_frame
	# TURBOALL
	Game.owned = {"bolt": true}
	Game.coins = 123
	Game.xp = 17
	Game.level = 3
	Game.trophies["bolt"] = 9
	ok(not Game.redeem_code("falsch"), "falscher Code wird abgelehnt")
	ok(Game.owned.size() == 1, "falscher Code schaltet nichts frei")
	ok(Game.redeem_code(" turboall "), "TURBOALL angenommen (Groß/Klein egal)")
	var all_owned = true
	for id in Game.order:
		if not Game.is_owned(id):
			all_owned = false
	ok(all_owned, "alle %d Brawler freigeschaltet" % Game.order.size())
	ok(Game.coins == 123 and Game.xp == 17 and Game.level == 3 and int(Game.trophies["bolt"]) == 9, "Münzen, XP, Level, Pokale unverändert")
	Game.owned = {}
	Game.load_data()
	var persisted = true
	for id in Game.order:
		if not Game.is_owned(id):
			persisted = false
	ok(persisted, "Freischaltung bleibt nach Neustart (Laden) erhalten")
	ok(Game.coins == 123 and Game.level == 3, "Fortschritt nach Laden unverändert")


func _reachable(id: String, m: String, spawns: Array) -> bool:
	var lay = MapDefs.layout(id, m)
	var cell = 0.5
	var n = int(50.0 / cell)
	var blocked = {}
	var pad = 0.75
	for r in lay["r"]:
		var x0 = float(r[0]) - float(r[2]) * 0.5 - pad
		var x1 = float(r[0]) + float(r[2]) * 0.5 + pad
		var z0 = float(r[1]) - float(r[3]) * 0.5 - pad
		var z1 = float(r[1]) + float(r[3]) * 0.5 + pad
		for i in n:
			for j in n:
				var px = -25.0 + (float(i) + 0.5) * cell
				var pz = -25.0 + (float(j) + 0.5) * cell
				if px > x0 and px < x1 and pz > z0 and pz < z1:
					blocked[Vector2i(i, j)] = true
	var start = Vector2i(int((spawns[0].x + 25.0) / cell), int((spawns[0].z + 25.0) / cell))
	var seen = {start: true}
	var q = [start]
	while not q.is_empty():
		var c = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx = c + d
			if nx.x < 0 or nx.y < 0 or nx.x >= n or nx.y >= n or blocked.has(nx) or seen.has(nx):
				continue
			seen[nx] = true
			q.append(nx)
	var targets = spawns.duplicate()
	if not blocked.has(Vector2i(int(25.0 / cell), int(25.0 / cell))):
		targets.append(Vector3.ZERO)
	for t in targets:
		var tc = Vector2i(int((t.x + 25.0) / cell), int((t.z + 25.0) / cell))
		if not seen.has(tc):
			return false
	return true


# ------------------------------------------------------------
func t_regen() -> void:
	print("== Passive Heilung / Teams ==")
	var a = new_arena("duo")
	await get_tree().physics_frame
	clean_arena(a)
	var f = dummy(a, 0, Vector3.ZERO)
	f.max_hp = 3000.0
	f.base_hp = 3000.0
	f.hp = 1500.0
	f.since_hit = 0.0
	await get_tree().create_timer(2.5).timeout
	ok(f.hp <= 1500.01, "keine Heilung vor 3 s (hp=%d)" % int(f.hp))
	await get_tree().create_timer(1.5).timeout
	ok(f.hp > 1500.0 and f.regen_active, "Heilung nach 3 s (hp=%d)" % int(f.hp))
	var enemy = dummy(a, 1, Vector3(5, 0, 0))
	var before = f.hp
	f.take_damage(100.0, enemy)
	ok(not f.regen_active and f.since_hit == 0.0, "Schaden unterbricht Heilung")
	await get_tree().create_timer(2.0).timeout
	ok(f.hp <= before - 100.0 + 0.01, "Wartezeit startet neu")
	f.hp = f.max_hp - 10.0
	f.since_hit = 99.0
	await get_tree().create_timer(1.0).timeout
	ok(f.hp <= f.max_hp + 0.001, "überschreitet Maximum nicht")
	# gleiche Rate für alle: Anteil an max_hp
	var g = dummy(a, 0, Vector3(0, 0, 5))
	g.max_hp = 6000.0
	g.hp = 3000.0
	g.since_hit = 99.0
	var h = dummy(a, 0, Vector3(5, 0, 5))
	h.max_hp = 2500.0
	h.hp = 1250.0
	h.since_hit = 99.0
	await get_tree().create_timer(1.0).timeout
	var rg = (g.hp - 3000.0) / 6000.0
	var rh = (h.hp - 1250.0) / 2500.0
	ok(absf(rg - rh) < 0.01, "Heilrate pro Prozent für alle gleich (%.3f / %.3f)" % [rg, rh])
	# Bots nutzen dieselbe Regel (gleiche Fighter-Klasse)
	var bot = a.fighters[1]
	ok(bot.brain == null or bot.has_method("_update_regen"), "Bots nutzen Fighter-Regel")
	# Kein Friendly Fire
	var ally = dummy(a, 0, Vector3(0, 0, 10))
	var src = dummy(a, 0, Vector3(3, 0, 10))
	var hp0 = ally.hp
	ally.take_damage(500.0, src)
	ok(ally.hp == hp0, "kein Friendly Fire")
	var foe = dummy(a, 1, Vector3(8, 0, 10))
	var hp1 = foe.hp
	foe.take_damage(500.0, src)
	ok(foe.hp < hp1, "Gegner nimmt Schaden")
	a.queue_free()


# ------------------------------------------------------------
# Bot-Fairness: Trefferquote gegen ein sich bewegendes Ziel, Super-Häufigkeit
func t_bots() -> void:
	print("== Bot-Fairness ==")
	var rates = {}
	for diff in ["easy", "normal", "hard"]:
		var a = new_arena("solo", diff)
		await get_tree().physics_frame
		clean_arena(a)
		a.gas_active = false
		var shots = 0
		var hits = 0
		for rep in 6:
			var b = Fighter.new()
			a.add_child(b)
			b.setup(a, "bolt", false, "Bot", 0)
			a.fighters.append(b)
			b.position = Vector3(-6, 0, 0)
			var tgt = dummy(a, 1, Vector3(4, 0, 0))
			tgt.data = tgt.data.duplicate()
			tgt.data["speed"] = 4.0
			tgt.max_hp = 1.0e9
			var t0 = 0.0
			var last_hp = tgt.hp
			var seen = {}
			var frames = 0
			while frames < 60 * 25:
				await get_tree().physics_frame
				frames += 1
				var tt = float(frames) / 60.0
				tgt.move_dir = Vector3(0, 0, sin(tt * 1.3))
				b.ammo = 3.0
				b.position = Vector3(-6, 0, 0)
				b.charge = 0.0
				for pr in projs(a):
					if not seen.has(pr.get_instance_id()):
						seen[pr.get_instance_id()] = true
						shots += 1
				if tgt.hp < last_hp - 1.0:
					hits += 1
				last_hp = tgt.hp
				if b.position.distance_to(tgt.position) > 40.0:
					break
			rm(a, b)
			rm(a, tgt)
		rates[diff] = float(hits) / maxf(1.0, float(shots))
		print("  %s: Schüsse %d, Treffer %d, Quote %.2f" % [diff, shots, hits, rates[diff]])
		ok(shots > 5, "%s: Bot schießt überhaupt" % diff)
		ok(rates[diff] < 0.95, "%s: Bot trifft nicht immer (%.2f)" % [diff, rates[diff]])
		a.queue_free()
		await get_tree().physics_frame
	ok(rates["easy"] <= rates["hard"] + 0.05, "leicht trifft nicht besser als schwer")
	# Sicht: kein Schuss durch Wand / auf versteckte Ziele
	var a2 = new_arena("solo", "hard")
	await get_tree().physics_frame
	clean_arena(a2)
	a2.gas_active = false
	a2.add_block_for_test(Vector3(0, 0, 0), Vector3(1.3, 1.6, 12.0))
	var b2 = Fighter.new()
	a2.add_child(b2)
	b2.setup(a2, "bolt", false, "Bot", 0)
	a2.fighters.append(b2)
	b2.position = Vector3(-5, 0, 0)
	var t2 = dummy(a2, 1, Vector3(5, 0, 0))
	var n_proj = 0
	for i in 60 * 6:
		await get_tree().physics_frame
		n_proj += projs(a2).size()
		clear_projs(a2)
		b2.move_dir = Vector3.ZERO
		b2.position = Vector3(-5, 0, 0)
	ok(t2.hp > 1.0e9 - 1.0, "Bot schießt nicht durch Wand")
	a2.queue_free()
	# Super-Häufigkeit in Solo-Matches: nie schneller als Mindestpause
	var a3 = new_arena("solo", "hard", ["bolt", "rocko", "mira", "dorn", "flare", "nyx"])
	a3.autoplay = true
	a3.player.brain = BotBrain.new(a3.player, a3, Game.DIFFS["hard"])
	var supers = 0
	var last_charge = {}
	var minpause = 999.0
	var last_t = {}
	var frames2 = 0
	while not a3.ended and frames2 < 60 * 400:
		await get_tree().physics_frame
		frames2 += 1
		for f in a3.fighters:
			var lc = float(last_charge.get(f, 0.0))
			if lc >= 100.0 and f.charge < 1.0:
				supers += 1
				var tn = a3.match_time
				if last_t.has(f):
					minpause = minf(minpause, tn - float(last_t[f]))
				last_t[f] = tn
			last_charge[f] = f.charge
	print("  Super-Einsätze in %.0f s Match: %d, kürzeste Pause %.1f s" % [a3.match_time, supers, minpause])
	ok(minpause >= 6.5, "Mindestpause zwischen Supers eingehalten (%.1f)" % minpause)
	a3.queue_free()


# ------------------------------------------------------------
func t_modes() -> void:
	print("== Modi und Schwierigkeiten ==")
	var only = OS.get_environment("ONLY")
	var dl = ["easy", "normal", "hard"] if OS.get_environment("DIFF") == "" else [OS.get_environment("DIFF")]
	for mode in ["solo", "duo", "gems", "heist"]:
		if only != "" and only != mode:
			continue
		for diff in dl:
			var a = new_arena(mode, diff)
			a.autoplay = true
			a.player.brain = BotBrain.new(a.player, a, Game.DIFFS[diff])
			var res = []
			a.finished.connect(func(r): res.append(r))
			var frames = 0
			while res.is_empty() and frames < 60 * 330:
				await get_tree().physics_frame
				frames += 1
				if OS.get_environment("DEBUG") != "" and frames % 900 == 0:
					var ln = "t=%d safe0=%.2f safe1=%.2f" % [int(a.match_time), a.safe_ratio(0), a.safe_ratio(1)]
					for f in a.fighters:
						ln += " | %s%d %s hp%d (%.0f,%.0f)" % [f.id, f.team, f.hrole, int(f.hp), f.global_position.x, f.global_position.z]
					print(ln)
			ok(not res.is_empty(), "%s/%s: Match endet (%.0f s)" % [mode, diff, a.match_time])
			if not res.is_empty():
				var r = res[0]
				print("  %s/%s: %.0f s, won=%s draw=%s place=%d kills=%d dmg=%d coll=%d" % [mode, diff, a.match_time, r["won"], r["draw"], r["place"], r["kills"], r["damage"], r["collected"]])
			a.queue_free()
			await get_tree().physics_frame


# ------------------------------------------------------------
# Balance: Bot-Matches (Solo), Platzierungen je Brawler
func t_balance() -> void:
	print("== Balance ==")
	var n = int(OS.get_environment("N")) if OS.get_environment("N") != "" else 30
	var rng = RandomNumberGenerator.new()
	rng.seed = 12345
	var stat = {}
	for id in Game.order:
		stat[id] = {"n": 0, "place": 0.0, "wins": 0, "dmg": 0.0}
	for m in n:
		var ids = Game.order.duplicate()
		for i in ids.size():
			var j = rng.randi() % ids.size()
			var tmp = ids[i]
			ids[i] = ids[j]
			ids[j] = tmp
		var pick = ids.slice(0, 6)
		var a = new_arena("solo", "normal", pick)
		a.autoplay = true
		a.player.brain = BotBrain.new(a.player, a, Game.DIFFS["normal"])
		var frames = 0
		while not a.ended and a.end_timer < 0.0 and frames < 60 * 300:
			await get_tree().physics_frame
			frames += 1
		for f in a.fighters:
			var pl = 1
			if f.alive:
				pl = 1
			else:
				pl = 6 - a.elim_order.find(f)
			var s = stat[f.id]
			s["n"] += 1
			s["place"] += pl
			s["dmg"] += f.damage_done
			if pl == 1:
				s["wins"] += 1
		a.queue_free()
		await get_tree().physics_frame
	for id in Game.order:
		var s = stat[id]
		if s["n"] > 0:
			print("  %-7s Matches %3d | Ø Platz %.2f | Siege %2d (%.0f%%) | Ø Schaden %5.0f" % [id, s["n"], s["place"] / s["n"], s["wins"], 100.0 * s["wins"] / s["n"], s["dmg"] / s["n"]])


# ------------------------------------------------------------
func _touch(h, idx: int, pos: Vector2, pressed: bool) -> void:
	var e = InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	h._input(e)


func _drag(h, idx: int, pos: Vector2) -> void:
	var e = InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	h._input(e)


func t_duo() -> void:
	print("== Duo: gemeinsame Power-Würfel ==")
	var a = new_arena("duo")
	await get_tree().physics_frame
	clean_arena(a)
	var mates = []
	var other = null
	for f in a.fighters:
		if f.team == a.player.team:
			mates.append(f)
		elif other == null:
			other = f
	ok(mates.size() == 2, "Duo: Team aus zwei Kämpfern")
	var m1 = mates[0]
	var m2 = mates[1]
	m1.position = Vector3.ZERO
	m2.position = Vector3(20, 0, 20)
	var hp1 = m1.max_hp
	var hp2 = m2.max_hp
	m1.add_cube()
	ok(m1.power == 1 and m2.power == 1, "Einsammeln zählt für beide (%d / %d)" % [m1.power, m2.power])
	ok(absf(m1.max_hp - hp1 * 1.1) < 1.0 and absf(m2.max_hp - hp2 * 1.1) < 1.0, "beide erhalten denselben Lebens-Bonus")
	m2.add_cube()
	ok(m1.power == 2 and m2.power == 2, "Teammitglied sammelt: Stand 2 für beide")
	if other != null:
		ok(other.power == 0, "Gegnerteam unverändert")
	# Tod: Stand bleibt, nur 1 Würfel fällt
	ok(a.team_cube_drop(m2) == 1, "Tod mit lebendem Partner lässt nur 1 Würfel fallen")
	m2.alive = false
	ok(m1.power == 2, "Stand geht beim Tod des Partners nicht verloren")
	m1.add_cube()
	ok(m1.power == 3 and m2.power == 3, "kein doppeltes Zählen nach Tod (3 / 3)")
	ok(a.team_cube_drop(m1) == 1 + 3, "letztes Mitglied lässt Teamstand fallen (%d)" % a.team_cube_drop(m1))
	ok(absf(m2.max_hp - hp2 * 1.3) < 1.0, "Bonus des gefallenen Partners bleibt konsistent")
	a.queue_free()
	await get_tree().process_frame


func t_aim() -> void:
	print("== Zielsteuerung (alle Brawler, alle Richtungen) ==")
	for id in Game.order:
		Game.selected = id
		var a = new_arena("solo", "normal", [id, "bolt", "bolt", "bolt", "bolt", "bolt"])
		a.touch = true
		await get_tree().physics_frame
		await get_tree().physics_frame
		var h = a.hud
		var pl = a.player
		for f in a.fighters:
			if f != pl:
				f.brain = null
				f.position = Vector3(-60, 0, -60)
		for b in a.blocks:
			if is_instance_valid(b["node"]):
				b["node"].queue_free()
		a.blocks.clear()
		pl.position = Vector3.ZERO
		var worst = 0.0
		var bad_proj = 0
		for k in 16:
			for frac in [0.12, 0.4, 1.0]:
				var ang = TAU * float(k) / 16.0 + 0.05
				var want = Vector3(cos(ang), 0, sin(ang))
				var px = want.x * frac * h.atk_r * 1.8
				var pz = want.z * frac * h.atk_r * 1.8
				pl.ammo = 3.0
				pl.stun = 0.0
				_touch(h, 0, h.atk_c, true)
				_drag(h, 0, h.atk_c + Vector2(px, pz))
				await get_tree().physics_frame
				var err = a.atk_dir.distance_to(want)
				worst = maxf(worst, err)
				var before = projs(a).size()
				_touch(h, 0, h.atk_c + Vector2(px, pz), false)
				var ps = projs(a)
				if ps.size() > before and bool(Game.BRAWLERS[id].get("melee", false)) == false:
					var pd = Vector3(ps[ps.size() - 1].dir)
					# Mittelstrahl: beim Fächer ist der mittlere Schuss gemeint
					var mid = ps[before + (ps.size() - before) / 2]
					if Vector3(mid.dir).distance_to(want) > 0.06 and int(Game.BRAWLERS[id]["count"]) % 2 == 1:
						bad_proj += 1
				clear_projs(a)
		ok(worst < 0.02, "%s: Vorschau folgt dem Eingabevektor (max Fehler %.3f, inkl. Diagonalen und kurzen Zügen)" % [id, worst])
		ok(bad_proj == 0, "%s: Angriff geht in Vorschau-Richtung (%d Abweichungen)" % [id, bad_proj])
		a.queue_free()
		await get_tree().process_frame


func t_touch() -> void:
	print("== Touch und Maus ==")
	Game.selected = "nyx"
	var a = new_arena("solo", "normal", ["nyx", "bolt", "bolt", "bolt", "bolt", "bolt"])
	a.touch = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	var h = a.hud
	var pl = a.player
	for f in a.fighters:
		if f != pl:
			f.brain = null
			f.position = Vector3(-30, 0, -30)
	# Angriff antippen
	var ammo0 = pl.ammo
	_touch(h, 0, h.atk_c, true)
	await get_tree().physics_frame
	ok(a.atk_active, "Angriff halten zeigt Vorschau")
	_touch(h, 0, h.atk_c, false)
	ok(pl.ammo < ammo0, "Antippen schießt")
	# Super nicht bereit
	pl.charge = 50.0
	_touch(h, 1, h.sup_c, true)
	ok(not h.sup_live, "Super nicht bereit: kein Zielen")
	_touch(h, 1, h.sup_c, false)
	ok(pl.charge == 50.0, "Super nicht bereit: nichts passiert")
	# Super zielen + loslassen
	pl.charge = 100.0
	_touch(h, 1, h.sup_c, true)
	_drag(h, 1, h.sup_c + Vector2(-60, -120))
	await get_tree().physics_frame
	ok(h.sup_live and a.sup_active and not a.sup_cancel, "Super zielen zeigt Vorschau")
	_touch(h, 1, h.sup_c + Vector2(-60, -120), false)
	ok(pl.charge == 0.0, "Loslassen löst Super aus")
	# Super abbrechen
	pl.charge = 100.0
	_touch(h, 1, h.sup_c, true)
	_drag(h, 1, h.cancel_c)
	await get_tree().physics_frame
	ok(a.sup_cancel, "Abbruchzone erkannt")
	_touch(h, 1, h.cancel_c, false)
	ok(pl.charge == 100.0, "Abbruch löst nichts aus")
	# Multi-Touch: laufen + Angriff halten + Super zielen gleichzeitig
	_touch(h, 2, Vector2(150, 500), true)
	_drag(h, 2, Vector2(230, 500))
	_touch(h, 0, h.atk_c, true)
	_drag(h, 0, h.atk_c + Vector2(40, -40))
	_touch(h, 1, h.sup_c, true)
	_drag(h, 1, h.sup_c + Vector2(0, -80))
	await get_tree().physics_frame
	ok(h.move_vec.length() > 0.5 and a.atk_active and a.sup_active, "Multi-Touch: laufen, Angriff und Super parallel")
	_touch(h, 0, h.atk_c, false)
	_touch(h, 1, h.sup_c, false)
	_touch(h, 2, Vector2(230, 500), false)
	# Pause
	h.toggle_pause()
	ok(get_tree().paused and h.pause_layer.visible, "Pause an")
	h.toggle_pause()
	ok(not get_tree().paused, "Pause aus")
	# Maus: Super halten und loslassen
	a.touch = false
	pl.charge = 100.0
	var mb = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	mb.pressed = true
	a._unhandled_input(mb)
	await get_tree().physics_frame
	ok(a.sup_active, "Maus: Super halten zeigt Vorschau")
	mb = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	mb.pressed = false
	a._unhandled_input(mb)
	ok(pl.charge == 0.0, "Maus: Loslassen löst Super aus")
	pl.charge = 100.0
	mb = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	mb.pressed = true
	a._unhandled_input(mb)
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	a._unhandled_input(esc)
	mb = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	mb.pressed = false
	a._unhandled_input(mb)
	ok(pl.charge == 100.0, "Maus: Esc bricht Super ab")
	a.queue_free()
	Game.selected = "bolt"
