class_name Hud
extends Control
# Touch-Steuerung (Joystick links, Angriff + Super rechts), Lebensbalken, Minimap, Pause

signal attack_released(vec, tapped)
signal super_pressed
signal quit_match

var arena = null
var camera = null
var move_vec = Vector2.ZERO
var aiming = false
var aim_vec = Vector2.ZERO
var mv_id = -1
var atk_id = -1
var sup_id = -1
var mv_origin = Vector2.ZERO
var mv_r = 85.0
var atk_c = Vector2(1100, 560)
var atk_r = 66.0
var sup_c = Vector2(950, 620)
var sup_r = 42.0
var feed = []
var banner = ""
var banner_t = 0.0
var pause_layer = null
var t = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pb = Style.button("II", Color(0.3, 0.35, 0.75), 30, Vector2(72, 60))
	pb.position = Vector2(20, 16)
	pb.pressed.connect(_toggle_pause)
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
	vb.add_theme_constant_override("separation", 18)
	c.add_child(vb)
	var title = Style.label("PAUSE", 56, Color(1.0, 0.85, 0.2), 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var resume = Style.button("Weiter", Color(0.2, 0.7, 0.3), 36, Vector2(340, 84))
	resume.pressed.connect(_toggle_pause)
	vb.add_child(resume)
	var quit = Style.button("Aufgeben", Color(0.85, 0.25, 0.3), 36, Vector2(340, 84))
	quit.pressed.connect(_on_quit)
	vb.add_child(quit)


func _toggle_pause() -> void:
	var p = not get_tree().paused
	get_tree().paused = p
	pause_layer.visible = p
	Sfx.play("click")


func _on_quit() -> void:
	get_tree().paused = false
	quit_match.emit()


func add_feed(text: String, col: Color) -> void:
	feed.append({"text": text, "col": col, "t": 4.5})
	if feed.size() > 4:
		feed.pop_front()


func show_banner(text: String) -> void:
	banner = text
	banner_t = 2.2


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
				aiming = true
				aim_vec = Vector2.ZERO
			elif sup_id == -1 and _in_circle(p, sup_c, sup_r + 20.0):
				sup_id = event.index
				super_pressed.emit()
			elif mv_id == -1 and p.x < size.x * 0.5 and p.y > 100.0:
				mv_id = event.index
				mv_origin = p
				move_vec = Vector2.ZERO
		else:
			if event.index == atk_id:
				atk_id = -1
				aiming = false
				var tapped = aim_vec.length() < 0.25
				attack_released.emit(aim_vec, tapped)
				aim_vec = Vector2.ZERO
			elif event.index == sup_id:
				sup_id = -1
			elif event.index == mv_id:
				mv_id = -1
				move_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == mv_id:
			move_vec = ((event.position - mv_origin) / mv_r).limit_length(1.0)
		elif event.index == atk_id:
			aim_vec = ((event.position - atk_c) / (atk_r * 1.8)).limit_length(1.0)


func _process(delta: float) -> void:
	t += delta
	banner_t = maxf(0.0, banner_t - delta)
	for f in feed:
		f["t"] -= delta
	while feed.size() > 0 and feed[0]["t"] <= 0.0:
		feed.pop_front()
	atk_c = Vector2(size.x - 170.0, size.y - 150.0)
	sup_c = Vector2(size.x - 330.0, size.y - 95.0)
	queue_redraw()


func _text(pos: Vector2, text: String, fsize: int, col: Color = Color.WHITE, center: bool = true) -> void:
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


func _draw() -> void:
	if arena == null or camera == null or arena.player == null:
		return
	var s = size
	var pl = arena.player
	_draw_fighter_bars(pl)
	_draw_controls(s, pl)
	_draw_topbar(s, pl)
	_draw_minimap(s, pl)
	var y = 100.0
	for f in feed:
		var a = clampf(f["t"], 0.0, 1.0)
		var c = f["col"]
		_text(Vector2(s.x * 0.5, y), f["text"], 22, Color(c.r, c.g, c.b, a))
		y += 28.0
	if banner_t > 0.0:
		var k = clampf(banner_t / 0.3, 0.0, 1.0)
		var pop = 1.0 + (1.0 - clampf((2.2 - banner_t) / 0.25, 0.0, 1.0)) * 0.5
		_text(Vector2(s.x * 0.5, s.y * 0.3), banner, int(70.0 * pop), Color(1.0, 0.85, 0.2, k))


func _draw_fighter_bars(pl) -> void:
	for f in arena.fighters:
		if not f.alive or not f.visible:
			continue
		var wp = f.global_position + Vector3(0, 3.1, 0)
		if camera.is_position_behind(wp):
			continue
		var sp = camera.unproject_position(wp)
		var w = 108.0 if f == pl else 92.0
		var r = Rect2(sp.x - w * 0.5, sp.y, w, 16.0)
		var col = Color(0.35, 0.85, 0.4) if f == pl else Color(0.95, 0.32, 0.3)
		_bar(r, f.hp / f.max_hp, col)
		var ncol = Color(1, 1, 1) if f == pl else Color(1.0, 0.85, 0.85)
		_text(Vector2(sp.x, sp.y - 8.0), f.display_name, 20, ncol)
		if f == pl:
			_text(Vector2(sp.x, sp.y + 13.0), str(int(f.hp)), 15)
		if f.power > 0:
			Glyph.paint(self, "cube", Vector2(r.position.x - 20.0, r.position.y + 8.0), 28)
			_text(Vector2(r.position.x - 20.0, r.position.y + 14.0), str(f.power), 14)
	if pl.alive and pl.visible:
		var fp = camera.unproject_position(pl.global_position + Vector3(0, -0.1, 0))
		for i in 3:
			var fr = clampf(pl.ammo - float(i), 0.0, 1.0)
			var br = Rect2(fp.x - 46.0 + float(i) * 31.0, fp.y + 12.0, 28.0, 8.0)
			draw_rect(br.grow(2.0), Style.OUTLINE)
			draw_rect(br, Color(0.2, 0.15, 0.3))
			draw_rect(Rect2(br.position, Vector2(br.size.x * fr, br.size.y)), Color(1.0, 0.7, 0.15))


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
	# Angriff
	var pressed = atk_id != -1
	var col = Color(0.65, 0.18, 0.18) if pressed else Color(0.92, 0.28, 0.28)
	if pressed:
		draw_circle(atk_c, atk_r * 1.8, Color(1, 1, 1, 0.08))
		draw_arc(atk_c, atk_r * 1.8, 0.0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
	draw_circle(atk_c, atk_r + 5.0, Style.OUTLINE)
	draw_circle(atk_c, atk_r, col)
	draw_circle(atk_c + Vector2(0, -atk_r * 0.28), atk_r * 0.6, col.lightened(0.15))
	Glyph.paint(self, "target", atk_c, 54)
	if pressed and aim_vec.length() > 0.05:
		var kp = atk_c + aim_vec * atk_r * 1.8
		draw_circle(kp, 22.0, Color(1, 1, 1, 0.65))
		draw_arc(kp, 22.0, 0.0, TAU, 24, Style.OUTLINE, 3.0)
	# Super
	var ready = pl.charge >= 100.0
	var sc = Color(1.0, 0.8, 0.15) if ready else Color(0.28, 0.25, 0.4)
	var sr = sup_r + (sin(t * 8.0) * 3.0 if ready else 0.0)
	draw_circle(sup_c, sr + 5.0, Style.OUTLINE)
	draw_circle(sup_c, sr, sc)
	if not ready:
		draw_arc(sup_c, sr - 4.0, -PI * 0.5, -PI * 0.5 + TAU * pl.charge / 100.0, 40, Color(1.0, 0.8, 0.15), 8.0)
	Glyph.paint(self, "bolt", sup_c, 40)


func _draw_topbar(s: Vector2, pl) -> void:
	var m = int(arena.match_time) / 60
	var sec = int(arena.match_time) % 60
	_text(Vector2(s.x * 0.5, 50.0), "%d:%02d" % [m, sec], 34)
	Glyph.paint(self, "skull", Vector2(s.x - 120.0, 44.0), 44)
	_text(Vector2(s.x - 62.0, 58.0), str(arena.alive_count()), 40)
	Glyph.paint(self, "cube", Vector2(s.x - 36.0, 106.0), 34)
	_text(Vector2(s.x - 82.0, 118.0), str(pl.power), 28)


func _draw_minimap(s: Vector2, pl) -> void:
	var sz = 130.0
	var r = Rect2(s.x - sz - 20.0, 150.0, sz, sz)
	draw_rect(r.grow(4.0), Style.OUTLINE)
	draw_rect(r, Color(0.2, 0.5, 0.3, 0.75))
	var k = sz / (arena.half * 2.0 + 4.0)
	var c = r.position + r.size * 0.5
	if arena.gas_radius < arena.half:
		var gr = arena.gas_radius * k
		draw_arc(c, gr, 0.0, TAU, 40, Color(0.7, 1.0, 0.3), 2.0)
	for b in arena.blocks:
		if b["kind"] == "crate":
			draw_rect(Rect2(c + Vector2(b["pos"].x, b["pos"].z) * k - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.9, 0.65, 0.3))
	for cu in arena.cubes:
		draw_circle(c + Vector2(cu.position.x, cu.position.z) * k, 2.0, Color(0.4, 1.0, 0.5))
	for f in arena.fighters:
		if not f.alive:
			continue
		var p = c + Vector2(f.global_position.x, f.global_position.z) * k
		if f == pl:
			draw_circle(p, 5.0, Style.OUTLINE)
			draw_circle(p, 3.5, Color(0.4, 0.8, 1.0))
		elif f.visible:
			draw_circle(p, 3.5, Color(1.0, 0.3, 0.3))
