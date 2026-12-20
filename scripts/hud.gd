class_name Hud
extends Control
# Touch-Steuerung mit Multi-Touch (Joystick links, Angriff + Super rechts), Lebensbalken, Modusanzeige, Minimap, Pause

signal attack_released(vec, tapped)
signal super_released(vec, tapped, cancelled)
signal quit_match
signal gadget_pressed
var gad_c = Vector2(800, 520)
var gad_r = 34.0

var arena = null
var camera = null
var move_vec = Vector2.ZERO
const TAP_LIMIT = 0.1
var aim_vec = Vector2.ZERO
var sup_vec = Vector2.ZERO
var sup_live = false
var sup_cancel = false
var mv_id = -1
var atk_id = -1
var sup_id = -1
var mv_origin = Vector2.ZERO
var mv_r = 85.0
var atk_c = Vector2(1100, 560)
var atk_r = 66.0
var sup_c = Vector2(940, 620)
var sup_r = 50.0
var cancel_c = Vector2(900, 440)
var cancel_r = 46.0
var feed = []
var banner = ""
var banner_t = 0.0
var hint = ""
var hint_t = 0.0
var intro_t = 0.0
var tut_queue = []
var tut_t = 0.0
const ROLE_TIPS = {
	"Tank": "Tank: viel Leben, geht nach vorn und schützt andere.",
	"Assassine": "Assassine: schnell und tödlich, aber zerbrechlich. Nutze Büsche.",
	"Schadensverursacher": "Schadensverursacher: stabiler Schaden auf mittlere Distanz.",
	"Scharfschütze": "Scharfschütze: bleibt hinten und trifft auf große Distanz.",
	"Artillerie": "Artillerie: wirft über Deckung. Zielpunkt wählen und warten.",
	"Unterstützer": "Unterstützer: hilft Verbündeten und verändert das Gefecht.",
	"Kontrolleur": "Kontrolleur: bremst und blockiert Gegner.",
	"Wandbrecher": "Wandbrecher: sprengt Kisten und Schwachwände (Orange).",
}
var intro = {}
var pending_banner = ""
const INTRO_LEN = 3.2
var pause_layer = null
var settings = null
var t = 0.0

var TEAM_COL = [Color(0.35, 0.65, 1.0), Color(1.0, 0.4, 0.4)]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pb = Style.button("II", Color(0.3, 0.35, 0.75), 30, Vector2(72, 60))
	pb.position = Vector2(20, 16)
	pb.pressed.connect(toggle_pause)
	add_child(pb)
	_build_pause()


func _build_pause() -> void:
	pause_layer = ColorRect.new()
	pause_layer.color = Color(0, 0, 0, 0.62)
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.visible = false
	add_child(pause_layer)
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c = CenterContainer.new()
	pause_layer.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	c.add_child(vb)
	var title = Style.label("PAUSE", 56, Color(1.0, 0.85, 0.2), 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var resume = Style.button("Weiter", Color(0.2, 0.7, 0.3), 36, Vector2(380, 80))
	resume.pressed.connect(toggle_pause)
	vb.add_child(resume)
	var st = Style.button("Einstellungen", Color(0.3, 0.35, 0.75), 36, Vector2(380, 80))
	st.pressed.connect(_open_settings)
	vb.add_child(st)
	var quit = Style.button("Match verlassen", Color(0.85, 0.25, 0.3), 36, Vector2(380, 80))
	quit.pressed.connect(_on_quit)
	vb.add_child(quit)
	settings = SettingsPanel.new()
	settings.visible = false
	pause_layer.add_child(settings)


func _open_settings() -> void:
	Sfx.play("click")
	settings.refresh()
	settings.visible = true


func toggle_pause() -> void:
	var p = not get_tree().paused
	if p:
		_reset_touches()
	get_tree().paused = p
	pause_layer.visible = p
	settings.visible = false
	Sfx.play("click")


func _reset_touches() -> void:
	mv_id = -1
	atk_id = -1
	sup_id = -1
	move_vec = Vector2.ZERO
	aim_vec = Vector2.ZERO
	sup_vec = Vector2.ZERO
	sup_live = false
	sup_cancel = false


func _on_quit() -> void:
	get_tree().paused = false
	quit_match.emit()


func add_feed(text: String, col: Color) -> void:
	feed.append({"text": text, "col": col, "t": 4.5})
	if feed.size() > 4:
		feed.pop_front()


func show_intro(pl, foes: Array) -> void:
	var tid = Game.trio_of(pl.id)
	var tr = Game.TRIOS.get(tid, {"name": "", "emblem": "star", "color": Color(0.6, 0.7, 1.0)})
	var names = []
	for f in foes:
		names.append(String(Game.BRAWLERS[f.id]["name"]))
	intro = {"brawler": String(Game.BRAWLERS[pl.id]["name"]), "trio": String(tr["name"]), "emblem": String(tr["emblem"]),
		"color": tr["color"], "role": Game.role_of(pl.id), "glyph": String(Game.ROLE_GLYPH.get(Game.role_of(pl.id), "target")), "foes": names}
	intro_t = INTRO_LEN


func _draw_intro(s: Vector2) -> void:
	var u = INTRO_LEN - intro_t
	var slide = clampf(u / 0.35, 0.0, 1.0)
	slide = 1.0 - pow(1.0 - slide, 3.0)
	var fade = clampf(intro_t / 0.4, 0.0, 1.0)
	var col: Color = intro["color"]
	var y0 = s.y * 0.1
	var h = 226.0
	var xo = (1.0 - slide) * -s.x
	draw_rect(Rect2(xo, y0, s.x, h), Color(0, 0, 0, 0.62 * fade))
	draw_rect(Rect2(xo, y0, s.x, 8.0), Color(col.r, col.g, col.b, fade))
	draw_rect(Rect2(xo, y0 + h - 8.0, s.x, 8.0), Color(col.r, col.g, col.b, fade))
	var cx = s.x * 0.5 + xo
	draw_circle(Vector2(cx - 330.0, y0 + 90.0), 62.0, Style.OUTLINE)
	draw_circle(Vector2(cx - 330.0, y0 + 90.0), 56.0, col.darkened(0.25))
	Glyph.paint(self, String(intro["emblem"]), Vector2(cx - 330.0, y0 + 90.0), 70)
	_text(Vector2(cx + 20.0, y0 + 60.0), String(intro["brawler"]).to_upper(), 64, Color(1, 1, 1, fade))
	_text(Vector2(cx + 20.0, y0 + 104.0), "Trio: " + String(intro["trio"]), 30, Color(col.r, col.g, col.b, fade).lightened(0.3))
	Glyph.paint(self, String(intro["glyph"]), Vector2(cx - 120.0, y0 + 138.0), 30)
	_text(Vector2(cx + 40.0, y0 + 150.0), "Rolle: " + String(intro["role"]), 24, Color(0.9, 0.95, 1.0, fade))
	if intro["foes"].size() > 0:
		_text(Vector2(cx, y0 + h - 22.0), "Gegner: " + ", ".join(intro["foes"]), 22, Color(1.0, 0.8, 0.7, fade))


func show_banner(text: String) -> void:
	banner = text
	banner_t = 2.2


func tut(key: String, text: String) -> void:
	if Game.tut_seen.has(key) or arena == null or arena.training:
		return
	Game.tut_seen[key] = true
	Game.save_data()
	tut_queue.append(text)


func _update_tut(delta: float) -> void:
	var pl = arena.player
	if pl == null or intro_t > 0.0:
		return
	tut("controls", "Linke Seite: Stick zum Laufen. Rechter roter Knopf: Angriff (ziehen = zielen).")
	tut("role_" + pl.id, ROLE_TIPS.get(Game.role_of(pl.id), ""))
	if pl.charge >= 100.0:
		tut("super", "Super bereit! Gelber Knopf: ziehen zum Zielen, loslassen zum Auslösen.")
	if arena.in_bush(pl.global_position):
		tut("bush", "Im Busch bist du für Gegner unsichtbar, bis sie nah sind oder du schießt.")
	if pl.power > 0:
		tut("cube", "Power-Würfel machen dich stärker. Sammle sie aus Kisten.")
	if arena.mode != "solo":
		tut("mode_" + arena.mode, String(Game.MODES[arena.mode]["goal"]))
	tut_t = maxf(0.0, tut_t - delta)
	if tut_t <= 0.0 and hint_t <= 0.0 and tut_queue.size() > 0:
		var txt = String(tut_queue.pop_front())
		if txt != "":
			show_hint(txt)
			hint_t = 4.5
			tut_t = 5.0


func show_hint(text: String) -> void:
	hint = text
	hint_t = 1.4


func _in_circle(p: Vector2, c: Vector2, r: float) -> bool:
	return p.distance_to(c) <= r


func _input(event) -> void:
	if get_tree().paused or arena == null:
		return
	if event is InputEventScreenTouch:
		var p = event.position
		if event.pressed:
			if atk_id == -1 and _in_circle(p, atk_c, atk_r + 24.0):
				atk_id = event.index
				aim_vec = Vector2.ZERO
			elif arena.player != null and arena.player.data.has("gadgets") and _in_circle(p, gad_c, gad_r + 14.0):
				gadget_pressed.emit()
			elif sup_id == -1 and _in_circle(p, sup_c, sup_r + 20.0):
				var pl = arena.player
				if pl != null and pl.alive and pl.dig_t > 0.0:
					super_released.emit(Vector2.ZERO, true, false)
				elif pl != null and pl.alive and pl.charge >= 100.0:
					sup_id = event.index
					sup_live = true
					sup_vec = Vector2.ZERO
					sup_cancel = false
				else:
					show_hint("Super lädt noch (%d%%)" % int(pl.charge if pl != null else 0.0))
			elif mv_id == -1 and ((p.x > size.x * 0.5) if Game.left_hand else (p.x < size.x * 0.5)) and p.y > 100.0:
				mv_id = event.index
				mv_origin = p
				move_vec = Vector2.ZERO
		else:
			if event.index == atk_id:
				atk_id = -1
				var tapped = aim_vec.length() < TAP_LIMIT
				attack_released.emit(aim_vec, tapped)
				aim_vec = Vector2.ZERO
			elif event.index == sup_id:
				sup_id = -1
				var cancelled = sup_cancel or event.canceled
				var v = sup_vec
				sup_live = false
				sup_cancel = false
				sup_vec = Vector2.ZERO
				super_released.emit(v, v.length() < TAP_LIMIT, cancelled)
			elif event.index == mv_id:
				mv_id = -1
				move_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == mv_id:
			move_vec = ((event.position - mv_origin) / mv_r).limit_length(1.0)
		elif event.index == atk_id:
			aim_vec = ((event.position - atk_c) / (atk_r * 1.8)).limit_length(1.0)
		elif event.index == sup_id:
			sup_vec = ((event.position - sup_c) / (sup_r * 3.4)).limit_length(1.0)
			sup_cancel = _in_circle(event.position, cancel_c, cancel_r)


func _process(delta: float) -> void:
	t += delta
	banner_t = maxf(0.0, banner_t - delta)
	hint_t = maxf(0.0, hint_t - delta)
	_update_tut(delta)
	if intro_t > 0.0:
		intro_t = maxf(0.0, intro_t - delta)
		if intro_t <= 0.0 and pending_banner != "":
			show_banner(pending_banner)
			pending_banner = ""
	for f in feed:
		f["t"] -= delta
	while feed.size() > 0 and feed[0]["t"] <= 0.0:
		feed.pop_front()
	TEAM_COL = [Color(0.2, 0.5, 1.0), Color(1.0, 0.78, 0.1)] if Game.colorblind else [Color(0.35, 0.65, 1.0), Color(1.0, 0.4, 0.4)]
	atk_r = 66.0 * Game.stick_scale
	sup_r = 50.0 * Game.stick_scale
	mv_r = 85.0 * Game.stick_scale
	if Game.left_hand:
		atk_c = Vector2(170.0, size.y - 150.0)
		sup_c = Vector2(345.0, size.y - 100.0)
	else:
		atk_c = Vector2(size.x - 170.0, size.y - 150.0)
		sup_c = Vector2(size.x - 345.0, size.y - 100.0)
	gad_c = sup_c + (Vector2(-95.0, -110.0) if not Game.left_hand else Vector2(95.0, -110.0))
	cancel_c = sup_c + Vector2(-30.0, -200.0)
	queue_redraw()


func _text(pos: Vector2, text: String, fsize: int, col: Color = Color.WHITE, center: bool = true) -> void:
	if Game.big_text:
		fsize = int(float(fsize) * 1.2)
	var font = get_theme_default_font()
	var w = 600.0
	var p = Vector2(pos.x - w * 0.5, pos.y) if center else pos
	var align = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, p, text, align, w, fsize, 8, Style.OUTLINE)
	draw_string(font, p, text, align, w, fsize, col)


func _bar(r: Rect2, ratio: float, col: Color) -> void:
	draw_rect(r.grow(3.0), Style.OUTLINE)
	draw_rect(r, Color(0.2, 0.15, 0.3))
	var fr = Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0.0, 1.0), r.size.y))
	draw_rect(fr, col)
	draw_rect(Rect2(fr.position, Vector2(fr.size.x, fr.size.y * 0.4)), col.lightened(0.3))


func _gem(c: Vector2, r: float) -> void:
	if not (is_finite(c.x) and is_finite(c.y)):
		return
	draw_set_transform(c, PI * 0.25, Vector2(0.8, 1.0))
	var q = r * 0.78
	draw_rect(Rect2(-q - 2.0, -q - 2.0, q * 2.0 + 4.0, q * 2.0 + 4.0), Style.OUTLINE)
	draw_rect(Rect2(-q, -q, q * 2.0, q * 2.0), Color(0.85, 0.4, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	if arena == null or camera == null or arena.player == null:
		return
	var s = size
	var pl = arena.player
	_draw_fighter_bars(pl)
	_draw_safe_bars()
	_draw_controls(s, pl)
	_draw_topbar(s, pl)
	_draw_minimap(s, pl)
	var y = 128.0 if (arena.mode == "solo" or arena.mode == "duo") else 150.0
	for f in feed:
		var a = clampf(f["t"], 0.0, 1.0)
		var c = f["col"]
		_text(Vector2(s.x * 0.5, y), f["text"], 22, Color(c.r, c.g, c.b, a))
		y += 28.0
	if intro_t > 0.0 and not intro.is_empty():
		_draw_intro(s)
	elif banner_t > 0.0:
		var k = clampf(banner_t / 0.3, 0.0, 1.0)
		var pop = 1.0 + (1.0 - clampf((2.2 - banner_t) / 0.25, 0.0, 1.0)) * 0.5
		_text(Vector2(s.x * 0.5, s.y * 0.3), banner, int(70.0 * pop), Color(1.0, 0.85, 0.2, k))
	if hint_t > 0.0:
		_text(Vector2(s.x * 0.5, s.y - 190.0), hint, 26, Color(1, 1, 1, clampf(hint_t, 0.0, 1.0)))
	if arena.respawn_mode() and not pl.alive and arena.end_timer < 0.0:
		_text(Vector2(s.x * 0.5, s.y * 0.45), "Wiedereinstieg in %d" % int(ceil(arena.respawn_left())), 44, Color(1, 1, 1))


func _team_col(f, pl) -> Color:
	if f == pl:
		return Color(0.35, 0.85, 0.4)
	if f.team == pl.team:
		return TEAM_COL[0]
	return TEAM_COL[1]


func _on_screen(p: Vector2) -> bool:
	return is_finite(p.x) and is_finite(p.y) and p.x > -120.0 and p.y > -120.0 and p.x < size.x + 120.0 and p.y < size.y + 120.0


func _draw_fighter_bars(pl) -> void:
	for f in arena.fighters:
		if not f.alive or not f.visible:
			continue
		var wp = f.global_position + Vector3(0, 3.1, 0)
		if camera.is_position_behind(wp):
			continue
		var sp = camera.unproject_position(wp)
		if not _on_screen(sp):
			continue
		var w = 108.0 if f == pl else 92.0
		var r = Rect2(sp.x - w * 0.5, sp.y, w, 16.0)
		var col = _team_col(f, pl)
		_bar(r, f.hp / f.max_hp, col)
		if f.regen_active:
			var pulse = 0.35 + 0.35 * (0.5 + 0.5 * sin(t * 8.0))
			draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f.hp / f.max_hp, 0.0, 1.0), r.size.y)), Color(1, 1, 1, pulse * 0.5))
			_text(Vector2(r.end.x + 14.0, r.position.y + 14.0), "+", 24, Color(0.5, 1.0, 0.6))
		var ncol = Color(1, 1, 1) if f == pl else Color(col.r, col.g, col.b).lightened(0.55)
		_text(Vector2(sp.x, sp.y - 8.0), f.display_name, 20, ncol)
		_draw_status_icons(f, Vector2(sp.x, sp.y - 38.0))
		if f == pl:
			_text(Vector2(sp.x, sp.y + 13.0), str(int(f.hp)), 15)
			if f.hp < f.max_hp and not f.regen_active and f.since_hit < Fighter.REGEN_DELAY:
				var pr = clampf(f.since_hit / Fighter.REGEN_DELAY, 0.0, 1.0)
				draw_rect(Rect2(r.position.x, r.end.y + 4.0, r.size.x * pr, 4.0), Color(0.5, 1.0, 0.6, 0.7))
		if f.power > 0:
			Glyph.paint(self, "cube", Vector2(r.position.x - 20.0, r.position.y + 8.0), 28)
			_text(Vector2(r.position.x - 20.0, r.position.y + 14.0), str(f.power), 14)
		if f.gems > 0:
			_gem(Vector2(r.position.x - 16.0, r.position.y + 8.0), 12.0)
			_text(Vector2(r.position.x - 16.0, r.position.y + 14.0), str(f.gems), 14)
		if f.bounty > 0:
			Glyph.paint(self, "star", Vector2(r.position.x - 16.0, r.position.y + 8.0), 22)
			_text(Vector2(r.position.x - 16.0, r.position.y + 14.0), str(f.bounty), 14)
		if f.invuln > 0.0:
			draw_arc(sp + Vector2(0, 90), 6.0, 0.0, TAU, 12, Color(1, 1, 1, 0.8), 2.0)
	if pl.alive and pl.visible:
		var fp = camera.unproject_position(pl.global_position + Vector3(0, -0.1, 0))
		for i in 3:
			var fr = clampf(pl.ammo - float(i), 0.0, 1.0)
			var br = Rect2(fp.x - 46.0 + float(i) * 31.0, fp.y + 12.0, 28.0, 8.0)
			draw_rect(br.grow(2.0), Style.OUTLINE)
			draw_rect(br, Color(0.2, 0.15, 0.3))
			draw_rect(Rect2(br.position, Vector2(br.size.x * fr, br.size.y)), Color(1.0, 0.7, 0.15))


func status_list(f) -> Array:
	var out = []
	if f.slow_t > 0.0:
		out.append(["swirl", Color(0.35, 0.65, 1.0)])
	if f.mark_t > 0.0:
		out.append(["target", Color(0.95, 0.3, 0.3)])
	if f.cloak_t > 0.0:
		out.append(["cloud", Color(0.6, 0.6, 0.75)])
	if f.root_t > 0.0:
		out.append(["brick", Color(0.65, 0.45, 0.25)])
	if f.link_t > 0.0:
		out.append(["heart", Color(1.0, 0.5, 0.75)])
	if f.buff_t > 0.0:
		out.append(["dmg", Color(1.0, 0.65, 0.15)])
	if f.dot_t > 0.0:
		out.append(["bomb", Color(0.45, 0.8, 0.25)])
	return out


func _draw_status_icons(f, c: Vector2) -> void:
	var lst = status_list(f)
	var x0 = c.x - (lst.size() - 1) * 15.0
	for i in lst.size():
		var p = Vector2(x0 + i * 30.0, c.y)
		draw_circle(p, 14.0, Style.OUTLINE)
		draw_circle(p, 11.5, lst[i][1])
		Glyph.paint(self, String(lst[i][0]), p, 16.0)


func _draw_safe_bars() -> void:
	for sf in arena.safes:
		var wp = sf["pos"] + Vector3(0, 3.4, 0)
		if camera.is_position_behind(wp):
			continue
		var sp = camera.unproject_position(wp)
		if not _on_screen(sp):
			continue
		var tcol = TEAM_COL[0] if int(sf["team"]) == arena.player.team else TEAM_COL[1]
		_bar(Rect2(sp.x - 70.0, sp.y, 140.0, 18.0), float(sf["hp"]) / float(sf["max"]), tcol)
		_text(Vector2(sp.x, sp.y - 8.0), "TRESOR", 20, tcol.lightened(0.5))


func _draw_controls(s: Vector2, pl) -> void:
	var base = Vector2(170.0, s.y - 150.0)
	var knob = base
	if mv_id != -1:
		base = mv_origin
		knob = base + move_vec * mv_r
	var act = mv_id != -1
	draw_circle(base, mv_r, Color(1, 1, 1, 0.1 if not act else 0.18))
	draw_arc(base, mv_r, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 4.0)
	draw_circle(knob, 36.0, Color(1, 1, 1, 0.55 if act else 0.3))
	draw_arc(knob, 36.0, 0.0, TAU, 32, Style.OUTLINE, 3.0)
	# Angriff (rot)
	var pressed = atk_id != -1
	var col = Color(0.65, 0.18, 0.18) if pressed else Color(0.92, 0.28, 0.28)
	if pressed:
		draw_circle(atk_c, atk_r * 1.8, Color(1, 1, 1, 0.08))
		draw_arc(atk_c, atk_r * 1.8, 0.0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
	draw_circle(atk_c, atk_r + 5.0, Style.OUTLINE)
	draw_circle(atk_c, atk_r, col)
	draw_circle(atk_c + Vector2(0, -atk_r * 0.28), atk_r * 0.6, col.lightened(0.15))
	if pl.data.has("charge"):
		var cfr = pl.charge_frac()
		draw_arc(atk_c, atk_r + 16.0, 0.0, TAU, 40, Color(0, 0, 0, 0.35), 9.0)
		draw_arc(atk_c, atk_r + 16.0, -PI * 0.5, -PI * 0.5 + TAU * cfr, 40, Color(1.0, 0.85, 0.2) if cfr < 1.0 else Color(0.5, 1.0, 0.6), 8.0)
		if cfr >= 1.0:
			_text(atk_c + Vector2(0, -atk_r - 34.0), "VOLL!", 22, Color(0.5, 1.0, 0.6))
	Glyph.paint(self, "target", atk_c, 54)
	if pressed and aim_vec.length() > 0.05:
		var kp = atk_c + aim_vec * atk_r * 1.8
		draw_circle(kp, 22.0, Color(1, 1, 1, 0.65))
		draw_arc(kp, 22.0, 0.0, TAU, 24, Style.OUTLINE, 3.0)
	# Super (gelb, eckig-leuchtend)
	var ready = pl.charge >= 100.0
	var sc = Color(1.0, 0.8, 0.15) if ready else Color(0.28, 0.25, 0.4)
	if sup_live:
		sc = Color(1.0, 0.55, 0.1)
	var sr = sup_r + (sin(t * 8.0) * 3.0 if ready and not sup_live else 0.0)
	if sup_live:
		draw_circle(sup_c, sup_r * 3.4, Color(1.0, 0.8, 0.2, 0.08))
		draw_arc(sup_c, sup_r * 3.4, 0.0, TAU, 56, Color(1.0, 0.8, 0.2, 0.35), 3.0)
		var cc = Color(0.9, 0.2, 0.25, 0.85 if sup_cancel else 0.4)
		draw_circle(cancel_c, cancel_r, Color(cc.r, cc.g, cc.b, 0.35 if sup_cancel else 0.18))
		draw_arc(cancel_c, cancel_r, 0.0, TAU, 32, cc, 4.0)
		var o = Vector2(cancel_r * 0.4, cancel_r * 0.4)
		draw_line(cancel_c - o, cancel_c + o, Color(1, 1, 1, 0.9), 5.0)
		draw_line(cancel_c + Vector2(-o.x, o.y), cancel_c + Vector2(o.x, -o.y), Color(1, 1, 1, 0.9), 5.0)
	draw_circle(sup_c, sr + 5.0, Style.OUTLINE)
	draw_circle(sup_c, sr, sc)
	if not ready:
		draw_arc(sup_c, sr - 4.0, -PI * 0.5, -PI * 0.5 + TAU * pl.charge / 100.0, 40, Color(1.0, 0.8, 0.15), 8.0)
	Glyph.paint(self, "bolt", sup_c, 44)
	if pl.data.has("gadgets"):
		var gr = pl.gad_cd <= 0.0
		draw_circle(gad_c, gad_r + 4.0, Style.OUTLINE)
		draw_circle(gad_c, gad_r, Color(0.3, 0.85, 0.45) if gr else Color(0.28, 0.25, 0.4))
		var gl_items = Game.gadgets_of(pl.id)
		var gi = Game.sel_g(pl.id)
		if gi >= 0 and gi < gl_items.size():
			Glyph.paint_item(self, "g", gl_items[gi], gad_c, 54, Color(0.3, 0.85, 0.45) if gr else Color(0.4, 0.38, 0.55))
		else:
			Glyph.paint(self, "gear", gad_c, 30)
		if not gr:
			var gfrac = clampf(1.0 - pl.gad_cd / Game.GAD_COOLDOWN, 0.0, 1.0)
			draw_arc(gad_c, gad_r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * gfrac, 32, Color(0.5, 1.0, 0.6), 6.0)
			_text(gad_c + Vector2(0, 52), "%d" % int(ceil(pl.gad_cd)), 20, Color(1, 1, 1))
	if sup_live and sup_vec.length() > 0.05:
		var kp2 = sup_c + sup_vec * sup_r * 3.4
		draw_circle(kp2, 24.0, Color(1.0, 0.9, 0.4, 0.75))
		draw_arc(kp2, 24.0, 0.0, TAU, 24, Style.OUTLINE, 3.0)


func _draw_topbar(s: Vector2, pl) -> void:
	var mode = arena.mode
	var tl = arena.time_limit()
	var shown = arena.match_time if tl <= 0.0 else maxf(0.0, tl - arena.match_time)
	var m = int(shown) / 60
	var sec = int(shown) % 60
	if arena.training:
		_text(Vector2(s.x * 0.5, 44.0), "TRAINING", 34, Color(0.6, 0.9, 1.0))
		return
	_text(Vector2(s.x * 0.5, 44.0), "%d:%02d" % [m, sec], 34)
	_text(Vector2(s.x * 0.5, 74.0 if (mode == "solo" or mode == "duo") else 102.0), Game.MODES[mode]["goal"], 18, Color(1, 1, 1, 0.8))
	match mode:
		"solo", "duo":
			Glyph.paint(self, "skull", Vector2(s.x - 120.0, 44.0), 44)
			var n = arena.alive_count() if mode == "solo" else arena.teams_alive_except(-1)
			_text(Vector2(s.x - 62.0, 58.0), str(n), 40)
			Glyph.paint(self, "cube", Vector2(s.x - 36.0, 106.0), 34)
			_text(Vector2(s.x - 82.0, 118.0), str(pl.power), 28)
			if mode == "duo":
				_text(Vector2(s.x - 62.0, 142.0), "Team-Power (gemeinsam)", 14, Color(0.7, 1.0, 0.75))
		"gems":
			_gem_scores(s, pl)
		"heist":
			_safe_scores(s, pl)
		"ball":
			_two_scores(s, pl, "%d", "")
		"bounty":
			_two_scores(s, pl, "%d/%d", "star")
		"zone":
			_two_scores(s, pl, "%d/%d", "")
		"knock":
			_two_scores(s, pl, "%d/%d", "")


func _gem_scores(s: Vector2, pl) -> void:
	for k in 2:
		var tm = pl.team if k == 0 else 1 - pl.team
		var x = s.x * 0.5 - 210.0 if k == 0 else s.x * 0.5 + 210.0
		var col = TEAM_COL[0] if k == 0 else TEAM_COL[1]
		draw_rect(Rect2(x - 70.0, 20.0, 140.0, 48.0), Style.OUTLINE)
		draw_rect(Rect2(x - 66.0, 24.0, 132.0, 40.0), col.darkened(0.2))
		_gem(Vector2(x - 40.0, 44.0), 14.0)
		_text(Vector2(x + 12.0, 58.0), "%d/%d" % [arena.team_gems(tm), Arena.GEM_GOAL], 28)
	if arena.countdown_team != -1:
		var mine = arena.countdown_team == pl.team
		var c = Color(0.5, 1.0, 0.6) if mine else Color(1.0, 0.5, 0.4)
		_text(Vector2(s.x * 0.5, 160.0), "%d" % int(ceil(arena.countdown)), 64, c)


func _two_scores(s: Vector2, pl, fmt: String, glyph: String) -> void:
	for k in 2:
		var tm = pl.team if k == 0 else 1 - pl.team
		var x = s.x * 0.5 - 210.0 if k == 0 else s.x * 0.5 + 210.0
		var col = TEAM_COL[0] if k == 0 else TEAM_COL[1]
		draw_rect(Rect2(x - 70.0, 20.0, 140.0, 48.0), Style.OUTLINE)
		draw_rect(Rect2(x - 66.0, 24.0, 132.0, 40.0), col.darkened(0.2))
		var v = int(arena.mode_score[tm])
		var txt = fmt % v
		if arena.mode == "bounty":
			txt = fmt % [v, Arena.BOUNTY_GOAL]
			Glyph.paint(self, glyph, Vector2(x - 44.0, 44.0), 24)
		elif arena.mode == "zone":
			txt = fmt % [v, int(Arena.ZONE_GOAL)]
		elif arena.mode == "knock":
			txt = fmt % [v, Arena.KNOCK_WIN]
		_text(Vector2(x + 10.0, 58.0), txt, 28)


func _safe_scores(s: Vector2, pl) -> void:
	for k in 2:
		var tm = pl.team if k == 0 else 1 - pl.team
		var x = s.x * 0.5 - 250.0 if k == 0 else s.x * 0.5 + 100.0
		var col = TEAM_COL[0] if k == 0 else TEAM_COL[1]
		_bar(Rect2(x, 28.0, 150.0, 20.0), arena.safe_ratio(tm), col)
		_text(Vector2(x + 75.0, 70.0), "Dein Tresor" if k == 0 else "Gegner-Tresor", 18, col.lightened(0.5))


func _draw_minimap(s: Vector2, pl) -> void:
	var sz = 130.0
	var r = Rect2(s.x - sz - 20.0, 150.0, sz, sz)
	if arena.respawn_mode():
		r = Rect2(s.x - sz - 20.0, 20.0, sz, sz)
	draw_rect(r.grow(4.0), Style.OUTLINE)
	draw_rect(r, Color(0.2, 0.5, 0.3, 0.75))
	var k = sz / (arena.half * 2.0 + 4.0)
	var c = r.position + r.size * 0.5
	if arena.gas_active and arena.gas_radius < arena.half:
		var gr = arena.gas_radius * k
		draw_arc(c, gr, 0.0, TAU, 40, Color(0.7, 1.0, 0.3), 2.0)
	for b in arena.blocks:
		if b["kind"] == "crate":
			draw_rect(Rect2(c + Vector2(b["pos"].x, b["pos"].z) * k - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.9, 0.65, 0.3))
		elif b["kind"] == "safe":
			var sc = TEAM_COL[0] if int(b["team"]) == pl.team else TEAM_COL[1]
			draw_rect(Rect2(c + Vector2(b["pos"].x, b["pos"].z) * k - Vector2(4, 4), Vector2(8, 8)), sc)
	for cu in arena.cubes:
		draw_circle(c + Vector2(cu.position.x, cu.position.z) * k, 2.0, Color(0.4, 1.0, 0.5))
	for g in arena.gems:
		draw_circle(c + Vector2(g.position.x, g.position.z) * k, 2.2, Color(0.85, 0.4, 1.0))
	if arena.ball != null:
		draw_circle(c + Vector2(arena.ball.position.x, arena.ball.position.z) * k, 3.6, Style.OUTLINE)
		draw_circle(c + Vector2(arena.ball.position.x, arena.ball.position.z) * k, 2.6, Color(1, 1, 1))
	if arena.mode == "zone":
		draw_arc(c, Arena.ZONE_R * k, 0.0, TAU, 24, Color(1.0, 0.9, 0.4), 2.0)
	for f in arena.fighters:
		if not f.alive:
			continue
		var p = c + Vector2(f.global_position.x, f.global_position.z) * k
		if f == pl:
			draw_circle(p, 5.0, Style.OUTLINE)
			draw_circle(p, 3.5, Color(0.4, 0.8, 1.0))
		elif f.team == pl.team:
			draw_circle(p, 3.5, TEAM_COL[0])
		elif f.visible:
			draw_circle(p, 3.5, TEAM_COL[1])
