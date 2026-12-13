class_name Lobby
extends Node
# Hauptmenü mit fünf Seiten: Spielen, Brawler, Shop, Quests, Sammlung.
# 3D-Bühne mit dem gewählten Brawler in der Mitte, Profilleiste oben, Navigation unten.

signal play_pressed

const PAGES = ["play", "brawler", "shop", "quests", "collection"]
const PAGE_NAMES = {"play": "Spielen", "brawler": "Brawler", "shop": "Shop", "quests": "Quests", "collection": "Sammlung"}
const BLUE = Color(0.25, 0.32, 0.8)
const PANEL = Color(0.12, 0.1, 0.4, 0.94)

var world_root = null
var pivot = null
var model = null
var podium_top = null
var decor = []
var t = 0.0
var view_id = ""
var page = ""
var pages = {}
var nav_btns = {}
var portraits = {}
var sel_tween = null
var settings_panel = null
var toast = null
var toast_tween = null

var lvl_label = null
var xp_bar = null
var xp_label = null
var coin_label = null
var trophy_label = null

var mode_btns = {}
var diff_btns = {}
var mode_name = null
var mode_desc = null
var mode_goal = null
var sel_info = null
var map_thumb = null
var map_name = null
var map_desc = null
var play_btn = null

var grid = null
var detail = null
var shop_box = null
var quest_box = null
var coll_box = null


func _ready() -> void:
	view_id = Game.selected
	_build_3d()
	_make_portraits()
	_build_ui()
	_show_model(Game.selected)
	_goto("play", false)
	_refresh_all()


# ---------------- 3D ----------------

func _build_3d() -> void:
	world_root = Node3D.new()
	add_child(world_root)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.17, 0.2, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 1.0)
	env.ambient_light_energy = 0.8
	var we = WorldEnvironment.new()
	we.environment = env
	world_root.add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.0
	world_root.add_child(sun)
	var cam = Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0, 2.7, 8.8)
	cam.rotation_degrees = Vector3(-9, 0, 0)
	world_root.add_child(cam)
	cam.make_current()

	var floor_disc = Style.cylinder(16.0, 16.0, 0.2, Color(0.22, 0.28, 0.74), 0.0)
	floor_disc.position = Vector3(0, -0.1, -2.0)
	world_root.add_child(floor_disc)
	var ring = Style.cylinder(2.1, 2.1, 0.25, Color(0.1, 0.12, 0.4), 0.03)
	ring.position = Vector3(0, 0.125, 0)
	world_root.add_child(ring)
	podium_top = Style.cylinder(1.75, 1.75, 0.2, Color(1.0, 0.8, 0.2), 0.03)
	podium_top.position = Vector3(0, 0.35, 0)
	world_root.add_child(podium_top)

	pivot = Node3D.new()
	pivot.position = Vector3(0, 0.45, 0)
	world_root.add_child(pivot)

	var cols = [Color(1.0, 0.8, 0.2), Color(1.0, 0.45, 0.7), Color(0.3, 0.9, 1.0), Color(0.6, 1.0, 0.45), Color(0.8, 0.55, 1.0)]
	for i in 18:
		var n = null
		var c = cols[i % cols.size()]
		if i % 3 == 0:
			n = Style.sphere(randf_range(0.2, 0.4), c, 1.0, 0.04)
		elif i % 3 == 1:
			var sz = randf_range(0.3, 0.6)
			n = Style.box(Vector3(sz, sz, sz), c, 0.04)
		else:
			n = Style.cylinder(0.0, randf_range(0.25, 0.4), randf_range(0.5, 0.8), c, 0.03)
		var side = -1.0 if i % 2 == 0 else 1.0
		var by = randf_range(0.4, 5.0)
		n.position = Vector3(side * randf_range(2.8, 9.0), by, randf_range(-7.0, -1.5))
		world_root.add_child(n)
		decor.append({"n": n, "sp": randf_range(0.4, 1.4), "y": by, "ph": randf() * TAU})


func _make_portraits() -> void:
	for id in Game.order:
		var sv = SubViewport.new()
		sv.size = Vector2i(160, 160)
		sv.transparent_bg = true
		sv.own_world_3d = true
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(sv)
		var env = Environment.new()
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.85, 0.85, 1.0)
		env.ambient_light_energy = 0.8
		var we = WorldEnvironment.new()
		we.environment = env
		sv.add_child(we)
		var sun = DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, 25, 0)
		sv.add_child(sun)
		var cam = Camera3D.new()
		cam.fov = 32.0
		cam.position = Vector3(0, 1.5, 5.6)
		cam.rotation_degrees = Vector3(-2, 0, 0)
		sv.add_child(cam)
		var m = BrawlerModel.new()
		sv.add_child(m)
		m.build(id)
		m.rotation.y = PI - 0.3
		portraits[id] = sv.get_texture()


func _show_model(id: String) -> void:
	if model != null and model.has_meta("id") and model.get_meta("id") == id:
		return
	if sel_tween != null:
		sel_tween.kill()
	if model != null:
		model.queue_free()
	model = BrawlerModel.new()
	model.set_meta("id", id)
	pivot.add_child(model)
	model.build(id)
	model.rotation.y = PI
	model.scale = Vector3(0.2, 0.2, 0.2)
	sel_tween = create_tween()
	sel_tween.tween_property(model, "scale", Vector3(1.25, 1.25, 1.25), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	podium_top.material_override.set_shader_parameter("albedo", Game.BRAWLERS[id]["accent"])


# ---------------- UI-Gerüst ----------------

func _label(text: String, size: int = 24, col: Color = Color.WHITE, outline: int = 6) -> Label:
	var l = Style.label(text, size, col, outline)
	return l


func _vbox(sep: int = 8) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _panel(col: Color = PANEL, radius: int = 22) -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panel(col, radius))
	return p


func _clear(n) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _btn(text: String, col: Color, fsize: int, msize: Vector2, cb: Callable) -> Button:
	var b = Style.button(text, col, fsize, msize)
	b.pressed.connect(cb)
	return b


func _disabled_btn(text: String, fsize: int, msize: Vector2) -> Button:
	var b = Style.button(text, Color(0.32, 0.32, 0.42), fsize, msize)
	b.disabled = true
	b.add_theme_stylebox_override("disabled", Style.sb(Color(0.32, 0.32, 0.42)))
	b.add_theme_color_override("font_disabled_color", Color(0.85, 0.85, 0.9))
	return b


func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = MarginContainer.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_right", 24)
	root.add_theme_constant_override("margin_top", 14)
	root.add_theme_constant_override("margin_bottom", 16)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	root.add_child(vb)

	_build_top(vb)

	var content = Control.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(content)
	for p in PAGES:
		var pg = Control.new()
		pg.visible = false
		pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(pg)
		pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pages[p] = pg
	_build_play(pages["play"])
	_build_brawler(pages["brawler"])
	_build_simple_page(pages["shop"], "shop")
	_build_simple_page(pages["quests"], "quests")
	_build_simple_page(pages["collection"], "collection")

	var nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(nav)
	for p in PAGES:
		var b = Style.button(PAGE_NAMES[p], BLUE, 28, Vector2(220, 70))
		b.pressed.connect(_goto.bind(p, true))
		nav.add_child(b)
		nav_btns[p] = b

	settings_panel = SettingsPanel.new()
	settings_panel.dev_code = true
	settings_panel.redeemed.connect(_on_code_redeemed)
	settings_panel.visible = false
	layer.add_child(settings_panel)

	toast = _panel(Color(0.1, 0.4, 0.2, 0.96), 18)
	toast.visible = false
	layer.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 96.0


func _build_top(vb) -> void:
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)

	var prof = _panel(Color(0.12, 0.1, 0.4), 18)
	top.add_child(prof)
	var ph = HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	prof.add_child(ph)
	var badge = _panel(Color(1.0, 0.72, 0.1), 26)
	ph.add_child(badge)
	lvl_label = _label("1", 32, Color.WHITE, 8)
	lvl_label.custom_minimum_size = Vector2(44, 0)
	lvl_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(lvl_label)
	var pv = _vbox(2)
	ph.add_child(pv)
	pv.add_child(_label("Spieler", 22, Color(0.85, 0.9, 1.0), 5))
	xp_bar = Style.pbar(Color(0.4, 0.85, 1.0), 16)
	xp_bar.custom_minimum_size = Vector2(170, 16)
	pv.add_child(xp_bar)
	xp_label = _label("", 16, Color(0.85, 0.9, 1.0), 4)
	pv.add_child(xp_label)

	var cc = _panel(Color(0.12, 0.1, 0.4), 18)
	top.add_child(cc)
	var ch = HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	cc.add_child(ch)
	var coin = _coin(34)
	ch.add_child(coin)
	coin_label = _label("0", 34, Color(1.0, 0.85, 0.2), 8)
	ch.add_child(coin_label)

	var tc = _panel(Color(0.12, 0.1, 0.4), 18)
	top.add_child(tc)
	var th = HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	tc.add_child(th)
	th.add_child(Glyph.new("trophy", 40))
	trophy_label = _label("0", 34, Color(1.0, 0.85, 0.2), 8)
	th.add_child(trophy_label)

	var title = _label("TURBO ARENA", 52, Color(1.0, 0.85, 0.2), 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = -0.03
	top.add_child(title)

	var gear = _btn("Einstellungen", Color(0.3, 0.35, 0.75), 22, Vector2(200, 62), _open_settings)
	top.add_child(gear)


func _coin(sz: float) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_circle(c.size * 0.5, sz * 0.5, Style.OUTLINE)
		c.draw_circle(c.size * 0.5, sz * 0.5 - 3.0, Color(1.0, 0.8, 0.15))
		c.draw_circle(c.size * 0.5, sz * 0.28, Color(1.0, 0.92, 0.5)))
	return c


func _on_code_redeemed() -> void:
	_refresh_all()
	_toast("Alle Brawler freigeschaltet!")


func _open_settings() -> void:
	Sfx.play("click")
	settings_panel.refresh()
	settings_panel.visible = true


# ---------------- Seite: Spielen ----------------

func _build_play(pg) -> void:
	var hb = HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var left = _panel()
	hb.add_child(left)
	var lv = _vbox(10)
	lv.custom_minimum_size = Vector2(300, 0)
	left.add_child(lv)
	lv.add_child(_label("MODUS", 30, Color(1.0, 0.85, 0.2), 8))
	for id in ["solo", "duo", "gems", "heist"]:
		var b = Style.button(Game.MODES[id]["name"], BLUE, 26, Vector2(290, 62))
		b.pressed.connect(_set_mode.bind(id))
		lv.add_child(b)
		mode_btns[id] = b
	lv.add_child(_label("ARENA", 20, Color(0.75, 0.85, 1.0), 5))
	var mh = HBoxContainer.new()
	mh.add_theme_constant_override("separation", 6)
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	lv.add_child(mh)
	var bl = Style.button("<", BLUE, 26, Vector2(56, 84))
	bl.pressed.connect(_cycle_map.bind(-1))
	mh.add_child(bl)
	map_thumb = MapThumb.new()
	map_thumb.custom_minimum_size = Vector2(96, 96)
	mh.add_child(map_thumb)
	var br = Style.button(">", BLUE, 26, Vector2(56, 84))
	br.pressed.connect(_cycle_map.bind(1))
	mh.add_child(br)

	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sp)

	var right = _panel()
	hb.add_child(right)
	var rv = _vbox(8)
	rv.custom_minimum_size = Vector2(350, 0)
	right.add_child(rv)
	mode_name = _label("", 36, Color(1.0, 0.85, 0.2), 10)
	rv.add_child(mode_name)
	mode_goal = _label("", 20, Color(0.5, 1.0, 0.6), 5)
	mode_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_goal.custom_minimum_size = Vector2(340, 0)
	rv.add_child(mode_goal)
	mode_desc = _label("", 19, Color(0.9, 0.92, 1.0), 4)
	mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_desc.custom_minimum_size = Vector2(340, 96)
	rv.add_child(mode_desc)
	map_name = _label("", 22, Color(1.0, 0.85, 0.2), 6)
	rv.add_child(map_name)
	map_desc = _label("", 15, Color(0.9, 0.92, 1.0), 3)
	map_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_desc.custom_minimum_size = Vector2(340, 44)
	rv.add_child(map_desc)
	rv.add_child(_label("BOT-SCHWIERIGKEIT", 20, Color(0.75, 0.85, 1.0), 5))
	var dh = HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	rv.add_child(dh)
	for id in ["easy", "normal", "hard"]:
		var b2 = Style.button(Game.DIFFS[id]["name"], BLUE, 20, Vector2(108, 52))
		b2.pressed.connect(_set_diff.bind(id))
		dh.add_child(b2)
		diff_btns[id] = b2
	sel_info = _label("", 20, Color(0.9, 0.92, 1.0), 5)
	sel_info.visible = false
	rv.add_child(sel_info)

	var cb = CenterContainer.new()
	cb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(cb)
	cb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	cb.offset_top = -120.0
	play_btn = _btn("SPIELEN", Color(1.0, 0.72, 0.1), 48, Vector2(380, 100), _on_play)
	cb.add_child(play_btn)
	play_btn.pivot_offset = Vector2(190, 50)
	var pulse = create_tween().set_loops()
	pulse.tween_property(play_btn, "modulate", Color(1.12, 1.12, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play_btn, "modulate", Color(1, 1, 1), 0.7).set_trans(Tween.TRANS_SINE)


func _set_mode(id: String) -> void:
	Game.mode = id
	Game.save_data()
	Sfx.play("click")
	_refresh_play()


func _cycle_map(dir: int) -> void:
	var ids = ["random"] + MapDefs.IDS
	var i = ids.find(Game.map_id)
	if i < 0:
		i = 0
	Game.map_id = ids[(i + dir + ids.size()) % ids.size()]
	Game.save_data()
	Sfx.play("click")
	_refresh_play()


func _set_diff(id: String) -> void:
	Game.difficulty = id
	Game.save_data()
	Sfx.play("click")
	_refresh_play()


func _refresh_play() -> void:
	for id in mode_btns:
		Style.style_button(mode_btns[id], Game.MODES[id]["color"] if id == Game.mode else BLUE)
	for id in diff_btns:
		Style.style_button(diff_btns[id], Color(1.0, 0.72, 0.1) if id == Game.difficulty else BLUE)
	var m = Game.MODES[Game.mode]
	mode_name.text = m["name"]
	mode_goal.text = "Ziel: " + String(m["goal"])
	mode_desc.text = m["desc"]
	map_thumb.setup(Game.map_id, Game.mode)
	if Game.map_id == "random":
		map_name.text = "Zufällige Arena"
		map_desc.text = "Eine der fünf Welten wird zufällig gewählt."
	else:
		map_name.text = String(MapDefs.theme(Game.map_id)["name"])
		map_desc.text = String(MapDefs.theme(Game.map_id)["desc"])
	var d = Game.BRAWLERS[Game.selected]
	sel_info.text = "Dein Brawler: %s  (%d Pokale)" % [d["name"], int(Game.trophies.get(Game.selected, 0))]


func _on_play() -> void:
	Sfx.play("click")
	play_pressed.emit()


# ---------------- Seite: Brawler ----------------

func _build_brawler(pg) -> void:
	var hb = HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left = _panel()
	hb.add_child(left)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(460, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sp)
	var right = _panel()
	hb.add_child(right)
	var dsc = ScrollContainer.new()
	dsc.custom_minimum_size = Vector2(380, 0)
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(dsc)
	detail = _vbox(4)
	detail.custom_minimum_size = Vector2(360, 0)
	dsc.add_child(detail)


func _card(id: String, msize: Vector2, selected: bool, show_trophies: bool = true) -> Button:
	var owned = Game.is_owned(id)
	var col = BLUE
	if selected:
		col = Color(1.0, 0.72, 0.1)
	elif not owned:
		col = Color(0.26, 0.26, 0.38)
	var b = Style.button("", col, 20, msize)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -6.0
	var tr = TextureRect.new()
	tr.texture = portraits[id]
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, msize.y - 56.0)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not owned:
		tr.modulate = Color(0.25, 0.25, 0.3, 0.9)
	v.add_child(tr)
	var nl = _label(Game.BRAWLERS[id]["name"], 20, Color.WHITE, 5)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var sub = ""
	var scol = Game.rarity_color(id)
	if not owned:
		sub = "Gesperrt"
		scol = Color(0.8, 0.8, 0.9)
	elif show_trophies:
		sub = "%d Pokale" % int(Game.trophies.get(id, 0))
		scol = Color(1.0, 0.9, 0.5)
	else:
		sub = Game.BRAWLERS[id]["rarity"]
	var sl = _label(sub, 15, scol, 4)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sl)
	return b


func _refresh_grid() -> void:
	_clear(grid)
	for id in Game.order:
		var b = _card(id, Vector2(142, 106), id == view_id)
		b.pressed.connect(_pick.bind(id))
		grid.add_child(b)


func _pick(id: String) -> void:
	Sfx.play("click")
	view_id = id
	_show_model(id)
	_refresh_grid()
	_refresh_detail()


func _super_info(id: String) -> String:
	var s = Game.BRAWLERS[id]["sup"]
	match String(s["type"]):
		"ring":
			return "%d Schüsse in alle Richtungen, Reichweite %.0f" % [int(s["n"]), float(s["range"])]
		"cone":
			return "Fächer %d°, %d Schüsse, Reichweite %.0f" % [int(s["angle"]), int(s["n"]), float(s["range"])]
		"beam":
			return "Gerader Strahl, Reichweite %.0f, durchschlägt" % float(s["range"])
		"slam":
			return "Kreis um dich, Radius %.1f" % float(s["radius"])
		"heal":
			return "Heilkreis um dich, Radius %.1f" % float(s["radius"])
		"boost":
			return "Kreis um dich, Radius %.1f, %.1f s" % [float(s["radius"]), float(s["dur"])]
		"dash":
			return "Sprint %.1f Felder, Breite %.1f" % [float(s["range"]), float(s["width"])]
		"bomb":
			return "Zielkreis Radius %.1f, Wurfweite %.0f" % [float(s["radius"]), float(s["range"])]
		"pull":
			return "Sog-Zielkreis Radius %.1f, Wurfweite %.0f" % [float(s["radius"]), float(s["range"])]
		"shield":
			return "Kreis um dich, Radius %.1f, %.1f s, %d%% weniger Schaden" % [float(s["radius"]), float(s["dur"]), int(float(s["reduce"]) * 100.0)]
	return ""


func _stat(glyph: String, col: Color, ratio: float) -> StatBar:
	var s = StatBar.new(glyph, col)
	s.custom_minimum_size = Vector2(350, 30)
	s.ratio = ratio
	return s


func _refresh_detail() -> void:
	_clear(detail)
	var id = view_id
	var d = Game.BRAWLERS[id]
	var nl = _label(d["name"], 40, Color(1.0, 0.85, 0.2), 10)
	detail.add_child(nl)
	detail.add_child(_label("%s - %s | %d Pokale" % [d["role"], d["rarity"], int(Game.trophies.get(id, 0))], 18, Game.rarity_color(id), 5))
	var desc = _label(d["desc"], 15, Color(0.9, 0.92, 1.0), 4)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(350, 0)
	detail.add_child(desc)
	var dps = float(d["damage"]) * float(d["count"]) / maxf(0.5, float(d["reload"]))
	detail.add_child(_stat("heart", Color(0.4, 0.9, 0.4), float(d["hp"]) / 6500.0))
	detail.add_child(_stat("dmg", Color(1.0, 0.45, 0.35), dps / 1400.0))
	detail.add_child(_stat("speed", Color(0.4, 0.85, 1.0), float(d["speed"]) / 6.2))
	detail.add_child(_stat("target", Color(1.0, 0.8, 0.25), float(d["range"]) / 16.0))
	var info = "Reichweite %s | %d Schuss%s" % [Game.range_text(id), int(d["count"]), "" if int(d["count"]) == 1 else "e"]
	if float(d["spread"]) > 0.0:
		info += " | %d° Streuung" % int(d["spread"])
	if bool(d["pierce"]):
		info += " | durchschlägt"
	var il = _label(info, 15, Color(0.85, 0.9, 1.0), 4)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	il.custom_minimum_size = Vector2(350, 0)
	detail.add_child(il)
	detail.add_child(_label("Super: " + String(d["sup"]["name"]), 20, Color(1.0, 0.85, 0.2), 6))
	var sd = _label(String(d["sup"]["desc"]) + "\n" + _super_info(id), 15, Color(0.9, 0.92, 1.0), 4)
	sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sd.custom_minimum_size = Vector2(350, 0)
	detail.add_child(sd)
	detail.add_child(_action_button(id))


func _action_button(id: String) -> Button:
	var sz = Vector2(350, 56)
	if Game.is_owned(id):
		if Game.selected == id:
			return _disabled_btn("Ausgewählt", 26, sz)
		return _btn("Auswählen", Color(0.2, 0.75, 0.3), 28, sz, _select.bind(id))
	var d = Game.BRAWLERS[id]
	if Game.level < int(d["min_level"]):
		return _disabled_btn("Ab Level %d" % int(d["min_level"]), 24, sz)
	if Game.coins < int(d["cost"]):
		return _disabled_btn("%d Münzen (zu wenig)" % int(d["cost"]), 22, sz)
	return _btn("Freischalten: %d Münzen" % int(d["cost"]), Color(1.0, 0.72, 0.1), 22, sz, _buy.bind(id))


func _select(id: String) -> void:
	if not Game.is_owned(id):
		return
	Sfx.play("click")
	Game.selected = id
	Game.save_data()
	_refresh_all()


func _buy(id: String) -> void:
	if Game.unlock(id):
		Sfx.play("win")
		_toast("%s freigeschaltet!" % Game.BRAWLERS[id]["name"])
		_refresh_all()
	else:
		Sfx.play("click")


# ---------------- Seiten: Shop, Quests, Sammlung ----------------

func _build_simple_page(pg, kind: String) -> void:
	var p = _panel()
	pg.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = _vbox(10)
	p.add_child(box)
	match kind:
		"shop":
			shop_box = box
		"quests":
			quest_box = box
		"collection":
			coll_box = box


func _refresh_shop() -> void:
	_clear(shop_box)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	shop_box.add_child(hb)
	hb.add_child(_label("SHOP", 40, Color(1.0, 0.85, 0.2), 10))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	if Game.gift_ready():
		hb.add_child(_btn("Tagesgeschenk abholen", Color(0.2, 0.75, 0.3), 26, Vector2(400, 64), _claim_gift))
	else:
		hb.add_child(_disabled_btn("Tagesgeschenk: morgen wieder", 24, Vector2(440, 64)))
	var info = _label("Münzen verdienst du durch Matches, Level-Ups und Quests. Neue Brawler brauchen Münzen und ein Mindestlevel.", 18, Color(0.85, 0.9, 1.0), 4)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(1100, 0)
	shop_box.add_child(info)
	var g = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	shop_box.add_child(g)
	var any = false
	for id in Game.order:
		if Game.is_owned(id):
			continue
		any = true
		g.add_child(_offer(id))
	if not any:
		shop_box.add_child(_label("Du hast alle Brawler freigeschaltet!", 30, Color(0.5, 1.0, 0.6), 8))


func _offer(id: String) -> PanelContainer:
	var d = Game.BRAWLERS[id]
	var p = _panel(Color(0.2, 0.18, 0.55), 18)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var tr = TextureRect.new()
	tr.texture = portraits[id]
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(96, 84)
	h.add_child(tr)
	var v = _vbox(4)
	v.custom_minimum_size = Vector2(250, 0)
	h.add_child(v)
	v.add_child(_label(d["name"], 28, Color.WHITE, 7))
	v.add_child(_label("%s - %s" % [d["rarity"], d["role"]], 16, Game.rarity_color(id), 4))
	v.add_child(_label("Level %d | %d Münzen" % [int(d["min_level"]), int(d["cost"])], 18, Color(1.0, 0.9, 0.5), 4))
	if Game.can_unlock(id):
		v.add_child(_btn("Kaufen", Color(1.0, 0.72, 0.1), 24, Vector2(240, 52), _buy.bind(id)))
	elif Game.level < int(d["min_level"]):
		v.add_child(_disabled_btn("Ab Level %d" % int(d["min_level"]), 22, Vector2(240, 52)))
	else:
		v.add_child(_disabled_btn("Zu wenig Münzen", 22, Vector2(240, 52)))
	return p


func _claim_gift() -> void:
	var a = Game.claim_gift()
	if a > 0:
		Sfx.play("win")
		_toast("+%d Münzen" % a)
		_refresh_all()


func _refresh_quests() -> void:
	_clear(quest_box)
	var hb = HBoxContainer.new()
	quest_box.add_child(hb)
	hb.add_child(_label("TAGES-QUESTS", 40, Color(1.0, 0.85, 0.2), 10))
	var hb2 = HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 20)
	quest_box.add_child(hb2)
	var qv = _vbox(10)
	qv.custom_minimum_size = Vector2(760, 0)
	hb2.add_child(qv)
	for i in Game.quests.size():
		qv.add_child(_quest_row(i))
	var lp = _panel(Color(0.2, 0.18, 0.55), 18)
	hb2.add_child(lp)
	var lv = _vbox(6)
	lv.custom_minimum_size = Vector2(340, 0)
	lp.add_child(lv)
	lv.add_child(_label("Level %d" % Game.level, 40, Color(1.0, 0.85, 0.2), 10))
	var b = Style.pbar(Color(0.4, 0.85, 1.0), 22)
	b.value = float(Game.xp) / float(Game.xp_need())
	lv.add_child(b)
	lv.add_child(_label("%d / %d XP" % [Game.xp, Game.xp_need()], 20, Color(0.85, 0.9, 1.0), 5))
	lv.add_child(_label("Belohnung beim nächsten Level: %d Münzen" % (40 + 10 * (Game.level + 1)), 17, Color(1.0, 0.9, 0.5), 4))
	var xl = _label("XP gibt es für Matches, Platzierung, besiegte Gegner, Schaden und Quests.", 16, Color(0.85, 0.9, 1.0), 4)
	xl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	xl.custom_minimum_size = Vector2(330, 0)
	lv.add_child(xl)


func _quest_row(i: int) -> PanelContainer:
	var q = Game.quests[i]
	var p = _panel(Color(0.2, 0.18, 0.55), 18)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var v = _vbox(4)
	v.custom_minimum_size = Vector2(480, 0)
	h.add_child(v)
	v.add_child(_label(q["text"], 24, Color.WHITE, 6))
	var pb = Style.pbar(Color(0.45, 0.95, 0.5), 18)
	pb.value = float(q["prog"]) / float(q["goal"])
	v.add_child(pb)
	v.add_child(_label("%d / %d   |   +%d Münzen, +%d XP" % [int(q["prog"]), int(q["goal"]), int(q["coins"]), int(q["xp"])], 16, Color(1.0, 0.9, 0.5), 4))
	if bool(q["claimed"]):
		h.add_child(_disabled_btn("Erledigt", 22, Vector2(200, 60)))
	elif Game.quest_done(q):
		h.add_child(_btn("Abholen", Color(0.2, 0.75, 0.3), 26, Vector2(200, 60), _claim_quest.bind(i)))
	else:
		h.add_child(_disabled_btn("Läuft", 22, Vector2(200, 60)))
	return p


func _claim_quest(i: int) -> void:
	var lv = Game.level
	var q = Game.quests[i]
	var c = int(q["coins"])
	var x = int(q["xp"])
	if Game.claim_quest(i):
		Sfx.play("win")
		var txt = "+%d Münzen, +%d XP" % [c, x]
		if Game.level > lv:
			txt += "  -  LEVEL %d!" % Game.level
		_toast(txt)
		_refresh_all()


func _refresh_collection() -> void:
	_clear(coll_box)
	var hb = HBoxContainer.new()
	coll_box.add_child(hb)
	hb.add_child(_label("SAMMLUNG", 40, Color(1.0, 0.85, 0.2), 10))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(Glyph.new("trophy", 40))
	hb.add_child(_label(" %d Pokale gesamt" % Game.total_trophies(), 30, Color(1.0, 0.9, 0.5), 8))
	var g = GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	coll_box.add_child(g)
	for id in Game.order:
		var b = _card(id, Vector2(200, 130), false)
		b.pressed.connect(_open_from_collection.bind(id))
		g.add_child(b)
	var st = Game.stats
	var line = "Matches: %d   |   Siege: %d   |   Besiegte Gegner: %d   |   Schaden: %d   |   Gesammelt: %d" % [int(st["matches"]), int(st["wins"]), int(st["kills"]), int(st["damage"]), int(st["collected"])]
	coll_box.add_child(_label(line, 20, Color(0.85, 0.9, 1.0), 5))


func _open_from_collection(id: String) -> void:
	view_id = id
	_goto("brawler", true)


# ---------------- Navigation und Aktualisierung ----------------

func _goto(name: String, animate: bool = true) -> void:
	if name == page and animate:
		return
	if animate:
		Sfx.play("click")
	var old = pages.get(page)
	page = name
	if old != null:
		old.visible = false
	var nw = pages[name]
	nw.visible = true
	if animate:
		nw.modulate.a = 0.0
		var tw = create_tween()
		tw.tween_property(nw, "modulate:a", 1.0, 0.18)
	var show3d = (name == "play" or name == "brawler")
	world_root.visible = show3d
	if name == "brawler":
		_show_model(view_id)
	elif name == "play":
		view_id = Game.selected
		_show_model(Game.selected)
	_refresh_all()


func _refresh_all() -> void:
	lvl_label.text = str(Game.level)
	xp_bar.value = float(Game.xp) / float(Game.xp_need())
	xp_label.text = "%d / %d XP" % [Game.xp, Game.xp_need()]
	coin_label.text = str(Game.coins)
	trophy_label.text = str(Game.total_trophies())
	for p in nav_btns:
		Style.style_button(nav_btns[p], Color(1.0, 0.72, 0.1) if p == page else BLUE)
	match page:
		"play":
			_refresh_play()
		"brawler":
			_refresh_grid()
			_refresh_detail()
		"shop":
			_refresh_shop()
		"quests":
			_refresh_quests()
		"collection":
			_refresh_collection()


func _toast(text: String) -> void:
	for c in toast.get_children():
		c.queue_free()
	toast.add_child(_label(text, 30, Color.WHITE, 8))
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 96.0
	if toast_tween != null:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.8)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.4)
	toast_tween.tween_callback(func(): toast.visible = false)


func _process(delta: float) -> void:
	t += delta
	if pivot != null:
		pivot.rotation.y = sin(t * 0.9) * 0.45 + 0.15
	for d in decor:
		var n = d["n"]
		n.rotation.y += delta * d["sp"]
		n.rotation.x += delta * d["sp"] * 0.6
		n.position.y = d["y"] + sin(t * 1.2 + d["ph"]) * 0.25
