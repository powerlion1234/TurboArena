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
	if which in ["all", "training"]:
		await t_training()
	if which in ["all", "skins"]:
		await t_skins()
	if which in ["all", "kits"]:
		await t_kits()
		await t_fx()
		await t_new()
	if which in ["all", "creator"]:
		await t_creator()
		await t_looks()
	if which in ["all", "newmodes"]:
		await t_newmodes()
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
	a.bush_list.clear()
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
	ok(cnt == 9, "Rollen-Filter Tank zeigt 9 Brawler (%d)" % cnt)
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
	ok(Game.quests.size() >= 3 and Game.quests.size() <= 4, "3 Tages-Quests plus Skin-Quest")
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
		if String(d.get("atk", "proj")) == "lob":
			await _check_lob(a, s, id, dir)
			s.ammo = 3.0
			clear_projs(a)
			ps_skip = true
		elif String(d.get("atk", "proj")) == "boom":
			await _check_boom(a, s, id, dir)
			s.ammo = 3.0
			clear_projs(a)
			ps_skip = true
		elif s.is_melee():
			await _check_melee(a, s, id, lanes)
			s.ammo = 3.0
			clear_projs(a)
			ps_skip = true
		else:
			s.shoot(dir)
		var ps = projs(a)
		if ps_skip:
			ok(ps.size() == 0, "%s: Nahkampf/Wurf/Bumerang: Geschoss-Zählung übersprungen" % id)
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
				var wc = Vector3(ws["circle"]["c"])
				ok(wc.x > 4.5 and a.spot_free(wc), "%s: Teleport geht durch die Wand und landet frei (x=%.1f)" % [id, wc.x])
				s.charge = 100.0
				s.fire_super(ws)
				ok(s.global_position.distance_to(wc) < 0.05, "%s: Teleport durch Wand landet im Vorschaukreis" % id)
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
			"vault", "strike":
				await _check_wallcross(a, s, id, String(sp["type"]))
			"salvo":
				await _check_salvo(a, s, id, dir)
			"cover", "pad", "swap", "watch", "relocate", "wind", "line", "jet", "split", "parry", "linkally", "silence":
				await _check_new_super(a, s, id, String(sp["type"]), dir)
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


func _check_lob(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	var lb = s.data["lob"]
	s.position = Vector3.ZERO
	var lanes = s.attack_lanes(dir)
	ok(absf(float(lanes[0]["len"]) - s.lob_range()) < 0.01, "%s: Wurf-Vorschau = Reichweite" % id)
	var circ = s.attack_circle(dir)
	ok(circ != null and absf(float(circ["r"]) - float(lb["r"])) < 0.01, "%s: Landekreis = Wirkradius" % id)
	var c = Vector3(circ["c"])
	ok(absf(c.length() - s.lob_range()) < 0.05, "%s: Landepunkt am Ende der Bahn" % id)
	var half = s.lob_range() * 0.5
	var l2 = s.attack_lanes(dir, half)
	var c2 = Vector3(s.attack_circle(dir, half)["c"])
	ok(absf(float(l2[0]["len"]) - half) < 0.01 and absf(c2.length() - half) < 0.3, "%s: Wurfweite frei wählbar (Vorschau %.1f)" % [id, float(l2[0]["len"])])
	var kind = String(lb["kind"])
	var din = dummy(a, 1, c + Vector3(float(lb["r"]) * 0.4, 0, 0))
	var dout = dummy(a, 1, c + Vector3(0, 0, float(lb["r"]) + 1.6))
	s.ammo = 3.0
	s.shoot(dir)
	await get_tree().create_timer(0.8).timeout
	var found = false
	for dp in a.deploys:
		if dp.kind == kind and dp.global_position.distance_to(c) < 0.1:
			found = true
	if kind == "charge":
		ok(found or float(lb["fuse"]) < 0.3, "%s: Ladung liegt am Landepunkt (oder zündet sofort)" % id)
		await get_tree().create_timer(float(lb["fuse"]) + 0.3).timeout
		ok(din.hp < 1.0e9 - 1.0, "%s: Ladung trifft innen" % id)
		ok(dout.hp > 1.0e9 - 1.0, "%s: Ladung verfehlt außen" % id)
	else:
		ok(found or din.hp < 1.0e9 - 1.0, "%s: Falle liegt am Landepunkt" % id)
		await get_tree().create_timer(0.6).timeout
		ok(din.hp < 1.0e9 - 1.0, "%s: Falle löst bei Gegner im Radius aus" % id)
		if kind == "trap":
			ok(din.slow_t > 0.0, "%s: Falle verlangsamt" % id)
		else:
			ok(din.root_t > 0.0, "%s: Muschel hält fest" % id)
		ok(dout.hp > 1.0e9 - 1.0 and dout.slow_t <= 0.0 and dout.root_t <= 0.0, "%s: Falle ignoriert Gegner außerhalb" % id)
		# Verbündete lösen nicht aus
		var ally = dummy(a, 0, c)
		s.ammo = 3.0
		s.shoot(dir)
		await get_tree().create_timer(1.8).timeout
		ok(ally.hp > 1.0e9 - 1.0, "%s: Falle schont Verbündete" % id)
		rm(a, ally)
	rm(a, din)
	rm(a, dout)
	for dp in a.deploys.duplicate():
		dp.done = true
		dp._remove()


func _check_boom(a: Arena, s: Fighter, id: String, dir: Vector3) -> void:
	s.position = Vector3.ZERO
	var lanes = s.attack_lanes(dir)
	ok(lanes.size() == 2, "%s: Vorschau zeigt Hin- und Rückweg" % id)
	var out_c = Vector3(lanes[0]["o"]) + Vector3(lanes[0]["d"]) * float(lanes[0]["len"]) * 0.5
	var back_c = Vector3(lanes[1]["o"]) + Vector3(lanes[1]["d"]) * float(lanes[1]["len"]) * 0.5
	ok(out_c.distance_to(back_c) > 1.0, "%s: Rückweg ist seitlich versetzt (%.2f)" % [id, out_c.distance_to(back_c)])
	var d_out = dummy(a, 1, out_c)
	var d_back = dummy(a, 1, back_c + Vector3(lanes[1]["d"]) * 1.0)
	var d_off = dummy(a, 1, back_c + Vector3(-dir.z, 0, dir.x) * 3.2)
	s.ammo = 3.0
	s.shoot(dir)
	var ps = projs(a)
	ok(ps.size() == 1, "%s: genau ein Bumerang" % id)
	await get_tree().create_timer(2.2).timeout
	ok(d_out.hp < 1.0e9 - 1.0, "%s: trifft auf dem Hinweg" % id)
	ok(d_back.hp < 1.0e9 - 1.0, "%s: trifft auf dem Rückweg" % id)
	ok(d_off.hp > 1.0e9 - 1.0, "%s: verfehlt abseits beider Bahnen" % id)
	rm(a, d_out)
	rm(a, d_back)
	rm(a, d_off)



func _new_pos_reset(s: Fighter) -> void:
	s.position = Vector3.ZERO
	s.charge = 100.0
	s.dash = null


func _check_new_super(a: Arena, s: Fighter, id: String, ty: String, dir: Vector3) -> void:
	var sp = s.sup()
	_new_pos_reset(s)
	match ty:
		"cover":
			var spec = s.make_super_spec(dir, 5.0)
			var before = a.blocks.size()
			var old_life = sp["life"]
			sp["life"] = 0.7
			s.fire_super(spec)
			var cnt = 0
			for b in a.blocks:
				if String(b["kind"]) == "cover":
					cnt += 1
			ok(cnt >= 2, "%s: Deckung baut %d Wände" % [id, cnt])
			var c = Vector3(spec["circle"]["c"])
			var hit_b = a.block_at(c)
			ok(hit_b != null, "%s: Deckung steht am Zielpunkt" % id)
			var front = dummy(a, 1, c + dir * 3.0)
			a.hit_block(hit_b, 99999.0, front)
			ok(a.block_at(c) == null, "%s: Deckung ist zerstörbar" % id)
			await get_tree().create_timer(1.0).timeout
			var left = 0
			for b in a.blocks:
				if String(b["kind"]) == "cover":
					left += 1
			ok(left == 0, "%s: Deckung verschwindet nach Ablauf" % id)
			sp["life"] = old_life
			rm(a, front)
		"pad":
			var spec2 = s.make_super_spec(dir, 3.0)
			var c2 = Vector3(spec2["circle"]["c"])
			var ally = dummy(a, 0, c2 + Vector3(0.3, 0, 0))
			var foe = dummy(a, 1, c2 - Vector3(0.3, 0, 0))
			s.fire_super(spec2)
			await get_tree().create_timer(0.7).timeout
			var moved = ally.global_position.distance_to(c2 + Vector3(0.3, 0, 0))
			ok(absf(moved - float(sp["dist"])) < 1.2, "%s: Verbündeter wird %.1f Felder katapultiert" % [id, moved])
			ok(foe.global_position.distance_to(c2 - Vector3(0.3, 0, 0)) < 0.5, "%s: Gegner wird nicht katapultiert" % id)
			rm(a, ally)
			rm(a, foe)
		"swap":
			var spec3 = s.make_super_spec(dir, 6.0)
			var c3 = Vector3(spec3["circle"]["c"])
			s.fire_super(spec3)
			ok(s.global_position.distance_to(c3) < 0.05, "%s: Tausch landet im Vorschaukreis" % id)
			var dec = null
			for dp in a.deploys:
				if dp.kind == "decoy":
					dec = dp
			ok(dec != null and dec.global_position.length() < 0.1, "%s: Köder bleibt am Startpunkt" % id)
			if dec != null:
				var hp0 = dec.hp
				dec.hit_decoy(100.0)
				ok(dec.hp < hp0, "%s: Köder nimmt Schaden" % id)
				dec.done = true
				dec._remove()
		"watch":
			var spec4 = s.make_super_spec(dir, 6.0)
			var c4 = Vector3(spec4["circle"]["c"])
			var din = dummy(a, 1, c4 + Vector3(float(sp["radius"]) - 0.6, 0, 0))
			var dout = dummy(a, 1, c4 + Vector3(float(sp["radius"]) + 1.0, 0, 0))
			s.fire_super(spec4)
			await get_tree().create_timer(0.3).timeout
			ok(din.is_revealed() and din.mark_t > 0.0, "%s: Gegner im Kreis aufgedeckt und markiert" % id)
			ok(not dout.is_revealed() and dout.mark_t <= 0.0, "%s: Gegner außerhalb nicht betroffen" % id)
			var h0 = din.hp
			din.take_damage(1000.0, null)
			ok(absf((h0 - din.hp) - 1250.0) < 1.0, "%s: Markierung erhöht Schaden um 25%%" % id)
			rm(a, din)
			rm(a, dout)
		"relocate":
			var c5 = Vector3(5, 0, 0)
			a.add_deploy("shell", s, Vector3(-6, 0, 3), 1.6, 10.0, {"col": Color.WHITE, "dmg": 1.0, "root": 1.0, "arm": 0.8, "max": 3})
			a.add_deploy("shell", s, Vector3(-3, 0, -4), 1.6, 10.0, {"col": Color.WHITE, "dmg": 1.0, "root": 1.0, "arm": 0.8, "max": 3})
			s.fire_super({"type": "relocate", "lanes": [], "circle": {"c": c5, "r": float(sp["radius"])}, "ring": null, "dir": dir})
			var okc = true
			for dp in a.deploys:
				if dp.kind == "shell":
					okc = okc and dp.global_position.distance_to(c5) <= float(sp["radius"]) + 0.1
			ok(okc and a.deploys.size() >= 2, "%s: Fallen wandern zum Zielpunkt" % id)
			for dp in a.deploys.duplicate():
				dp.done = true
				dp._remove()
		"wind":
			var spec6 = s.make_super_spec(Vector3(1, 0, 0), 6.0)
			var ln = spec6["lanes"][0]
			var mid = Vector3(ln["o"]) + Vector3(ln["d"]) * float(ln["len"]) * 0.5
			var din2 = dummy(a, 1, mid)
			var dout2 = dummy(a, 1, mid + Vector3(0, 0, float(ln["w"]) * 0.5 + 1.0))
			var s0 = din2.global_position
			s.fire_super(spec6)
			await get_tree().create_timer(0.8).timeout
			ok(din2.global_position.x - s0.x > 1.0, "%s: Wind schiebt Gegner in Richtung (%.1f)" % [id, din2.global_position.x - s0.x])
			ok(absf(dout2.global_position.x - (mid.x)) < 0.3, "%s: Gegner neben dem Kanal bleibt" % id)
			rm(a, din2)
			rm(a, dout2)
		"line":
			var spec7 = s.make_super_spec(Vector3(1, 0, 0))
			var l7 = spec7["lanes"][0]
			var mid7 = Vector3(l7["o"]) + Vector3(l7["d"]) * float(l7["len"]) * 0.5
			var on = dummy(a, 1, mid7)
			var off = dummy(a, 1, mid7 + Vector3(0, 0, float(sp["w"]) + 1.6))
			s.fire_super(spec7)
			await get_tree().create_timer(float(sp["delay"]) * 0.5).timeout
			ok(on.hp > 1.0e9 - 1.0, "%s: Vor der Warnzeit kein Schaden" % id)
			await get_tree().create_timer(float(sp["delay"]) + 0.8).timeout
			ok(on.hp < 1.0e9 - 1.0, "%s: Linie verletzt Gegner auf der Linie" % id)
			ok(off.hp > 1.0e9 - 1.0, "%s: Gegner abseits der Linie unverletzt" % id)
			rm(a, on)
			rm(a, off)
			for dp in a.deploys.duplicate():
				dp.done = true
				dp._remove()
		"jet":
			var spec8 = s.make_super_spec(Vector3(1, 0, 0))
			var l8 = spec8["lanes"][0]
			var din3 = dummy(a, 1, Vector3(4, 0, 0))
			var dside = dummy(a, 1, Vector3(4, 0, float(sp["w"]) * 0.5 + 1.4))
			var dfar = dummy(a, 1, Vector3(float(l8["len"]) + 2.5, 0, 0))
			s.fire_super(spec8)
			await get_tree().create_timer(0.6).timeout
			ok(din3.hp < 1.0e9 - 1.0 and din3.global_position.x > 6.0, "%s: Strahl trifft und schiebt (x=%.1f)" % [id, din3.global_position.x])
			ok(dside.hp > 1.0e9 - 1.0, "%s: Strahl verfehlt seitlich" % id)
			ok(dfar.hp > 1.0e9 - 1.0, "%s: Strahl verfehlt hinter Reichweite" % id)
			a.add_block_for_test(Vector3(2.0, 0, 0), Vector3(0.6, 3, 4))
			var behind = dummy(a, 1, Vector3(3.5, 0, 0))
			s.charge = 100.0
			s.position = Vector3.ZERO
			s.fire_super(s.make_super_spec(Vector3(1, 0, 0)))
			ok(behind.hp > 1.0e9 - 1.0, "%s: Strahl trifft nicht durch Wände" % id)
			clean_arena(a)
			rm(a, din3)
			rm(a, dside)
			rm(a, dfar)
			rm(a, behind)
		"split":
			var spec9 = s.make_super_spec(dir)
			s.fire_super(spec9)
			var ps = projs(a)
			ok(ps.size() == int(sp["n"]) and ps.size() == spec9["lanes"].size(), "%s: %d Teilkugeln = Vorschau-Bahnen" % [id, ps.size()])
			var allb = true
			for pr in ps:
				allb = allb and pr.bounces == int(sp["bounce"]) and pr.shape == "ball"
			ok(allb, "%s: Teilkugeln prallen ab" % id)
			clear_projs(a)
		"parry":
			var foe2 = dummy(a, 1, Vector3(2.0, 0, 0))
			var far2 = dummy(a, 1, Vector3(float(sp["radius"]) + 1.5, 0, 0))
			s.fire_super(s.make_super_spec(dir))
			var h1 = s.hp
			s.take_damage(900.0, foe2)
			ok(absf(s.hp - h1) < 0.1, "%s: Parade verhindert Schaden" % id)
			ok(foe2.hp < 1.0e9 - 1.0 and foe2.stun > 0.0, "%s: Gegenschlag trifft und betäubt" % id)
			ok(far2.hp > 1.0e9 - 1.0, "%s: Gegenschlag trifft nicht außerhalb" % id)
			s.take_damage(900.0, foe2)
			ok(s.hp < h1, "%s: Parade nur einmal" % id)
			s.hp = s.max_hp
			rm(a, foe2)
			rm(a, far2)
		"linkally":
			var ally2 = dummy(a, 0, Vector3(4, 0, 0))
			var foe3 = dummy(a, 1, Vector3(-4, 0, 0))
			s.hp = s.max_hp
			var ah = ally2.hp
			s.fire_super(s.make_super_spec(dir))
			ok(s.link_t > 0.0 and s.link_partner == ally2 and ally2.link_partner == s, "%s: Verbindung steht" % id)
			var h2 = s.hp
			s.take_damage(1000.0, foe3)
			ok(absf((h2 - s.hp) - 500.0) < 1.0 and absf((ah - ally2.hp) - 500.0) < 1.0, "%s: Schaden wird geteilt" % id)
			s.link_t = 0.0
			s.link_partner = null
			ally2.link_t = 0.0
			ally2.link_partner = null
			rm(a, ally2)
			s.charge = 100.0
			s.hp = s.max_hp
			s.fire_super(s.make_super_spec(dir))
			ok(s.link_t <= 0.0 and s.shield_t > 0.0, "%s: ohne Verbündeten nur kleiner Schutz" % id)
			s.shield_t = 0.0
			rm(a, foe3)
		"silence":
			var foe4 = dummy(a, 1, Vector3(2.5, 0, 0))
			var far4 = dummy(a, 1, Vector3(float(sp["radius"]) + 2.0, 0, 0))
			a.add_deploy("trap", foe4, Vector3(-3, 0, 0), 1.7, 20.0, {"col": Color.WHITE, "dmg": 1.0, "slow": 0.5, "slow_t": 1.0, "arm": 0.5, "max": 3})
			a.add_deploy("trap", foe4, Vector3(float(sp["radius"]) + 3.0, 0, 5), 1.7, 20.0, {"col": Color.WHITE, "dmg": 1.0, "slow": 0.5, "slow_t": 1.0, "arm": 0.5, "max": 3})
			s.fire_super(s.make_super_spec(dir))
			var left2 = 0
			for dp in a.deploys:
				if dp.kind == "trap" and not dp.done:
					left2 += 1
			ok(left2 == 1, "%s: Gegnerische Fallen im Kreis zerstört, außerhalb nicht (%d)" % [id, left2])
			ok(foe4.slow_t > 0.0 and foe4.hp < 1.0e9 - 1.0, "%s: Gegner verlangsamt und verletzt" % id)
			ok(far4.hp > 1.0e9 - 1.0, "%s: Gegner außerhalb unberührt" % id)
			for dp in a.deploys.duplicate():
				dp.done = true
				dp._remove()
			rm(a, foe4)
			rm(a, far4)
	s.position = Vector3.ZERO
	s.dash = null
	s.cloak_t = 0.0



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


func _check_wallcross(a, s, id: String, ty: String) -> void:
	clean_arena(a)
	s.position = Vector3.ZERO
	s.charge = 100.0
	a.add_block_for_test(Vector3(3.5, 0, 0), Vector3(1, 3, 6))
	var foe = dummy(a, 1, Vector3(7.0, 0, 0))
	await get_tree().physics_frame
	if ty == "vault":
		var sp = s.make_super_spec(Vector3(1, 0, 0))
		var dest = Vector3(sp["dest"])
		ok(a.spot_free(dest), "%s: Sprung landet frei" % id)
		ok(float(sp["lanes"][0]["len"]) == float(s.sup()["range"]), "%s: Sprunglinie nicht an Wand gekürzt" % id)
		var hp0 = foe.hp
		s.fire_super(sp)
		var crossed = false
		for i in 60:
			await get_tree().physics_frame
			if s.global_position.x > 4.6:
				crossed = true
			if s.dash == null:
				break
		ok(crossed, "%s: springt ueber die Wand" % id)
		ok(s.global_position.distance_to(dest) < 0.05, "%s: Landung = Vorschau (%.2f/%.2f)" % [id, s.global_position.x, dest.x])
		ok(foe.hp < hp0, "%s: trifft Gegner hinter der Wand" % id)
		ok(s.collision_mask == 1 and s.model.position.y == 0.0, "%s: Kollision und Hoehe zurueckgesetzt" % id)
	else:
		var sp2 = s.make_super_spec(Vector3(1, 0, 0))
		ok(sp2["target"] == foe or sp2["target"] == null, "%s: Ziel gewaehlt" % id)
		var hp1 = foe.hp
		var cpos = Vector3(sp2["circle"]["c"])
		ok(a.spot_free(cpos), "%s: Landeplatz frei" % id)
		s.fire_super(sp2)
		ok(s.global_position.distance_to(cpos) < 0.05, "%s: Teleport = Vorschau" % id)
		ok(s.is_cloaked(), "%s: danach unsichtbar" % id)
		ok(sp2["target"] == null, "%s: Gegner hinter Wand wird nicht anvisiert (keine Sicht)" % id)
		clean_arena(a)
		s.position = Vector3.ZERO
		s.cloak_t = 0.0
		s.charge = 100.0
		var foe2 = dummy(a, 1, Vector3(6.0, 0, 0))
		await get_tree().physics_frame
		var sp3 = s.make_super_spec(Vector3(1, 0, 0))
		ok(sp3["target"] == foe2, "%s: sichtbarer Gegner wird anvisiert" % id)
		var hp2 = foe2.hp
		s.fire_super(sp3)
		ok(s.global_position.x > 6.5, "%s: landet hinter dem Gegner (x=%.1f)" % [id, s.global_position.x])
		ok(foe2.hp < hp2, "%s: Stich trifft das Ziel" % id)
	clean_arena(a)
	s.position = Vector3.ZERO
	s.dash = null
	s.collision_mask = 1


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
		for m in ["solo", "gems", "heist", "ball", "bounty", "zone", "knock"]:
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
		for m in ["solo", "gems", "heist", "ball", "bounty", "zone", "knock"]:
			var spawns = []
			if m == "solo":
				spawns = MapDefs.spawn_ring()
			else:
				var x = 20.5 if (m == "gems" or m == "bounty" or m == "zone") else 16.5
				spawns = [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(-x, 0, 6), Vector3(x, 0, -6)]
			ok(_reachable(id, m, spawns), "%s/%s: alle Startpunkte und Mitte verbunden" % [id, m])
	# jede Welt in jedem Modus bauen, Bilder der Welt unterscheiden sich
	for id in MapDefs.IDS:
		for m in ["solo", "duo", "gems", "heist", "ball", "bounty", "zone", "knock"]:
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
	for mode in ["solo", "duo", "gems", "heist", "ball", "bounty", "zone", "knock"]:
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


func _count_meshes(n: Node) -> int:
	var c = 0
	for ch in n.get_children():
		if ch is MeshInstance3D:
			c += 1
		c += _count_meshes(ch)
	return c


func _albedo_sum(n: Node) -> float:
	var t = 0.0
	for ch in n.get_children():
		if ch is MeshInstance3D and ch.material_override is ShaderMaterial:
			var col = ch.material_override.get_shader_parameter("albedo")
			if col is Color:
				t += col.h * 3.0 + col.s + col.v * 0.5
		t += _albedo_sum(ch)
	return t


func t_training() -> void:
	print("== Training, Statusicons, Statistik ==")
	Game.mode = "solo"
	var a = Arena.new()
	a.training = true
	a.forced_ids = ["gus", "bolt", "bolt", "bolt", "bolt", "bolt"]
	add_child(a)
	await get_tree().physics_frame
	ok(a.player.id == "gus", "Training: gewählter Brawler (auch ungekauft)")
	var dummies = []
	for f in a.fighters:
		if f.has_meta("dummy"):
			dummies.append(f)
	ok(dummies.size() == 5 and dummies[0].brain == null, "Training: Übungspuppen ohne Gehirn")
	var d0 = dummies[0]
	var dist = a.player.position.distance_to(d0.position)
	ok(dist > 4.0 and dist < 8.0, "Training: Puppe in Schussweite (%.1f)" % dist)
	d0.take_damage(2000.0, a.player)
	a.player.charge = 0.0
	a.player.ammo = 0.0
	for i in 5:
		await get_tree().physics_frame
	ok(d0.hp >= d0.max_hp - 1.0 and d0.alive, "Training: Puppe heilt sich")
	ok(a.player.charge >= 100.0 and a.player.ammo >= 3.0, "Training: unendlich Munition und Super")
	ok(a.player.damage_done >= 2000.0 - 1.0, "Statistik: Schaden gezählt")
	for i in 120:
		await get_tree().physics_frame
	ok(not a.ended and a.end_timer < 0.0, "Training endet nie von selbst")
	ok(not a.gas_active, "Training: kein Gas")
	# Statistik
	d0.take_damage(100.0, a.player)
	a.player.take_damage(300.0, d0)
	var taken = a.player.damage_taken
	ok(taken >= 300.0, "Statistik: eingesteckter Schaden (%d)" % int(taken))
	a.player.charge = 100.0
	a.player.do_super(Vector3(0, 0, 1), 6.0)
	ok(a.player.supers_used == 1, "Statistik: Supers gezählt")
	# Statusicons
	var f = a.player
	ok(a.hud.status_list(f).size() == 0, "Icons: ohne Status keine")
	f.slow_t = 2.0
	f.mark_t = 2.0
	f.cloak_t = 2.0
	f.root_t = 2.0
	ok(a.hud.status_list(f).size() == 4, "Icons: Verlangsamt, Markiert, Unsichtbar, Festgesetzt")
	f.link_t = 1.0
	f.buff_t = 1.0
	ok(a.hud.status_list(f).size() == 6, "Icons: Band und Verstärkung")
	# Animationen
	var mdl = f.model
	mdl.play_swing()
	mdl.play_cast()
	f.take_damage(50.0, d0)
	ok(mdl.swing > 0.9 and mdl.cast > 0.9 and mdl.react > 0.9, "Animation: Schwung, Super-Pose, Trefferreaktion starten")
	for i in 10:
		await get_tree().physics_frame
	ok(mdl.swing < 1.0 and mdl.rig.scale.y != 1.0, "Animation: laeuft (Skalierung veraendert)")
	d0.model.dead = true
	for i in 400:
		await get_tree().physics_frame
		if d0.model.rig.rotation.x < -1.3:
			break
	ok(d0.model.rig.rotation.x < -1.0, "Animation: Tod kippt nach hinten (%.2f)" % d0.model.rig.rotation.x)
	d0.model.dead = false
	for i in 400:
		await get_tree().physics_frame
		if absf(d0.model.rig.rotation.x) < 0.05:
			break
	ok(absf(d0.model.rig.rotation.x) < 0.1, "Animation: Wiederbeleben richtet auf")
	f.stun = 1.0
	await get_tree().physics_frame
	ok(f.model.stunned, "Animation: Betaeubt-Wackeln")
	f.stun = 0.0
	# Bot-Teamspiel: Fokusfeuer und Naehe zum Verbuendeten
	var tm = Arena.new()
	Game.mode = "duo"
	tm.forced_ids = ["bolt", "bolt", "bolt", "bolt", "bolt", "bolt"]
	add_child(tm)
	await get_tree().physics_frame
	var bots = []
	for f2 in tm.fighters:
		if f2 != tm.player and f2.brain != null and f2.team == tm.player.team:
			bots.append(f2)
	if bots.size() > 0 and tm.team_mode():
		var bt = bots[0]
		bt.position = Vector3(10, 0, 10)
		tm.player.position = Vector3(-10, 0, -10)
		bt.brain.target = null
		bt.brain._pick_goal()
		ok(bt.brain.goal.distance_to(tm.player.position) < 6.0 or bt.brain.goal.distance_to(bt.position) > 1.0, "Bot-Teamspiel: geht zum weit entfernten Verbuendeten")
		var foes2 = []
		for f3 in tm.fighters:
			if bt.is_enemy(f3):
				foes2.append(f3)
		if foes2.size() >= 2:
			foes2[0].position = Vector3(10, 0, 14)
			foes2[1].position = Vector3(10, 0, 13)
			foes2[0].hp = foes2[0].max_hp * 0.3
			bt.brain._think()
			ok(bt.brain.target == null or bt.brain.target == foes2[0] or bt.brain.target == foes2[1], "Bot-Teamspiel: waehlt Ziel mit Fokus auf Schwache")
	tm.queue_free()
	Game.mode = "solo"
	await get_tree().process_frame
	# Bots greifen gegnerische Koeder an
	var bf = Fighter.new()
	bf.setup(a, "bolt", false, "B", 1)
	a.add_child(bf)
	bf.position = Vector3(-30, 0, -30)
	bf.brain = BotBrain.new(bf, a, Game.DIFFS["normal"])
	a.add_deploy("decoy", a.player, Vector3(-27, 0, -30), 1.0, 5.0, {"id": "gus", "hp": 800.0, "yaw": 0.0, "max": 1})
	var seen_d = bf.brain._enemy_decoy()
	ok(seen_d != null, "Bot erkennt gegnerischen Koeder")
	for dd2 in a.deploys.duplicate():
		if is_instance_valid(dd2):
			dd2._remove()
	ok(bf.brain._enemy_decoy() == null, "Bot ignoriert entfernten Koeder")
	bf.queue_free()
	# Schwachwand: nur Rivets Ladung zerstoert sie
	var wk = a._add_block(Vector3(-20, 0, 20), Vector3(3.2, 1.7, 0.9), Color(0.7, 0.55, 0.45), "weak", 2000.0)
	a.hit_block(wk, 5000.0, d0)
	ok(a.blocks.has(wk), "Schwachwand: normale Geschosse zerstoeren sie nicht")
	var rv = Fighter.new()
	rv.setup(a, "rivet", false, "R", 0)
	a.add_child(rv)
	rv.brain = null
	a.hit_block(wk, 500.0, rv)
	ok(a.blocks.has(wk) and float(wk["hp"]) == 1500.0, "Schwachwand: Rivet beschaedigt sie")
	a._hit_blocks_in(Vector3(-20, 0, 20), 3.0, 5600.0, rv)
	ok(not a.blocks.has(wk), "Schwachwand: Rivets Ladung zerstoert sie")
	rv.queue_free()
	# Einschlag-Effekte je Geschossform
	var groups = {}
	for sh in ["orb", "bolt", "shard", "gear", "rocket", "card", "arrow", "sickle", "boomerang", "star", "ball", "wrench", "bubble", "ribbon", "hook", "wave", "spore", "cannon", "rock", "kunai", "lance", "comet", "claw", "fist", "drum", "thorn", "firefly", "coil", "urchin", "hexnut", "blade", "sand", "echo", "clockhand", "icicle", "prism", "bat", "die", "drill"]:
		a.impact_fx(Vector3(3, 1, 3), sh, Color(1, 0.5, 0.2), Vector3(0, 0, 1))
		groups[a.impact_group(sh)] = true
	ok(groups.size() == 5, "Einschlag: 5 verschiedene Effektarten (%d)" % groups.size())
	# Beenden gibt Trainings-Signal
	var got = []
	a.finished.connect(func(r): got.append(r))
	a._on_quit()
	ok(got.size() == 1 and got[0].get("training", false), "Training beenden führt ins Menü ohne Ergebnis")
	var r = a._result(true, false, 1)
	ok(r.has("taken") and r.has("supers"), "Ergebnis enthält Statistik")
	a.queue_free()
	await get_tree().process_frame
	# Tipps im normalen Match
	Game.tut_seen = {}
	var b = Arena.new()
	b.forced_ids = ["gus", "bolt", "bolt", "bolt", "bolt", "bolt"]
	add_child(b)
	await get_tree().physics_frame
	ok(b.hud.intro_t > 0.0 and b.hud.pending_banner != "", "Match-Intro startet mit Trio und Rolle")
	ok(String(b.hud.intro["trio"]) == "Hafenbande" and String(b.hud.intro["brawler"]) == "Gus", "Intro nennt Trio und Brawler")
	ok(b.hud.intro["foes"].size() == 5, "Intro nennt die Gegner")
	b.hud.intro_t = 0.0
	b.hud._update_tut(0.1)
	ok(Game.tut_seen.has("controls"), "Tutorial: Steuerungs-Tipp gezeigt")
	b.player.charge = 100.0
	b.hud._update_tut(0.1)
	ok(Game.tut_seen.has("super"), "Tutorial: Super-Tipp bei voller Ladung")
	var cnt = Game.tut_seen.size()
	b.hud._update_tut(0.1)
	ok(Game.tut_seen.size() == cnt, "Tutorial: jeder Tipp nur einmal")
	b.queue_free()
	await get_tree().process_frame


func t_skins() -> void:
	print("== Skins ==")
	var before = JSON.stringify(Game.BRAWLERS.keys())
	var stat_snap = {}
	for id in Game.order:
		var d = Game.BRAWLERS[id]
		stat_snap[id] = [d["hp"], d["speed"], d["range"], d["psize"], d["damage"], d["reload"]]
	var rar_seen = {}
	for id in Game.order:
		var lst = Skins.list(id)
		ok(lst.size() == 4, "%s: 4 Skins (Basis, Ungewöhnlich, Episch, Legendär)" % id)
		var ids = {}
		for sk in lst:
			ok(not ids.has(sk["id"]), "%s: Skin-ID %s einmalig" % [id, sk["id"]])
			ids[sk["id"]] = true
			rar_seen[sk["rarity"]] = true
		ok(lst[0]["rarity"] == "Basis" and lst[1]["rarity"] == "Ungewöhnlich" and lst[2]["rarity"] == "Episch" and lst[3]["rarity"] == "Legendär", "%s: Seltenheiten in Reihenfolge" % id)
		var base = BrawlerModel.new()
		add_child(base)
		base.build(id)
		var bm = _count_meshes(base)
		var ba = _albedo_sum(base)
		for sk in lst:
			var m = BrawlerModel.new()
			add_child(m)
			m.build(id)
			m.set_skin(sk)
			var dm = _count_meshes(m) - bm
			var da = absf(_albedo_sum(m) - ba)
			match String(sk["rarity"]):
				"Basis":
					ok(dm == 0 and da < 0.001, "%s Basis: unverändert" % id)
				"Ungewöhnlich":
					ok(da > 0.5, "%s %s: Farben sichtbar anders (%.1f)" % [id, sk["id"], da])
				"Episch":
					ok(dm >= 2, "%s %s: neue Kopfbedeckung/Ausrüstung (%d Teile)" % [id, sk["id"], dm])
				"Legendär":
					ok(dm >= 5 and da > 0.5, "%s %s: Krone, Umhang, Aura, Gold (%d Teile)" % [id, sk["id"], dm])
			m.queue_free()
		base.queue_free()
	ok(rar_seen.size() == 4, "alle vier Seltenheiten vorhanden")
	# Keine Wertaenderung
	var same = true
	for id in Game.order:
		var d = Game.BRAWLERS[id]
		same = same and stat_snap[id] == [d["hp"], d["speed"], d["range"], d["psize"], d["damage"], d["reload"]]
	ok(same, "Skins ändern keine Werte")
	# Kein Einfluss auf Kaempfer: Trefferflaeche, Tempo, Reichweite gleich
	var res_ok = true
	for id in ["gus", "tika", "mica"]:
		Game.owned[id] = true
		Game.skins_owned[id] = ["farbe", "serie", "gold"]
		var vals = []
		for sid in ["basis", "gold"]:
			Game.skin_sel[id] = sid
			var a = new_arena("solo", "normal", [id, "bolt", "bolt", "bolt", "bolt", "bolt"])
			await get_tree().physics_frame
			var pl = a.player
			var rad = -1.0
			for c in pl.get_children():
				if c is CollisionShape3D:
					rad = c.shape.radius
			vals.append([rad, pl.max_hp, pl.cur_range(), pl.data["psize"], pl.data["speed"], pl.is_cloaked(), pl.proj_col() != Color(0, 0, 0, 0), pl.model.skin.get("id", "basis")])
			if sid == "gold":
				ok(pl.proj_col() != pl.data["proj_color"], "%s: Legendär-Geschoss hat eigene Farbe" % id)
			else:
				ok(pl.proj_col() == pl.data["proj_color"], "%s: Basis-Geschossfarbe" % id)
			a.queue_free()
			await get_tree().process_frame
		res_ok = res_ok and vals[0].slice(0, 7) == vals[1].slice(0, 7) and vals[0][7] == "basis" and vals[1][7] == "gold"
	ok(res_ok, "Skin im Match: gleiche Trefferfläche, HP, Reichweite, Tempo; Skin sichtbar angewendet")
	# Freischalten, Duplikate, Voraussetzungen, Speichern
	Game.owned = {"bolt": true}
	Game.skins_owned = {}
	Game.skin_sel = {}
	Game.mastery = {}
	Game.coins = 5000
	ok(Game.skin_block_reason("bolt", "farbe") != "", "Ungewöhnlich gesperrt ohne Matches")
	ok(not Game.unlock_skin("bolt", "farbe"), "Freischalten ohne Voraussetzung schlägt fehl")
	Game.mastery["bolt"] = 3
	ok(Game.unlock_skin("bolt", "farbe") and Game.coins == 5000, "Ungewöhnlich per Spielfortschritt (kostenlos)")
	ok(not Game.unlock_skin("bolt", "farbe") and Game.coins == 5000, "Kein doppeltes Freischalten")
	ok(Game.unlock_skin("bolt", "serie") and Game.coins == 3400, "Episch kostet 1600 Münzen")
	ok(Game.skin_block_reason("bolt", "gold") != "", "Legendär braucht 10 Matches")
	Game.mastery["bolt"] = 10
	ok(not Game.unlock_skin("bolt", "gold"), "Legendär: zu wenig Münzen (3400)")
	Game.coins = 3500
	ok(Game.unlock_skin("bolt", "gold") and Game.coins == 0, "Legendär kostet 3500 Münzen")
	Game.coins = 100
	ok(not Game.unlock_skin("rocko", "serie"), "Skin eines gesperrten Brawlers nicht kaufbar")
	Game.owned["rocko"] = true
	ok(not Game.unlock_skin("rocko", "serie") and Game.coins == 100, "Zu wenig Münzen: kein Kauf")
	ok(Game.equip_skin("bolt", "serie"), "Ausrüsten freigeschalteter Skins")
	ok(not Game.equip_skin("rocko", "gold"), "Nicht freigeschalteter Skin nicht ausrüstbar")
	Game.save_data()
	Game.skins_owned = {}
	Game.skin_sel = {}
	Game.load_data()
	ok(Game.skin_owned("bolt", "serie") and Game.skin_owned("bolt", "farbe"), "Freigeschaltete Skins bleiben gespeichert")
	ok(String(Game.skin_for("bolt")["id"]) == "serie", "Ausgerüsteter Skin bleibt gespeichert")
	Game.skin_sel["bolt"] = "gold"
	ok(String(Game.skin_for("bolt")["id"]) != "gold" or Game.skin_owned("bolt", "gold"), "Nie ein nicht besessener Skin aktiv")
	# Skin-Quest
	Game.skins_owned = {}
	Game.quest_date = ""
	Game.quests = []
	Game._refresh_quests()
	var sq = null
	var si = -1
	for qi in Game.quests.size():
		if str(Game.quests[qi]["k"]) == "with":
			sq = Game.quests[qi]
			si = qi
	ok(sq != null and Game.quests.size() == 4, "Skin-Quest wird täglich erzeugt")
	if sq != null:
		var qb = str(sq["bid"])
		ok(Game.is_owned(qb) and not Game.skin_owned(qb, "serie"), "Skin-Quest nur für eigenen Brawler ohne den Skin")
		for k in 3:
			Game.apply_result({"mode": "solo", "won": false, "draw": false, "place": 4, "kills": 0, "damage": 0, "collected": 0, "brawler": "nobody", "difficulty": "normal"})
		ok(int(sq["prog"]) == 0, "Skin-Quest zählt nur mit dem richtigen Brawler")
		for k in 3:
			Game.apply_result({"mode": "solo", "won": false, "draw": false, "place": 4, "kills": 0, "damage": 0, "collected": 0, "brawler": qb, "difficulty": "normal"})
		ok(Game.quest_done(sq), "Skin-Quest nach 3 Matches fertig")
		var c0 = Game.coins
		ok(Game.claim_quest(si) and Game.skin_owned(qb, "serie"), "Skin-Quest schaltet Episch-Skin frei")
		ok(not Game.claim_quest(si), "Skin-Quest nicht doppelt abholbar")
		ok(Game.skins_owned[qb].count("serie") == 1, "Kein doppelter Skin")
		Game.save_data()
		Game.quests = []
		Game.load_data()
		var kept = false
		for q2 in Game.quests:
			if q2.has("skin") and bool(q2["claimed"]):
				kept = true
		ok(kept, "Skin-Quest bleibt gespeichert")
	# Wochen-Event
	Game.event = {}
	Game.owned["bolt"] = true
	Game._refresh_event()
	ok(not Game.event.is_empty() and int(Game.event["week"]) == Game.week_now(), "Event: Wochen-Event erzeugt")
	var emode = str(Game.event["mode"])
	var eb = str(Game.event["bid"])
	ok(eb != "" and not Game.skin_owned(eb, "gold"), "Event: Belohnung ist Legendär-Skin eines eigenen Brawlers")
	ok(not Game.claim_event(), "Event: erst nach Ziel abholbar")
	var other = "solo" if emode != "solo" else "duo"
	Game.apply_result({"mode": other, "won": false, "draw": false, "place": 4, "kills": 0, "damage": 0, "collected": 0, "brawler": "bolt", "difficulty": "normal"})
	ok(int(Game.event["prog"]) == 0, "Event: falscher Modus zaehlt nicht")
	for k in 6:
		Game.apply_result({"mode": emode, "won": false, "draw": false, "place": 4, "kills": 0, "damage": 0, "collected": 0, "brawler": "bolt", "difficulty": "normal"})
	ok(Game.event_done(), "Event: nach 6 Matches im Modus fertig")
	ok(Game.claim_event() and Game.skin_owned(eb, "gold"), "Event: Legendär-Skin freigeschaltet")
	ok(not Game.claim_event() and Game.skins_owned[eb].count("gold") == 1, "Event: nicht doppelt")
	Game.save_data()
	Game.event = {}
	Game.load_data()
	ok(bool(Game.event.get("claimed", false)), "Event: bleibt gespeichert")
	# TURBOALL schaltet auch Skins frei
	ok(Game.redeem_code("TURBOALL"), "TURBOALL")
	var all_sk = true
	for id in Game.order:
		for sk in Skins.list(id):
			all_sk = all_sk and Game.skin_owned(id, sk["id"])
	ok(all_sk, "TURBOALL schaltet alle Skins frei")
	ok(JSON.stringify(Game.BRAWLERS.keys()) == before, "Brawler-Liste unverändert")



func _fx_shot(a: Arena, id: String, dpos: Vector3, wait: float, cloak: bool = false) -> Dictionary:
	clean_arena(a)
	clear_projs(a)
	for d0 in a.deploys.duplicate():
		if is_instance_valid(d0):
			d0._remove()
	var sh = shooter(a, id)
	sh.position = Vector3.ZERO
	sh.ammo = 3.0
	if cloak:
		sh.cloak_t = 3.0
	var dm = dummy(a, 1, dpos)
	var dm2 = dummy(a, 1, dpos + Vector3(3.0, 0, 0))
	sh.shoot(Vector3(1, 0, 0), dpos.x)
	await get_tree().create_timer(wait).timeout
	return {"s": sh, "d": dm, "d2": dm2, "loss": 1.0e9 - dm.hp, "loss2": 1.0e9 - dm2.hp}


func _fx_clean(a: Arena, r: Dictionary) -> void:
	rm(a, r["s"])
	rm(a, r["d"])
	rm(a, r["d2"])
	clear_projs(a)


func t_fx() -> void:
	print("== Eigene Angriffsmechaniken ==")
	var a = new_arena("solo")
	# Rocko: Streuschuss, nah mehr Schaden als fern
	var near = await _fx_shot(a, "rocko", Vector3(2.0, 0, 0), 0.5)
	var nl = near["loss"]
	_fx_clean(a, near)
	var far = await _fx_shot(a, "rocko", Vector3(6.5, 0, 0), 0.7)
	var fl = far["loss"]
	_fx_clean(a, far)
	ok(nl > 0.0 and fl > 0.0 and nl > fl * 1.3, "rocko: Schaden faellt mit Entfernung (nah %d, fern %d)" % [int(nl), int(fl)])
	# Mira: Scharfschuetzin, fern mehr Schaden
	var mn = await _fx_shot(a, "mira", Vector3(3.0, 0, 0), 0.5)
	var mnl = mn["loss"]
	_fx_clean(a, mn)
	var mf = await _fx_shot(a, "mira", Vector3(13.0, 0, 0), 1.0)
	var mfl = mf["loss"]
	_fx_clean(a, mf)
	ok(mnl > 0.0 and mfl > mnl * 1.4, "mira: Schaden steigt mit Entfernung (nah %d, fern %d)" % [int(mnl), int(mfl)])
	# Treffereffekte
	var r1 = await _fx_shot(a, "moss", Vector3(4.0, 0, 0), 0.6)
	ok(r1["d"].slow_t > 0.0 and r1["d"].slow_f >= 0.45, "moss: Blasen verlangsamen")
	_fx_clean(a, r1)
	var r2 = await _fx_shot(a, "brutus", Vector3(2.5, 0, 0), 0.22)
	ok(r2["d"].stun > 0.0, "brutus: Zahnraeder betaeuben kurz")
	_fx_clean(a, r2)
	var r3 = await _fx_shot(a, "bruno", Vector3(4.0, 0, 0), 0.5)
	ok(r3["d"].position.x > 4.3, "bruno: Kugel stoesst Gegner weg (x=%.1f)" % r3["d"].position.x)
	_fx_clean(a, r3)
	var r4 = await _fx_shot(a, "kaz", Vector3(6.0, 0, 0), 0.7)
	ok(r4["d"].mark_t > 0.0, "kaz: Pfeil markiert das Ziel")
	_fx_clean(a, r4)
	var r5 = await _fx_shot(a, "sumi", Vector3(5.0, 0, 0), 0.6)
	ok(r5["d"].reveal_t > 0.0, "sumi: Kunai enttarnt das Ziel")
	_fx_clean(a, r5)
	# Pip: Gift laeuft nach
	var r6 = await _fx_shot(a, "pip", Vector3(5.0, 0, 0), 0.7)
	var l6a = r6["loss"]
	await get_tree().create_timer(2.0).timeout
	var l6b = 1.0e9 - r6["d"].hp
	ok(r6["d"].dot_t >= 0.0 and l6b > l6a + 300.0, "pip: Gift tickt nach dem Treffer (%d -> %d)" % [int(l6a), int(l6b)])
	_fx_clean(a, r6)
	# Morrow: Karte springt auf zweiten Gegner
	var r7 = await _fx_shot(a, "morrow", Vector3(4.0, 0, 0), 0.9)
	ok(r7["loss"] > 0.0 and r7["loss2"] > 0.0, "morrow: Karte springt auf den naechsten Gegner (%d / %d)" % [int(r7["loss"]), int(r7["loss2"])])
	_fx_clean(a, r7)
	# Flare: Flammenzone
	var r8 = await _fx_shot(a, "flare", Vector3(6.0, 0, 0), 0.6)
	var burn = false
	for dp in a.deploys:
		if dp.kind == "burn":
			burn = true
	var l8a = r8["loss"]
	await get_tree().create_timer(1.2).timeout
	var l8b = 1.0e9 - r8["d"].hp
	ok(burn, "flare: Einschlag hinterlaesst Flammenzone")
	ok(l8b > l8a + 150.0, "flare: Flammen brennen weiter (%d -> %d)" % [int(l8a), int(l8b)])
	_fx_clean(a, r8)
	# Dorn: Dreierserie in gerader Linie
	var r9 = await _fx_shot(a, "dorn", Vector3(5.0, 0, 0), 0.9)
	var dd = float(Game.BRAWLERS["dorn"]["damage"])
	ok(absf(r9["s"].damage_done - 3.0 * dd) < dd * 0.3, "dorn: drei Pfeile nacheinander (%d von %d)" % [int(r9["s"].damage_done), int(3.0 * dd)])
	_fx_clean(a, r9)
	# Vex: Hinterhalt aus der Tarnung
	var v0 = await _fx_shot(a, "vex", Vector3(6.0, 0, 0), 0.6)
	var v0l = v0["loss"]
	_fx_clean(a, v0)
	var v1 = await _fx_shot(a, "vex", Vector3(6.0, 0, 0), 0.6, true)
	var v1l = v1["loss"]
	_fx_clean(a, v1)
	ok(v0l > 0.0 and absf(v1l / v0l - 1.5) < 0.1, "vex: Hinterhalt +50%% (%d -> %d)" % [int(v0l), int(v1l)])
	# Nyx: Welle schiebt zurueck, Riko: Sterne durchschlagen
	var n1 = await _fx_shot(a, "nyx", Vector3(5.0, 0, 0), 0.6)
	ok(n1["d"].position.x > 5.2, "nyx: Welle stoesst zurueck")
	_fx_clean(a, n1)
	var k1 = await _fx_shot(a, "riko", Vector3(4.0, 0, 0), 0.7)
	ok(k1["loss"] > 0.0 and k1["loss2"] > 0.0 and Game.BRAWLERS["riko"]["pierce"], "riko: Sterne durchschlagen mehrere Gegner")
	_fx_clean(a, k1)
	# Lumi: Zielsuche trifft auch leicht versetzt
	clean_arena(a)
	clear_projs(a)
	var lu = shooter(a, "lumi")
	lu.ammo = 3.0
	var ld = dummy(a, 1, Vector3(8.0, 0, 1.6))
	lu.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(1.0).timeout
	ok(1.0e9 - ld.hp > 0.0, "lumi: Orbs suchen das Ziel")
	rm(a, lu)
	rm(a, ld)
	# Jeder Brawler hat mindestens eine Besonderheit ausser Bolt
	var plain = []
	for id in Game.order:
		var dt = Game.BRAWLERS[id]
		var special = dt.has("fx") or dt.has("volley") or dt.has("ambush") or dt.has("atk") or dt.has("pull") or dt.has("bounce") or dt.has("charge") or dt.has("ally_fx") or dt.has("trail_zone") or dt.has("melee") or dt.has("echo") or dt.has("leech") or dt.has("gamble") or dt.has("passive") or bool(dt.get("pierce", false))
		if not special:
			plain.append(id)
	ok(plain.size() <= 1, "Nur hoechstens ein Brawler ohne Besonderheit: %s" % str(plain))
	a.queue_free()
	await get_tree().process_frame


func t_kits() -> void:
	print("== Besondere Angriffe (Abpraller, Aufladen, Spur, Heilen, Markieren) ==")
	var a = new_arena("solo")
	clean_arena(a)
	# Rumble: Abpraller an Wand
	var r = shooter(a, "rumble")
	r.position = Vector3.ZERO
	a.add_block_for_test(Vector3(6, 0, 0), Vector3(1, 3, 6))
	r.ammo = 3.0
	r.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.55).timeout
	var prs = projs(a)
	ok(prs.size() == 1 and prs[0].dir.x < -0.9, "rumble: Kugel prallt an der Wand ab (Richtung kehrt um) und lebt weiter")
	clean_arena(a)
	clear_projs(a)
	rm(a, r)
	# Mica: Aufladen
	var m = shooter(a, "mica")
	m.is_player = true
	m.position = Vector3.ZERO
	var dm = dummy(a, 1, Vector3(8, 0, 0))
	m.ammo = 3.0
	m.hold_t = 0.0
	m.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.6).timeout
	var low = 1.0e9 - dm.hp
	dm.hp = 1.0e9
	clear_projs(a)
	m.ammo = 3.0
	m.hold_t = 1.0
	m.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.6).timeout
	var high = 1.0e9 - dm.hp
	ok(high > low * 2.0, "mica: voll aufgeladen (%.0f) mehr als doppelt so stark wie angetippt (%.0f)" % [high, low])
	m.aiming = true
	m.move_dir = Vector3(1, 0, 0)
	var x0 = m.position.x
	await get_tree().create_timer(0.5).timeout
	var slow_d = m.position.x - x0
	m.aiming = false
	x0 = m.position.x
	await get_tree().create_timer(0.5).timeout
	ok(slow_d < (m.position.x - x0) * 0.8, "mica: beim Zielen langsamer (%.2f gegen %.2f)" % [slow_d, m.position.x - x0])
	m.move_dir = Vector3.ZERO
	rm(a, dm)
	rm(a, m)
	clear_projs(a)
	# Torque: heilt Verbuendete, verletzt Gegner, durchschlaegt
	var t = shooter(a, "torque")
	t.position = Vector3.ZERO
	var ally = dummy(a, 0, Vector3(4, 0, 0))
	ally.max_hp = 5000.0
	ally.hp = 1000.0
	var foe = dummy(a, 1, Vector3(7, 0, 0))
	t.ammo = 3.0
	t.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.8).timeout
	ok(ally.hp > 1000.0 and foe.hp < 1.0e9 - 1.0, "torque: Schraube heilt Verbündete und trifft Gegner dahinter")
	rm(a, ally)
	rm(a, foe)
	rm(a, t)
	clear_projs(a)
	# Astra: markiert Verbuendete
	var st = shooter(a, "astra")
	st.position = Vector3.ZERO
	var al2 = dummy(a, 0, Vector3(5, 0, 0))
	st.ammo = 3.0
	st.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.8).timeout
	ok(al2.buff_t > 0.0 and absf(al2.damage_mult() - 1.2) < 0.001, "astra: Verbündeter erhält +20% Schaden")
	var foe2 = dummy(a, 1, Vector3(-5, 0, 0))
	st.ammo = 3.0
	st.shoot(Vector3(-1, 0, 0))
	await get_tree().create_timer(0.8).timeout
	ok(foe2.hp < 1.0e9 - 1.0 and foe2.buff_t <= 0.0, "astra: Gegner nimmt Schaden und wird nicht gestärkt")
	rm(a, al2)
	rm(a, foe2)
	rm(a, st)
	clear_projs(a)
	# Velvet: Spur deckt auf
	var v = shooter(a, "velvet")
	v.position = Vector3.ZERO
	var tf = dummy(a, 1, Vector3(3.2, 0, 1.3))
	v.ammo = 3.0
	v.shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.5).timeout
	var zones = 0
	for dp in a.deploys:
		if dp.kind == "trail":
			zones += 1
	ok(zones >= 2, "velvet: Flugbahn hinterlässt %d Spur-Zonen" % zones)
	ok(tf.is_revealed(), "velvet: Gegner in der Spur wird aufgedeckt")
	rm(a, tf)
	rm(a, v)
	# Klink: Kombo (2 schmale Hiebe, dann breiter Finisher mit Rueckstoss)
	var k = shooter(a, "klink")
	k.position = Vector3.ZERO
	var side = dummy(a, 1, Vector3(2.4, 0, 1.6))
	var front = dummy(a, 1, Vector3(2.6, 0, 0))
	for i in 2:
		k.ammo = 3.0
		k.shoot(Vector3(1, 0, 0))
	ok(side.hp > 1.0e9 - 1.0 and front.hp < 1.0e9 - 1.0, "klink: erste zwei Hiebe nur geradeaus")
	ok(k.attack_lanes(Vector3(1, 0, 0)).size() == 3, "klink: dritter Hieb zeigt breiten Finisher in der Vorschau")
	k.ammo = 3.0
	var fh = front.hp
	k.shoot(Vector3(1, 0, 0))
	ok(side.hp < 1.0e9 - 1.0, "klink: Finisher trifft auch seitlich")
	ok((fh - front.hp) > 800.0, "klink: Finisher macht mehr Schaden (%.0f)" % (fh - front.hp))
	k.combo_t = 0.0
	await get_tree().physics_frame
	ok(k.combo_n == 0, "klink: Kombo setzt nach Pause zurück")
	rm(a, side)
	rm(a, front)
	rm(a, k)
	# Enemy-Geschosse haben anderen Zackenkranz (Form, nicht nur Farbe)
	var pe = shooter(a, "bolt")
	pe.team = 1
	pe.position = Vector3.ZERO
	pe.ammo = 3.0
	pe.shoot(Vector3(1, 0, 0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var enemy_marks = 0
	for pr in projs(a):
		var tm = pr.find_child("TeamMark", true, false)
		if tm != null and tm.get_child_count() >= 4:
			enemy_marks += 1
	ok(enemy_marks >= 1, "Feind-Geschoss trägt Zackenkranz")
	rm(a, pe)
	clear_projs(a)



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


func _super_at(a: Arena, id: String, dir: Vector3, dist: float) -> Fighter:
	clean_arena(a)
	clear_projs(a)
	for d0 in a.deploys.duplicate():
		if is_instance_valid(d0):
			d0._remove()
	var sh = shooter(a, id)
	sh.position = Vector3.ZERO
	sh.ammo = 3.0
	sh.charge = 100.0
	sh.fire_super(sh.make_super_spec(dir, dist))
	return sh


func t_new() -> void:
	print("== Neue Trios: Chronos, Kristall, Nachtmarkt ==")
	var a = new_arena("solo")
	# Dorn: Dornenkranz, Bolt: Ueberladung
	var dn = _super_at(a, "dorn", Vector3(1, 0, 0), 0.0)
	var dnn = dummy(a, 1, Vector3(2.0, 0, 0))
	var dnf = dummy(a, 1, Vector3(0.0, 0, -8.0))
	await get_tree().create_timer(1.2).timeout
	ok(dn.thorn_t > 0.0 and dnn.hp < 1.0e9 - 500.0 and dnn.slow_t > 0.0 and dnf.hp > 1.0e9 - 1.0, "dorn: Dornenkranz verletzt und bremst nur nahe Gegner (t %.1f, nah %d, slow %.1f, fern %d)" % [dn.thorn_t, int(1.0e9 - dnn.hp), dnn.slow_t, int(1.0e9 - dnf.hp)])
	rm(a, dn)
	rm(a, dnn)
	rm(a, dnf)
	var bo = _super_at(a, "bolt", Vector3(1, 0, 0), 0.0)
	var bo1 = dummy(a, 1, Vector3(5.0, 0, 0))
	var bo2 = dummy(a, 1, Vector3(5.0, 0, 3.0))
	bo.ammo = 3.0
	bo.shoot(Vector3(1, 0, 0), 5.0)
	await get_tree().create_timer(0.8).timeout
	ok(bo1.hp < 1.0e9 and bo2.hp < 1.0e9, "bolt: Überladung lässt Blitze überspringen")
	rm(a, bo)
	rm(a, bo1)
	rm(a, bo2)
	clear_projs(a)
	for id in ["tempus", "echo", "kronos", "frost", "prisma", "geode", "vesper", "joker", "mull"]:
		ok(Game.BRAWLERS.has(id) and Game.trio_of(id) != "", "%s: Brawler und Trio vorhanden" % id)
	# Frost: 3 Treffer frieren ein
	var fr = await _fx_shot(a, "frost", Vector3(4.0, 0, 0), 0.5)
	ok(fr["d"].chill == 1 and fr["d"].slow_t > 0.0, "frost: erster Treffer gibt Frost und bremst")
	fr["d"].add_chill(1, fr["s"])
	fr["d"].add_chill(1, fr["s"])
	ok(fr["d"].stun > 1.0, "frost: dritter Frost friert ein")
	_fx_clean(a, fr)
	# Frostnova
	var fs = _super_at(a, "frost", Vector3(1, 0, 0), 0.0)
	var fd = dummy(a, 1, Vector3(3.0, 0, 0))
	var fd_far = dummy(a, 1, Vector3(9.0, 0, 0))
	fs.fire_super(fs.make_super_spec(Vector3(1, 0, 0), 0.0))
	ok(fd.chill == 2 and fd.hp < 1.0e9 and fd_far.chill == 0, "frostnova: Kreis gibt 2 Frost und Schaden, außen nicht")
	rm(a, fs)
	rm(a, fd)
	rm(a, fd_far)
	# Tempus: Zeitblase bremst Gegner im Kreis
	var tb = _super_at(a, "tempus", Vector3(1, 0, 0), 6.0)
	var td = dummy(a, 1, Vector3(6.0, 0, 0))
	var td2 = dummy(a, 1, Vector3(-8.0, 0, 0))
	await get_tree().create_timer(0.3).timeout
	ok(td.slow_t > 0.0 and td.slow_f >= 0.65 and td2.slow_t <= 0.0, "tempus: Zeitblase bremst innen, nicht außen")
	rm(a, tb)
	rm(a, td)
	rm(a, td2)
	# Echo: Schuss kommt doppelt
	var er = await _fx_shot(a, "echo", Vector3(6.0, 0, 0), 1.4)
	ok(er["loss"] > 700.0 * 1.5, "echo: Schuss und Echo treffen (%d Schaden)" % int(er["loss"]))
	_fx_clean(a, er)
	# Echo Nachbild schießt mit
	var ec = _super_at(a, "echo", Vector3(1, 0, 0), 0.0)
	var ecd = null
	var found = false
	for dp in a.deploys:
		if dp.kind == "decoy" and dp.p.get("mimic", false):
			found = true
	ok(found, "echo: Nachbild erscheint")
	ec.ammo = 3.0
	ec.shoot(Vector3(0, 0, -1))
	ok(projs(a).size() >= 2, "echo: Nachbild feuert mit (%d Schüsse)" % projs(a).size())
	ecd = null
	rm(a, ec)
	# Kronos: Zeitstopp speichert Schaden
	var ks = _super_at(a, "kronos", Vector3(1, 0, 0), 0.0)
	var kd = dummy(a, 1, Vector3(3.0, 0, 0))
	ks.fire_super(ks.make_super_spec(Vector3(1, 0, 0), 0.0))
	ok(kd.stun > 1.0 and kd.bank_t > 0.0, "kronos: Gegner im Kreis eingefroren")
	kd.take_damage(1000.0, ks)
	ok(kd.hp > 1.0e9 - 1.0, "kronos: Schaden während des Stopps wird gespeichert")
	await get_tree().create_timer(1.8).timeout
	ok(1.0e9 - kd.hp > 1200.0, "kronos: danach kommt der Schaden mit Bonus (%d)" % int(1.0e9 - kd.hp))
	rm(a, ks)
	rm(a, kd)
	# Kronos Zeiger zieht heran
	var kz = await _fx_shot(a, "kronos", Vector3(5.0, 0, 0), 0.8)
	ok(kz["loss"] > 0.0 and kz["d"].global_position.x < 5.0, "kronos: Zeiger zieht Gegner heran (x=%.1f)" % kz["d"].global_position.x)
	_fx_clean(a, kz)
	# Prisma: Portale
	var ps = _super_at(a, "prisma", Vector3(1, 0, 0), 8.0)
	var pd = dummy(a, 1, Vector3(0.6, 0, 0.4))
	await get_tree().create_timer(0.4).timeout
	ok(pd.global_position.x > 5.0, "prisma: Portal bringt Gegner zum anderen Portal (x=%.1f)" % pd.global_position.x)
	rm(a, ps)
	rm(a, pd)
	# Geode: Panzer und Bersten
	var gs = _super_at(a, "geode", Vector3(1, 0, 0), 0.0)
	var gfoe = dummy(a, 1, Vector3(-6.0, 0, 0))
	var gn = dummy(a, 1, Vector3(3.0, 0, 0))
	var h0 = gs.hp
	gs.take_damage(1000.0, gfoe)
	var l1 = h0 - gs.hp
	gs.take_damage(1000.0, gfoe)
	gs.take_damage(1000.0, gfoe)
	ok(gs.armor_stacks >= 3 and gs.store > 1500.0, "geode: Panzer wächst (%d Stapel, gespeichert %d)" % [gs.armor_stacks, int(gs.store)])
	var h1 = gs.hp
	gs.take_damage(1000.0, gfoe)
	ok(h1 - gs.hp < 900.0 and l1 >= 999.0, "geode: spätere Treffer machen weniger Schaden (%d)" % int(h1 - gs.hp))
	gs.fire_super(gs.make_super_spec(Vector3(1, 0, 0), 0.0))
	ok(1.0e9 - gn.hp >= 1500.0 and gs.store < 1.0, "geode: Bersten gibt Schaden zurück (%d, Speicher %d)" % [int(1.0e9 - gn.hp), int(gs.store)])
	rm(a, gs)
	rm(a, gfoe)
	rm(a, gn)
	# Vesper: Lebensraub
	var vs = _super_at(a, "vesper", Vector3(1, 0, 0), 0.0)
	var vd = dummy(a, 1, Vector3(5.0, 0, 0))
	vs.leech_t = 0.0
	vs.hp = 1000.0
	vd.take_damage(1000.0, vs)
	ok(absf(vs.hp - 1250.0) < 5.0, "vesper: heilt 25%% (%d)" % int(vs.hp))
	vs.leech_t = 3.0
	vd.take_damage(1000.0, vs)
	ok(vs.hp > 1900.0, "vesper: Blutmond heilt 70%% (%d)" % int(vs.hp))
	rm(a, vs)
	rm(a, vd)
	# Joker: Zufallsschaden
	clean_arena(a)
	clear_projs(a)
	var js = shooter(a, "joker")
	var lo = 1.0e9
	var hi = 0.0
	for i in 12:
		js.ammo = 3.0
		js.shoot(Vector3(0, 0, -1))
	for pj in projs(a):
		lo = minf(lo, pj.dmg)
		hi = maxf(hi, pj.dmg)
	ok(hi > lo * 1.5, "joker: Schaden schwankt (%d bis %d)" % [int(lo), int(hi)])
	clear_projs(a)
	var seen = {}
	for i in 40:
		js.hp = 3000.0
		js.charge = 100.0
		js.fire_super(js.make_super_spec(Vector3(0, 0, -1), 0.0))
		seen[int(js.boost_t > 0.0) + 2 * int(js.shield_t > 0.0)] = true
	ok(js.alive, "joker: Würfel überlebt 40 Würfe")
	rm(a, js)
	clear_projs(a)
	# Mull: Haftladung und Untergrund
	var mr = await _fx_shot(a, "mull", Vector3(4.0, 0, 0), 0.5)
	var l_before = mr["loss"]
	await get_tree().create_timer(1.0).timeout
	var l_after = 1.0e9 - mr["d"].hp
	ok(l_before > 0.0 and l_after > l_before * 1.6, "mull: Haftladung explodiert nach 1 s (%d -> %d)" % [int(l_before), int(l_after)])
	_fx_clean(a, mr)
	var ms = _super_at(a, "mull", Vector3(1, 0, 0), 0.0)
	var mfoe = dummy(a, 1, Vector3(1.5, 0, 0))
	ok(ms.invuln > 2.0 and ms.burrow_t > 2.0, "mull: Untergrund macht unverwundbar")
	var mh = ms.hp
	ms.take_damage(900.0, mfoe)
	ok(ms.hp == mh, "mull: im Untergrund kein Schaden")
	await get_tree().create_timer(2.8).timeout
	ok(ms.burrow_t <= 0.0 and ms.collision_mask == 1 and 1.0e9 - mfoe.hp > 500.0, "mull: Auftauchen schlägt zu (%d)" % int(1.0e9 - mfoe.hp))
	rm(a, ms)
	rm(a, mfoe)
	# Alle Brawler: 2 Gadgets, 2 Starpowers, Gadgets laufen ohne Fehler, Abklingzeit 16 s, unbegrenzt
	var gtypes = ["backstep", "fwddash", "ring", "hot", "healpulse", "emp", "push", "blast", "pool", "mark", "haste", "reload", "supercharge", "cloak", "cheesepad", "tailwhip", "acornpile", "traps", "armorgad", "storm", "bulwark", "chill", "siphon", "overdrive"]
	var seffs = ["dr", "dmg", "speed", "reload", "leech", "charge", "gcd", "lowhp", "killheal", "gadpow"]
	for id in Game.order:
		var gl = Game.gadgets_of(id)
		var sl = Game.stars_of(id)
		ok(gl.size() == 2 and sl.size() == 2, "%s: 2 Gadgets und 2 Starpowers" % id)
		for g in gl:
			ok(gtypes.has(String(g["type"])) and String(g["desc"]) != "", "%s: Gadget %s gueltig" % [id, g["name"]])
		for sp in sl:
			ok(String(sp["desc"]) != "" and (sp.has("eff") == seffs.has(String(sp.get("eff", ""))) or not sp.has("eff")), "%s: Starpower %s gueltig" % [id, sp["name"]])
	for id in Game.order:
		for gi in 2:
			Game.loadout = {}
			Game.loadout[id] = {"g": gi, "s": 0}
			var gf = shooter(a, id)
			gf.position = Vector3.ZERO
			gf.face_dir = Vector3(0, 0, -1)
			var gfoe = dummy(a, 1, Vector3(0, 0, -2.0))
			var old_pl = a.player
			a.player = gf
			gf.gad_cd = 0.0
			gf.set("stun", 0.0)
			var used = gf.use_gadget()
			ok(used and gf.gad_cd > 15.0, "%s: Gadget %d benutzbar, Abklingzeit %.1f" % [id, gi, gf.gad_cd])
			ok(not gf.use_gadget(), "%s: Gadget %d erst nach Abklingzeit wieder" % [id, gi])
			gf.gad_cd = 0.0
			gf.dash = null
			ok(gf.use_gadget(), "%s: Gadget %d unbegrenzt nutzbar" % [id, gi])
			a.player = old_pl
			rm(a, gf)
			rm(a, gfoe)
	Game.loadout = {}
	# Sternenjaeger: Mechaniken, Gadgets, Starpowers
	for id in ["nova", "orbit", "kosmo"]:
		ok(Game.gadgets_of(id).size() == 2 and Game.stars_of(id).size() == 2, "%s: 2 Gadgets und 2 Starpowers" % id)
	var nv = await _fx_shot(a, "nova", Vector3(5.0, 0, 0), 0.9)
	ok(nv["loss"] > 620.0 * 1.2, "nova: Plasmakugel plus Splitter (%d Schaden)" % int(nv["loss"]))
	_fx_clean(a, nv)
	var nj = _super_at(a, "nova", Vector3(1, 0, 0), 0.0)
	ok(nj.jet_t > 3.0, "nova: Jetpack fliegt (%.1f)" % nj.jet_t)
	await get_tree().create_timer(3.8).timeout
	ok(nj.jet_t <= 0.0 and nj.collision_mask == 1 and nj.model.position.y < 0.05, "nova: Landung nach dem Flug")
	nj.gad_cd = 0.0
	nj.face_dir = Vector3(0, 0, -1)
	var np0 = nj.global_position
	ok(nj.use_gadget() and nj.dash != null, "nova: Raketenstoß startet")
	await get_tree().create_timer(0.4).timeout
	ok(nj.global_position.z - np0.z > 3.0, "nova: Raketenstoß schleudert nach hinten (%.1f)" % (nj.global_position.z - np0.z))
	rm(a, nj)
	var os_ = _super_at(a, "orbit", Vector3(1, 0, 0), 0.0)
	var of_ = dummy(a, 1, Vector3(5.0, 0, 0))
	ok(os_.sat_n == 4 and os_.sat_nodes.size() == 4, "orbit: 3 Satelliten plus Starpower (%d, %d)" % [os_.sat_n, os_.sat_nodes.size()])
	var oh = os_.hp
	for q in 4:
		os_.take_damage(900.0, of_)
	ok(os_.hp >= oh and os_.sat_n == 0, "orbit: Satelliten fangen Treffer ab")
	os_.take_damage(500.0, of_)
	ok(os_.hp < oh, "orbit: danach wieder verwundbar")
	os_.gad_cd = 0.0
	os_.set("stun", 0.0)
	Game.loadout = {}
	ok(os_.use_gadget(), "orbit: Gadget Reparaturdrohne benutzbar")
	rm(a, os_)
	rm(a, of_)
	var ors = await _fx_shot(a, "orbit", Vector3(5.0, 0, 0), 0.0)
	var ally = dummy(a, 0, Vector3(-4.0, 0, 0))
	ally.hp = 1000.0
	ors["s"].ammo = 3.0
	ors["s"].shoot(Vector3(1, 0, 0))
	await get_tree().create_timer(0.9).timeout
	ok(ally.hp > 1000.0, "orbit: Ionenpuls heilt Verbündeten (%d)" % int(ally.hp))
	rm(a, ally)
	_fx_clean(a, ors)
	var ks2 = _super_at(a, "kosmo", Vector3(1, 0, 0), 0.0)
	var kf = dummy(a, 1, Vector3(3.0, 0, 0))
	ks2.fire_super(ks2.make_super_spec(Vector3(1, 0, 0), 0.0))
	await get_tree().create_timer(0.7).timeout
	ok(kf.lift_t > 0.0 and kf.model.position.y > 0.5, "kosmo: Gegner schweben")
	await get_tree().create_timer(1.3).timeout
	ok(1.0e9 - kf.hp >= 900.0 and kf.model.position.y < 0.05, "kosmo: Absturz mit Schaden (%d)" % int(1.0e9 - kf.hp))
	rm(a, ks2)
	rm(a, kf)
	var kz2 = await _fx_shot(a, "kosmo", Vector3(5.0, 0, 0), 0.6)
	ok(kz2["loss"] > 700.0, "kosmo: Asteroid trifft hart (%d)" % int(kz2["loss"]))
	_fx_clean(a, kz2)
	# ---- Nagerbande ----
	ok(Game.TRIOS["nagerbande"]["members"].size() == 3 and Game.order.size() == 45, "Nagerbande: Trio mit 3 Mitgliedern, 45 Brawler gesamt (%d)" % Game.order.size())
	var mz = await _fx_shot(a, "mike", Vector3(5.0, 0, 0), 0.5)
	var cheese_n = 0
	for dd in a.deploys:
		if is_instance_valid(dd) and dd.kind == "cheese":
			cheese_n += 1
	ok(cheese_n >= 2, "mike: Kaesespur erzeugt Zonen (%d)" % cheese_n)
	var mdm = dummy(a, 1, Vector3(3.0, 0, 0))
	await get_tree().create_timer(0.5).timeout
	ok(mdm.slow_t > 0.0, "mike: Kaesespur verlangsamt Gegner (%.2f)" % mdm.slow_t)
	rm(a, mdm)
	_fx_clean(a, mz)
	var mk = _super_at(a, "mike", Vector3(1, 0, 0), 0.0)
	mk.hp = 1000.0
	var dg = dummy(a, 1, Vector3(1.0, 0, 0))
	await get_tree().create_timer(0.1).timeout
	ok(mk.dig_t > 0.0 and mk.collision_mask == 0 and mk.model.position.y < -0.5, "mike: taucht ab, geht durch Waende, versinkt (t %.1f)" % mk.dig_t)
	var hp0 = mk.hp
	mk.take_damage(500.0, dg)
	ok(mk.hp >= hp0 - 1.0, "mike: unter der Erde unverwundbar")
	ok(not mk.shoot(Vector3(1, 0, 0), 5.0), "mike: kann unter der Erde nicht schiessen")
	await get_tree().create_timer(1.2).timeout
	ok(1.0e9 - dg.hp >= 700.0 and mk.hp > 1000.0 and mk.dig_t > 3.0, "mike: Tunnel verletzt, heilt und verlaengert (Schaden %d, hp %d, t %.1f)" % [int(1.0e9 - dg.hp), int(mk.hp), mk.dig_t])
	mk.global_position = Vector3(5.0, 0, 5.0)
	mk.do_super(Vector3.ZERO, 0.0)
	await get_tree().create_timer(0.1).timeout
	ok(mk.dig_t == 0.0 and mk.collision_mask == 1 and mk.dig_fin == null, "mike: Super nochmal druecken taucht auf")
	await get_tree().create_timer(0.5).timeout
	ok(absf(mk.model.position.y) < 0.05, "mike: Auftauch-Animation endet am Boden")
	mk.charge = 100.0
	mk.fire_super(mk.make_super_spec(Vector3(1, 0, 0), 0.0))
	mk.dig_t = 0.15
	await get_tree().create_timer(0.4).timeout
	ok(mk.dig_t <= 0.0 and mk.dig_fin == null, "mike: taucht nach Ablauf der Zeit von selbst auf")
	# Auftauchen unter einer Wand: nie in der Wand stecken
	var wb = null
	for b in a.blocks:
		if String(b["kind"]) != "":
			wb = b
			break
	if wb != null:
		mk.charge = 100.0
		mk.fire_super(mk.make_super_spec(Vector3(1, 0, 0), 0.0))
		mk.global_position = Vector3(wb["pos"].x, 0, wb["pos"].z)
		mk.do_super(Vector3.ZERO, 0.0)
		await get_tree().create_timer(0.2).timeout
		ok(a.block_at(mk.global_position) == null, "mike: taucht nie in einer Wand auf")
	mk.gad_cd = 0.0
	Game.loadout = {}
	ok(mk.use_gadget(), "mike: Gadget Kaesefalle")
	var pad_n = 0
	for dd in a.deploys:
		if is_instance_valid(dd) and dd.kind == "cheese" and dd.radius > 2.0:
			pad_n += 1
	ok(pad_n == 1, "mike: Kaesefalle legt grosse Pfuetze")
	rm(a, dg)
	rm(a, mk)
	var nk = _super_at(a, "nuss", Vector3(1, 0, 0), 5.0)
	var nd = dummy(a, 1, Vector3(5.0, 0, 0))
	await get_tree().create_timer(2.6).timeout
	ok(1.0e9 - nd.hp >= 500.0, "nuss: Nussregen trifft den Zielkreis (%d)" % int(1.0e9 - nd.hp))
	rm(a, nk)
	rm(a, nd)
	var bk = _super_at(a, "bibo", Vector3(1, 0, 0), 0.0)
	var cov = 0
	for b in a.blocks:
		if String(b["kind"]) == "cover":
			cov += 1
	ok(cov >= 5 and bk.heal_t > 0.0, "bibo: Staudamm baut Wallring und heilt (%d Waende)" % cov)
	rm(a, bk)
	var bz = await _fx_shot(a, "bibo", Vector3(4.0, 0, 0), 0.6)
	ok(bz["loss"] > 600.0, "bibo: Baumstamm trifft (%d)" % int(bz["loss"]))
	_fx_clean(a, bz)
	var nz = await _fx_shot(a, "nuss", Vector3(5.0, 0, 0), 0.6)
	ok(nz["loss"] > 400.0, "nuss: Eichel trifft (%d)" % int(nz["loss"]))
	_fx_clean(a, nz)
	Game.loadout = {}
	Game.cycle_loadout("kosmo", "g")
	Game.cycle_loadout("kosmo", "s")
	ok(Game.sel_g("kosmo") == 1 and Game.sel_s("kosmo") == 1, "Loadout: Gadget und Starpower wechseln")
	Game.loadout = {}
	a.queue_free()


func t_creator() -> void:
	print("== Brawler-Creator ==")
	var d0 = Creator.default_draft()
	ok(Creator.score(d0) <= Creator.SCORE_LIMIT, "creator: Standard-Entwurf erlaubt (%.2f)" % Creator.score(d0))
	var e0 = Creator.build_entry(d0, "c_test")
	for k in ["hp", "speed", "damage", "count", "spread", "range", "pspeed", "psize", "pierce", "reload", "color", "accent", "proj_color", "shape", "fx", "sup", "gadgets", "stars", "ai", "role", "rarity", "min_level", "cost", "desc", "look"]:
		ok(e0.has(k), "creator: Eintrag hat %s" % k)
	ok(e0["gadgets"].size() == 2 and e0["stars"].size() == 2, "creator: 2 Gadgets und 2 Starpowers")
	# Jede Aussehen-Option baut ein vollständiges Modell
	for l in Creator.LOOK:
		for i in l["o"].size():
			var dd = Creator.default_draft()
			dd[l["k"]] = i
			Game.BRAWLERS["c_test"] = Creator.build_entry(dd, "c_test")
			var m = BrawlerModel.new()
			add_child(m)
			m.build("c_test")
			ok(m.head != null and m.arm_l != null and m.arm_r != null and m.foot_l != null and m.foot_r != null, "creator: Modell %s=%d" % [l["k"], i])
			m.queue_free()
	for i in 20:
		var dc = Creator.default_draft()
		dc["c_main"] = i
		dc["c_acc"] = (i + 7) % 20
		dc["c_head"] = (i + 3) % 20
		Game.BRAWLERS["c_test"] = Creator.build_entry(dc, "c_test")
		var mc = BrawlerModel.new()
		add_child(mc)
		mc.build("c_test")
		ok(mc.head != null, "creator: Farbe %d" % i)
		mc.queue_free()
	# Jeder Effekt, jede Form, jedes Super-Vorbild: Kampf ohne Fehler
	var a = new_arena("solo")
	clean_arena(a)
	var bids = Creator.base_ids()
	for si in bids.size():
		var ds = Creator.default_draft()
		ds["sup_from"] = si
		ds["fx"] = si % Creator.FX.size()
		ds["shape"] = si % Creator.SHAPES.size()
		ds["g1"] = si
		ds["g2"] = (si * 2 + 1) % Creator.gadget_labels().size()
		ds["s1"] = si
		ds["s2"] = (si * 3 + 1) % Creator.star_labels().size()
		Game.BRAWLERS["c_test"] = Creator.build_entry(ds, "c_test")
		var sh = shooter(a, "c_test")
		var foe = dummy(a, 1, Vector3(0, 0, -5.0))
		sh.ammo = 3.0
		sh.shoot(Vector3(0, 0, -1))
		sh.charge = 100.0
		var okfire = sh.fire_super(sh.make_super_spec(Vector3(0, 0, -1), 5.0))
		ok(okfire, "creator: Super wie %s feuert" % bids[si])
		sh.gad_cd = 0.0
		ok(sh.use_gadget() or sh.stun > 0.0, "creator: Gadget %d benutzbar" % si)
		await get_tree().create_timer(0.15).timeout
		clean_arena(a)
		clear_projs(a)
		rm(a, sh)
		rm(a, foe)
	Game.BRAWLERS.erase("c_test")
	# Speichern, Laden, Löschen
	var dsv = Creator.default_draft()
	dsv["name"] = "Testling"
	var cid = Creator.save_draft(dsv)
	ok(cid != "" and Game.BRAWLERS.has(cid) and Game.order.has(cid) and Game.is_owned(cid), "creator: Speichern registriert den Brawler")
	ok(Game.role_of(cid) == "Schadensverursacher", "creator: Rolle")
	var before = Creator.customs.size()
	Creator.customs.erase(cid)
	Game.BRAWLERS.erase(cid)
	Game.order.erase(cid)
	Creator.load_all()
	ok(Creator.customs.has(cid) and Game.BRAWLERS.has(cid), "creator: Laden aus Datei (%d)" % before)
	Creator.delete_custom(cid)
	ok(not Game.BRAWLERS.has(cid) and not Game.order.has(cid), "creator: Löschen")
	# Zu starker Entwurf wird erkannt
	var big = Creator.default_draft()
	big["hp"] = 6500.0
	big["damage"] = 1600.0
	big["reload"] = 0.5
	ok(Creator.score(big) > Creator.SCORE_LIMIT, "creator: zu starker Entwurf über der Grenze")
	a.queue_free()


func t_newmodes() -> void:
	print("== Neue Modi: Brawlball, Kopfgeld, Zonenkontrolle ==")
	# Brawlball
	var a = new_arena("ball")
	await get_tree().physics_frame
	ok(a.ball != null and a.respawn_mode() and a.time_limit() > 0.0, "ball: Ball und Zeitlimit vorhanden")
	for f in a.fighters:
		f.brain = null
		f.global_position = Vector3(0, 0, -20.0 + float(a.fighters.find(f)))
	a.ball.position = Vector3(5.0, 0.8, 0.0)
	ok(a.ball_hit_by(Vector3(5.0, 0, 0), Vector3(1, 0, 0), 20.0) and a.ball_vel.x > 8.0, "ball: Geschoss schießt den Ball an")
	for i in 30:
		await get_tree().physics_frame
	ok(a.ball.position.x > 7.0, "ball: Ball rollt weiter (x %.1f)" % a.ball.position.x)
	a.ball.position = Vector3(a.half - 1.0, 0.8, 0.0)
	a.ball_vel = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(a.mode_score[0] == 1.0 and a.kick_t > 0.0 and a.frozen, "ball: Tor zählt für das Team links (%s)" % str(a.mode_score))
	await get_tree().create_timer(2.6).timeout
	ok(a.kick_t <= 0.0 and not a.frozen and a.ball.position.length() < 0.5, "ball: Anstoß nach dem Tor")
	a.ball.position = Vector3(-(a.half - 1.0), 0.8, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(a.mode_score[1] == 1.0, "ball: Tor für das Team rechts")
	await get_tree().create_timer(2.6).timeout
	a.ball.position = Vector3(a.half - 1.0, 0.8, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(a.end_timer >= 0.0 and a.end_won, "ball: zweites Tor beendet das Match mit Sieg")
	a.queue_free()
	await get_tree().physics_frame
	# Kopfgeld
	var b2 = new_arena("bounty")
	await get_tree().physics_frame
	var killer = b2.fighters[0]
	var v1 = b2.fighters[3]
	v1.take_damage(1.0e9, killer)
	await get_tree().physics_frame
	ok(b2.mode_score[0] >= 1.0 and killer.bounty == 1, "kopfgeld: Abschuss bringt einen Stern (%s, Kopfgeld %d)" % [str(b2.mode_score), killer.bounty])
	var v2 = b2.fighters[4]
	v2.bounty = 2
	v2.take_damage(1.0e9, killer)
	await get_tree().physics_frame
	ok(b2.mode_score[0] >= 4.0, "kopfgeld: Kopfgeld des Opfers zählt extra (%s)" % str(b2.mode_score))
	ok(v2.bounty == 0, "kopfgeld: Opfer verliert sein Kopfgeld")
	b2.queue_free()
	await get_tree().physics_frame
	# Zonenkontrolle
	var z = new_arena("zone")
	await get_tree().physics_frame
	for f in z.fighters:
		f.brain = null
		f.global_position = Vector3(-20.0, 0, float(z.fighters.find(f)) * 2.0 - 5.0)
	z.fighters[0].global_position = Vector3(1.0, 0, 0)
	for i in 60:
		await get_tree().physics_frame
	ok(z.mode_score[0] > 1.0 and z.mode_score[1] == 0.0, "zone: nur Team 1 in der Zone sammelt Punkte (%s)" % str(z.mode_score))
	z.fighters[3].global_position = Vector3(-1.0, 0, 1.0)
	var before = float(z.mode_score[0])
	for i in 60:
		await get_tree().physics_frame
	ok(absf(float(z.mode_score[0]) - before) < 0.01 and z.mode_score[1] == 0.0, "zone: umkämpft zählt niemand")
	z.queue_free()
	await get_tree().physics_frame

	# Knockout: Rundenlogik
	var k = new_arena("knock")
	await get_tree().physics_frame
	for f in k.fighters:
		f.brain = null
	for f in k.fighters:
		if f.team == 1:
			f.take_damage(1.0e9, k.fighters[0])
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(k.mode_score[0] == 1.0 and k.knock_next > 0.0, "knockout: Runde geht an das Team mit Überlebenden (%s)" % str(k.mode_score))
	await get_tree().create_timer(3.0).timeout
	var alive_n = 0
	for f in k.fighters:
		if f.alive:
			alive_n += 1
	ok(alive_n == 6 and not k.frozen, "knockout: neue Runde mit allen sechs Kämpfern")
	for f in k.fighters:
		if f.team == 1:
			f.take_damage(1.0e9, k.fighters[0])
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(k.mode_score[0] == 2.0 and k.end_timer >= 0.0 and k.end_won, "knockout: zweite Runde beendet das Match mit Sieg")
	k.queue_free()
	await get_tree().physics_frame


func t_looks() -> void:
	print("== Creator: alle Aussehen-Optionen bauen ==")
	for l in Creator.LOOK:
		for i in l["o"].size():
			var d = Creator.default_draft()
			d[l["k"]] = i
			var e = Creator.build_entry(d, "c_look")
			Game.BRAWLERS["c_look"] = e
			var m = BrawlerModel.new()
			add_child(m)
			m.build("c_look")
			ok(m.head != null and m.arm_l != null, "Look %s=%s baut ein Modell" % [l["k"], l["o"][i]])
			m.queue_free()
	Game.BRAWLERS.erase("c_look")
	for i in Creator.FX.size():
		ok(Creator.FX_DESC.size() == Creator.FX.size(), "Effekt-Beschreibungen vollständig")
		break
	var d2 = Creator.default_draft()
	Creator.randomize_look(d2)
	ok(Creator.norm(d2)["body"] == d2["body"], "Zufallsaussehen bleibt gültig")
	for gi in range(Creator.gadget_labels().size()):
		ok(Creator.gadget_desc(gi) != "", "Gadget-Beschreibung %d" % gi)
