class_name Lobby
extends Node
# Hauptmenü mit fünf Seiten: Spielen, Brawler, Shop, Quests, Sammlung.
# 3D-Bühne mit dem gewählten Brawler in der Mitte, Profilleiste oben, Navigation unten.

signal play_pressed
signal train_pressed(id)

const PAGES = ["play", "brawler", "creator", "collection", "shop", "quests", "profile"]
const PAGE_NAMES = {"play": "Spielen", "brawler": "Brawler", "creator": "Creator", "collection": "Trios", "shop": "Shop", "quests": "Quests", "profile": "Profil"}
const ROLES = ["Tank", "Assassine", "Schadensverursacher", "Scharfschütze", "Artillerie", "Unterstützer", "Kontrolleur", "Wandbrecher"]
const RARITIES = ["Start", "Selten", "Episch", "Mythisch", "Legendär", "Eigener"]
const STATES = ["Alle", "Freigeschaltet", "Gesperrt", "Favoriten"]
const BLUE = Color(0.25, 0.32, 0.8)
const PANEL = Color(0.07, 0.09, 0.27, 0.95)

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
var mode_sel = null
var modebar_btn = null
var tag_label = null
var back_btn = null
var br_view = "grid"
var grid_view = null
var detail_view = null
var br_title = null

var grid = null
var detail = null
var shop_box = null
var quest_box = null
var coll_box = null
var cam_node = null
var skin_preview = {}
var skin_preview_id = ""
var skin_panel = null
var portrait_vps = {}
var prof_box = null
var filt = {"trio": "", "role": "", "rar": "", "state": "Alle"}
var filt_btns = {}
var ident_box = null
var spin = 0.0
var demo_root = null
var demo: Dictionary = {}
var dragging = false


var menu_env = null
var halos: Array = []
var floor_mat = null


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
	menu_env = env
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
	cam_node = cam

	var floor_disc = Style.cylinder(16.0, 16.0, 0.2, Color(0.22, 0.28, 0.74), 0.0)
	floor_mat = floor_disc.material_override
	floor_disc.position = Vector3(0, -0.1, -2.0)
	world_root.add_child(floor_disc)
	var ring = Style.cylinder(2.1, 2.1, 0.25, Color(0.1, 0.12, 0.4), 0.03)
	ring.position = Vector3(0, 0.125, 0)
	world_root.add_child(ring)
	podium_top = Style.cylinder(1.75, 1.75, 0.2, Color(1.0, 0.8, 0.2), 0.03)
	podium_top.position = Vector3(0, 0.35, 0)
	world_root.add_child(podium_top)

	# Tribünen links und rechts (einfache Stufen mit Lichtleisten)
	for sd in [-1.0, 1.0]:
		for ti in 3:
			var tier = Style.box(Vector3(2.4, 0.9 * float(ti + 1), 10.0), Color(0.16, 0.14, 0.42).lightened(0.05 * float(ti)), 0.0)
			tier.position = Vector3(sd * (6.6 + 1.5 * float(ti)), 0.45 * float(ti + 1) - 0.1, -4.5)
			world_root.add_child(tier)
			var strip = Style.box(Vector3(0.12, 0.1, 10.0), Color(1.0, 0.8, 0.3), 0.0)
			strip.material_override.set_shader_parameter("flash", 0.9)
			strip.position = Vector3(sd * (5.45 + 1.5 * float(ti)), 0.9 * float(ti + 1) - 0.1, -4.5)
			world_root.add_child(strip)
		for bi in 2:
			var ban = Style.box(Vector3(0.12, 2.2, 0.9), Color(1.0, 0.45, 0.7) if bi == 0 else Color(1.0, 0.75, 0.2), 0.0)
			ban.position = Vector3(sd * 6.2, 3.8, -2.0 - 3.6 * float(bi))
			world_root.add_child(ban)

	# Heiligenschein-Scheiben hinter dem Podest, Farbe = Trio des Brawlers
	for hi in 3:
		var hr = 3.4 + hi * 1.5
		var hd = Style.cylinder(hr, hr, 0.05, Color(0.3, 0.4, 0.9), 0.0)
		hd.rotation_degrees = Vector3(90, 0, 0)
		hd.position = Vector3(0, 2.3, -3.2 - hi * 0.4)
		world_root.add_child(hd)
		halos.append(hd)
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
		_make_portrait(id)


func _make_portrait(id: String) -> void:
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
	m.set_skin(Game.skin_for(id))
	m.rotation.y = PI - 0.3
	portraits[id] = sv.get_texture()
	portrait_vps[id] = sv


func _tint_world(id: String) -> void:
	var tk = Game.trio_of(id)
	var tc = Game.TRIOS[tk]["color"] if tk != "" else Color(0.4, 0.5, 0.9)
	var bg = Color(0.05, 0.06, 0.2).lerp(tc, 0.32)
	if menu_env != null:
		menu_env.background_color = bg
	for i in halos.size():
		halos[i].material_override.set_shader_parameter("albedo", bg.lerp(tc, 0.18 + 0.12 * i).lightened(0.05 * i))
	if floor_mat != null:
		floor_mat.set_shader_parameter("albedo", bg.darkened(0.25))


func _model_scale() -> float:
	return 0.85 if (page == "brawler" or page == "creator") else 1.25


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
	model.set_skin(skin_preview if skin_preview_id == id and not skin_preview.is_empty() else Game.skin_for(id))
	model.rotation.y = PI
	model.scale = Vector3(0.2, 0.2, 0.2)
	sel_tween = create_tween()
	sel_tween.tween_property(model, "scale", Vector3.ONE * _model_scale(), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	podium_top.material_override.set_shader_parameter("albedo", Game.BRAWLERS[id]["accent"])
	_tint_world(id)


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
	_build_creator(pages["creator"])
	_build_simple_page(pages["shop"], "shop")
	_build_simple_page(pages["quests"], "quests")
	_build_simple_page(pages["collection"], "collection")
	_build_simple_page(pages["profile"], "profile")

	settings_panel = SettingsPanel.new()
	settings_panel.dev_code = true
	settings_panel.redeemed.connect(_on_code_redeemed)
	settings_panel.visible = false
	layer.add_child(settings_panel)

	skin_panel = Control.new()
	skin_panel.visible = false
	layer.add_child(skin_panel)
	skin_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	toast = _panel(Color(0.1, 0.4, 0.2, 0.96), 18)
	toast.visible = false
	layer.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 96.0


func _build_top(vb) -> void:
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)
	back_btn = _btn("Zurück", Color(0.3, 0.35, 0.75), 24, Vector2(140, 62), _on_back)
	back_btn.visible = false
	top.add_child(back_btn)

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
	hb.offset_bottom = -120.0
	hb.visible = false
	mode_sel = hb

	var left = _panel()
	hb.add_child(left)
	var lv = _vbox(10)
	lv.custom_minimum_size = Vector2(300, 0)
	left.add_child(lv)
	lv.add_child(_label("MODUS", 30, Color(1.0, 0.85, 0.2), 8))
	var mg = GridContainer.new()
	mg.columns = 2
	mg.add_theme_constant_override("h_separation", 6)
	mg.add_theme_constant_override("v_separation", 6)
	lv.add_child(mg)
	for id in Game.MODES.keys():
		var b = Style.button(Game.MODES[id]["short"], BLUE, 22, Vector2(142, 52))
		b.pressed.connect(_set_mode.bind(id))
		mg.add_child(b)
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
	rv.add_child(_btn("Fertig", Color(0.2, 0.65, 0.4), 26, Vector2(200, 56), func(): mode_sel.visible = false))

	# Namensschild über dem Brawler
	var tag = _panel(Color(0.1, 0.12, 0.36, 0.92), 16)
	var tgh = HBoxContainer.new()
	tgh.add_theme_constant_override("separation", 8)
	tag.add_child(tgh)
	tgh.add_child(Glyph.new("trophy", 30))
	tag_label = _label("", 26, Color.WHITE, 7)
	tgh.add_child(tag_label)
	pg.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tag.position.y = 4.0

	# Seitenspalten: links Shop, Brawler, Creator, Trios; rechts Quests, Profil, Einstellungen
	var lc = VBoxContainer.new()
	lc.add_theme_constant_override("separation", 8)
	for p in ["shop", "brawler", "creator", "collection"]:
		var nb = Style.button(PAGE_NAMES[p], BLUE, 24, Vector2(170, 74))
		nb.pressed.connect(_goto.bind(p, true))
		lc.add_child(nb)
		nav_btns[p] = nb
	pg.add_child(lc)
	lc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	var rc = VBoxContainer.new()
	rc.add_theme_constant_override("separation", 8)
	for p in ["quests", "profile"]:
		var nb2 = Style.button(PAGE_NAMES[p], BLUE, 24, Vector2(170, 74))
		nb2.pressed.connect(_goto.bind(p, true))
		rc.add_child(nb2)
		nav_btns[p] = nb2
	rc.add_child(_btn("Einstellungen", Color(0.3, 0.35, 0.75), 20, Vector2(170, 74), _open_settings))
	pg.add_child(rc)
	rc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)

	# Unten: Modus-Leiste und SPIELEN
	var bb = HBoxContainer.new()
	bb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(bb)
	bb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bb.offset_top = -112.0
	var sp1 = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb.add_child(sp1)
	modebar_btn = Style.button("", Color(0.12, 0.14, 0.42), 22, Vector2(470, 92))
	modebar_btn.pressed.connect(func(): mode_sel.visible = not mode_sel.visible)
	bb.add_child(modebar_btn)
	var sp2 = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb.add_child(sp2)
	play_btn = _btn("SPIELEN", Color(1.0, 0.72, 0.1), 48, Vector2(340, 100), _on_play)
	bb.add_child(play_btn)
	pg.move_child(hb, -1)
	play_btn.pivot_offset = Vector2(170, 50)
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
	modebar_btn.text = "%s\n%s" % [String(m["name"]), String(m["goal"])]
	tag_label.text = "%s   %d" % [String(Game.BRAWLERS[Game.selected]["name"]), int(Game.trophies.get(Game.selected, 0))]
	var d = Game.BRAWLERS[Game.selected]
	sel_info.text = "Dein Brawler: %s  (%d Pokale)" % [d["name"], int(Game.trophies.get(Game.selected, 0))]


func _on_play() -> void:
	Sfx.play("click")
	play_pressed.emit()


# ---------------- Seite: Brawler ----------------

func _build_brawler(pg) -> void:
	# Rasteransicht: alle Brawler als Karten
	grid_view = _panel(Color(0.12, 0.2, 0.62, 1.0), 0)
	pg.add_child(grid_view)
	grid_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lv = _vbox(8)
	grid_view.add_child(lv)
	var fr = HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	lv.add_child(fr)
	br_title = _label("BRAWLER", 34, Color.WHITE, 8)
	br_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr.add_child(br_title)
	for k in ["trio", "role", "rar", "state"]:
		var fb = Style.button("", Color(0.3, 0.35, 0.75), 16, Vector2(160, 44))
		fb.pressed.connect(_cycle_filter.bind(k))
		fr.add_child(fb)
		filt_btns[k] = fb
	var sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	# Detailansicht: links Infos, Mitte Modell, rechts Gadgets, Starpowers und Werte
	detail_view = HBoxContainer.new()
	detail_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(detail_view)
	detail_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left = _panel(Color(0.07, 0.09, 0.27, 0.88), 22)
	detail_view.add_child(left)
	ident_box = _vbox(6)
	ident_box.custom_minimum_size = Vector2(390, 0)
	left.add_child(ident_box)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_view.add_child(sp)
	var right = _panel(Color(0.07, 0.09, 0.27, 0.88), 22)
	detail_view.add_child(right)
	var dsc = ScrollContainer.new()
	dsc.custom_minimum_size = Vector2(380, 0)
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(dsc)
	detail = _vbox(6)
	detail.custom_minimum_size = Vector2(360, 0)
	dsc.add_child(detail)
	detail_view.visible = false


func _card(id: String, msize: Vector2, selected: bool, show_trophies: bool = true) -> Button:
	var owned = Game.is_owned(id)
	var col = BLUE
	if selected:
		col = Color(1.0, 0.72, 0.1)
	elif not owned:
		col = Color(0.26, 0.26, 0.38)
	var b = Style.button("", col, 20, msize)
	if not selected:
		var tk = Game.trio_of(id)
		var tc = Game.TRIOS[tk]["color"] if tk != "" else Color(0.3, 0.35, 0.75)
		var bgc = Color(0.1, 0.12, 0.3).lerp(tc, 0.35) if owned else Color(0.16, 0.16, 0.24)
		var rc = Game.rarity_color(id) if owned else Color(0.4, 0.4, 0.5)
		b.add_theme_stylebox_override("normal", Style.card_sb(bgc, rc))
		b.add_theme_stylebox_override("hover", Style.card_sb(bgc.lightened(0.12), rc))
		b.add_theme_stylebox_override("pressed", Style.card_sb(bgc.darkened(0.15), rc, true))
	else:
		var sbs = Style.card_sb(Color(1.0, 0.72, 0.1), Color(1, 1, 1))
		b.add_theme_stylebox_override("normal", sbs)
		b.add_theme_stylebox_override("hover", sbs)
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
	var nl = _label(("★ " if Game.favorites.has(id) else "") + String(Game.BRAWLERS[id]["name"]), 20, Color.WHITE, 5)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var sub = ""
	var scol = Game.rarity_color(id)
	if not owned:
		sub = "Lv %d | %d" % [int(Game.BRAWLERS[id]["min_level"]), int(Game.BRAWLERS[id]["cost"])]
		scol = Color(0.85, 0.85, 0.95)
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


func _filter_options(k: String) -> Array:
	match k:
		"trio":
			return [""] + Game.TRIOS.keys()
		"role":
			return [""] + ROLES
		"rar":
			return [""] + RARITIES
	return STATES


func _filter_text(k: String) -> String:
	var v = String(filt[k])
	match k:
		"trio":
			return "Trio: " + ("Alle" if v == "" else String(Game.TRIOS[v]["name"]))
		"role":
			return "Rolle: " + ("Alle" if v == "" else v.left(9))
		"rar":
			return "Rarität: " + ("Alle" if v == "" else v)
	return "Status: " + v


func _cycle_filter(k: String) -> void:
	Sfx.play("click")
	var opts = _filter_options(k)
	var i = opts.find(filt[k])
	filt[k] = opts[(i + 1) % opts.size()]
	_refresh_grid()


func passes_filter(id: String) -> bool:
	var d = Game.BRAWLERS[id]
	if filt["trio"] != "" and Game.trio_of(id) != filt["trio"]:
		return false
	if filt["role"] != "" and Game.role_of(id) != filt["role"]:
		return false
	if filt["rar"] != "" and String(d["rarity"]) != filt["rar"]:
		return false
	match String(filt["state"]):
		"Freigeschaltet":
			return Game.is_owned(id)
		"Gesperrt":
			return not Game.is_owned(id)
		"Favoriten":
			return Game.favorites.has(id)
	return true


func _refresh_grid() -> void:
	for k in filt_btns:
		filt_btns[k].text = _filter_text(k)
	var have = 0
	for bid in Game.order:
		if Game.is_owned(bid):
			have += 1
	br_title.text = "BRAWLER (%d/%d)" % [have, Game.order.size()]
	_clear(grid)
	var n = 0
	for id in Game.order:
		if not passes_filter(id):
			continue
		n += 1
		var b = _card(id, Vector2(205, 150), id == view_id)
		b.pressed.connect(_pick.bind(id))
		grid.add_child(b)
	if n == 0:
		grid.add_child(_label("Keine Treffer", 20, Color(0.8, 0.85, 1.0), 4))


func _pick(id: String) -> void:
	Sfx.play("click")
	view_id = id
	_set_br_view("detail")
	_show_model(id)
	if model != null:
		model.scale = Vector3.ONE * _model_scale()
	_refresh_grid()
	_refresh_detail()


func _set_br_view(v: String) -> void:
	br_view = v
	grid_view.visible = v == "grid"
	detail_view.visible = v == "detail"


func _on_back() -> void:
	if page == "brawler" and br_view == "detail":
		Sfx.play("click")
		_set_br_view("grid")
		return
	_goto("play", true)


func _set_loadout(id: String, kind: String, idx: int) -> void:
	Sfx.play("click")
	var cur = Game.loadout.get(id, {"g": 0, "s": 0}).duplicate()
	cur[kind] = idx
	Game.loadout[id] = cur
	Game.save_data()
	_refresh_detail()


func _loadout_icon(id: String, kind: String, idx: int, item: Dictionary) -> VBoxContainer:
	var chosen = (Game.sel_g(id) if kind == "g" else Game.sel_s(id)) == idx
	var base = Color(0.2, 0.7, 0.35) if kind == "g" else Color(0.9, 0.55, 0.1)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var b = Style.button("", base if chosen else Color(0.2, 0.25, 0.45), 20, Vector2(78, 78))
	b.pressed.connect(_set_loadout.bind(id, kind, idx))
	var gl = Glyph.new("gear" if kind == "g" else "star", 40)
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(gl)
	gl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.add_child(b)
	var nl = _label(String(item["name"]), 13, Color(1, 1, 1) if chosen else Color(0.7, 0.75, 0.9), 3)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.custom_minimum_size = Vector2(78, 0)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nl)
	return v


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
		"vault":
			return "Sprung über Wände, %.0f Felder, trifft alle darunter" % float(s["range"])
		"strike":
			return "Teleport hinter Gegner (durch Wände), %.0f Felder" % float(s["range"])
		"leap":
			return "Sprung über Wände, Landekreis Radius %.1f, %.0f Felder" % [float(s["radius"]), float(s["range"])]
		"tele":
			return "Teleport durch Wände, %.0f Felder" % float(s["range"])
		"nutstorm":
			return "Zielkreis Radius %.1f, %d Eicheln, Wurfweite %.0f" % [float(s["radius"]), int(s["n"]), float(s["range"])]
		"dam":
			return "Wallring um dich aus %d Holzwänden, %.0f s, heilt %.0f" % [int(s["n"]), float(s["life"]), float(s["heal"])]
		"dig":
			return "Tunnel %.1f s, durch Wände, unverwundbar, Treffer verlängern, erneut drücken = auftauchen" % float(s["dur"])
		"bomb":
			return "Zielkreis Radius %.1f, Wurfweite %.0f" % [float(s["radius"]), float(s["range"])]
		"pull":
			return "Sog-Zielkreis Radius %.1f, Wurfweite %.0f" % [float(s["radius"]), float(s["range"])]
		"shield":
			return "Kreis um dich, Radius %.1f, %.1f s, %d%% weniger Schaden" % [float(s["radius"]), float(s["dur"]), int(float(s["reduce"]) * 100.0)]
		"timebubble":
			return "Blase Radius %.1f, %.1f s, Wurfweite %.0f" % [float(s["radius"]), float(s["life"]), float(s["range"])]
		"portal":
			return "Zweites Portal bis %.0f Felder, %.0f s" % [float(s["range"]), float(s["life"])]
		"clone":
			return "Nachbild %.0f s, schießt mit"  % float(s["dur"])
		"stop":
			return "Kreis Radius %.1f, %.1f s Stillstand" % [float(s["radius"]), float(s["dur"])]
		"frostnova":
			return "Kreis Radius %.1f, %d Frost" % [float(s["radius"]), int(s["stacks"])]
		"burst":
			return "Kreis Radius %.1f, Schaden = eingesteckt (%.0f bis %.0f)" % [float(s["radius"]), float(s["min"]), float(s["cap"])]
		"bloodmoon":
			return "%.0f s Lebensraub %d%%" % [float(s["dur"]), int(float(s["leech"]) * 100.0)]
		"dice":
			return "Zufallswurf 1 bis 6, Funken/Salve/Jackpot machen Schaden"
		"thornaura":
			return "Kreis Radius %.1f um dich, %.1f s, Dornen verletzen und bremsen" % [float(s["radius"]), float(s["dur"])]
		"overcharge":
			return "%.0f s: Blitze springen über, +20%% Schaden" % float(s["dur"])
		"jetpack":
			return "%.1f s Flug über Wände, Schießen erlaubt" % float(s["dur"])
		"satshield":
			return "%d Satelliten, %.0f s, fangen je einen Treffer ab" % [int(s["sats"]), float(s["dur"])]
		"gravity":
			return "Kreis Radius %.1f, %.1f s Schwebe, danach %.0f Schaden" % [float(s["radius"]), float(s["dur"]), float(s["dmg"])]
		"burrow":
			return "%.1f s unter der Erde, Auftauch-Radius %.1f" % [float(s["dur"]), float(s["radius"])]
	return ""


func _stat(glyph: String, col: Color, ratio: float) -> StatBar:
	var s = StatBar.new(glyph, col)
	s.custom_minimum_size = Vector2(350, 30)
	s.ratio = ratio
	return s


func _glyph_row(kind: String, text: String, col: Color, size: int = 18) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Glyph.new(kind, size + 8))
	var l = _label(text, size, col, 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return h


func attack_kind(id: String) -> String:
	var d = Game.BRAWLERS[id]
	var out = ""
	var ak = String(d.get("atk", "proj"))
	if ak == "combo":
		out = "Dreierkombo: zwei schnelle Hiebe, der dritte ist breit und stößt zurück"
	elif bool(d.get("melee", false)):
		out = "Nahkampf-Hieb (trifft sofort, nicht durch Wände)"
	elif ak == "lob":
		var lb = d["lob"]
		match String(lb["kind"]):
			"trap":
				out = "Wirft Federfallen: bremsen Gegner stark"
			"shell":
				out = "Wirft Muscheln: halten Gegner fest"
			"charge":
				if float(lb["fuse"]) < 0.3:
					out = "Kanonenkugel: Flächenschaden beim Aufprall, fliegt über Wände"
				else:
					out = "Wirft Sprengladungen: zünden nach %.0f s, sprengen Kisten" % float(lb["fuse"])
			_:
				out = "Wurf auf einen Zielpunkt"
	elif ak == "boom":
		out = "Bumerang: fliegt hin und auf versetzter Bahn zurück"
	elif d.has("pull"):
		out = "Enterhaken: zieht Gegner %.1f Felder heran" % float(d["pull"])
	elif d.has("volley"):
		out = "Serie aus %d Pfeilen nacheinander" % int(d["volley"])
	elif int(d["count"]) > 1:
		out = "Fächer aus %d Schüssen (%d° Streuung)" % [int(d["count"]), int(d["spread"])]
	elif bool(d["pierce"]):
		out = "Durchschlagender Schuss"
	else:
		out = "Einzelschuss"
	var extra = []
	if d.has("charge"):
		extra.append("Aufladen: je länger gehalten, desto mehr Schaden")
	if d.has("bounce"):
		extra.append("Prallt an Wänden ab")
	if bool(d.get("trail_zone", false)):
		extra.append("Spur enttarnt Gegner")
	if String(d.get("ally_fx", "")) == "heal":
		extra.append("Heilt Verbündete im Flug")
	if String(d.get("ally_fx", "")) == "mark":
		extra.append("Stärkt Verbündete (+20% Schaden)")
	if d.has("ambush"):
		extra.append("+50% Schaden aus Tarnung oder Busch")
	if bool(d["pierce"]) and ak == "proj" and (int(d["count"]) > 1):
		extra.append("Durchschlägt Gegner")
	var fx = d.get("fx", {})
	if fx.has("far"):
		extra.append("Mehr Schaden auf Distanz" if float(fx["far"]) > 0.0 else "Mehr Schaden aus der Nähe")
	if fx.has("knock"):
		extra.append("Stößt Gegner zurück")
	if fx.has("slow"):
		extra.append("Verlangsamt Gegner")
	if fx.has("stun"):
		extra.append("Betäubt kurz")
	if fx.has("dot"):
		extra.append("Gift: Schaden über 3 s")
	if fx.has("mark"):
		extra.append("Markiert das Ziel (+25% Schaden)")
	if fx.has("reveal"):
		extra.append("Enttarnt das Ziel")
	if fx.has("chain"):
		extra.append("Springt auf den nächsten Gegner")
	if fx.has("zone"):
		extra.append("Hinterlässt Flammen am Boden")
	if fx.has("homing"):
		extra.append("Orbs suchen sich Ziele")
	if fx.has("split"):
		extra.append("Zerplatzt in 3 Splitter")
	if fx.has("siphon"):
		extra.append("Heilt den Verbündeten mit den wenigsten Leben")
	if fx.has("chill"):
		extra.append("Frost: beim 3. Treffer eingefroren")
	if fx.has("pullin"):
		extra.append("Zieht getroffene Gegner heran")
	if fx.has("stick"):
		extra.append("Bleibt am Gegner kleben, Explosion nach 1 s")
	if d.has("echo"):
		extra.append("Echo: Schuss kommt nach 0,8 s noch einmal")
	if d.has("gamble"):
		extra.append("Zufallsschaden 40% bis 200%")
	if d.has("leech"):
		extra.append("Heilt dich um %d%% des Schadens" % int(float(d["leech"]) * 100.0))
	if String(d.get("passive", "")) == "armor":
		extra.append("Panzer: jeder Treffer gibt bis zu -30% Schaden")
	if extra.size() > 0:
		out += "\n" + ", ".join(extra)
	return out


func _refresh_detail() -> void:
	_clear(detail)
	_clear(ident_box)
	var id = view_id
	var d = Game.BRAWLERS[id]
	var owned = Game.is_owned(id)
	var tk = Game.trio_of(id)
	var tr = Game.TRIOS.get(tk, {"name": "Eigene Brawler", "emblem": "star", "color": Color(0.4, 1.0, 0.9)})
	# Links: Name, Rolle, Seltenheit, Trio, Pokale, Beschreibung, Knöpfe
	var nl = _label(d["name"], 44, Color(1.0, 0.85, 0.2), 10)
	ident_box.add_child(nl)
	ident_box.add_child(_glyph_row(String(Game.ROLE_GLYPH[Game.role_of(id)]), Game.role_of(id), Color(1, 1, 1)))
	var rl = _label(String(d["rarity"]).to_upper(), 18, Game.rarity_color(id), 5)
	ident_box.add_child(rl)
	ident_box.add_child(_glyph_row(String(tr["emblem"]), "Trio: " + String(tr["name"]), tr["color"], 16))
	if owned:
		ident_box.add_child(_glyph_row("trophy", "%d Pokale | Meisterschaft %d" % [int(Game.trophies.get(id, 0)), int(Game.mastery.get(id, 0)) / 5], Color(1.0, 0.9, 0.5), 16))
	else:
		ident_box.add_child(_glyph_row("lock", _unlock_text(id), Color(1.0, 0.85, 0.5), 16))
	var desc = _label(d["desc"], 16, Color(0.92, 0.94, 1.0), 4)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(370, 0)
	ident_box.add_child(desc)
	var fill = Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ident_box.add_child(fill)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	ident_box.add_child(row)
	var ab = _action_button(id)
	ab.custom_minimum_size = Vector2(210, 60)
	row.add_child(ab)
	var tb = Style.button("Ausprob.", Color(0.2, 0.6, 0.85), 20, Vector2(110, 60))
	tb.pressed.connect(_on_train.bind(id))
	row.add_child(tb)
	var fav = Game.favorites.has(id)
	var fb = Style.button("★" if fav else "☆", Color(1.0, 0.72, 0.1) if fav else Color(0.3, 0.35, 0.75), 30, Vector2(60, 60))
	fb.pressed.connect(_toggle_fav.bind(id))
	row.add_child(fb)
	var skb = Style.button("Skins", Color(0.7, 0.35, 0.95), 22, Vector2(390, 44))
	skb.pressed.connect(_open_skins.bind(id))
	ident_box.add_child(skb)
	# Rechts oben: Gadgets und Starpowers als Symbole zum Auswählen
	var gl = Game.gadgets_of(id)
	var sl = Game.stars_of(id)
	if gl.size() > 0:
		var ic = HBoxContainer.new()
		ic.add_theme_constant_override("separation", 10)
		for gi in gl.size():
			ic.add_child(_loadout_icon(id, "g", gi, gl[gi]))
		for si in sl.size():
			ic.add_child(_loadout_icon(id, "s", si, sl[si]))
		detail.add_child(ic)
		var gd = gl[Game.sel_g(id)]
		var gtx = _label("Gadget: %s\n%s (unbegrenzt, Abklingzeit %d s)" % [String(gd["name"]), String(gd["desc"]), int(Game.GAD_COOLDOWN)], 14, Color(0.8, 1.0, 0.85), 4)
		gtx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gtx.custom_minimum_size = Vector2(350, 0)
		detail.add_child(gtx)
		var sd2 = sl[Game.sel_s(id)]
		var stx = _label("Starpower: %s\n%s" % [String(sd2["name"]), String(sd2["desc"])], 14, Color(1.0, 0.92, 0.7), 4)
		stx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stx.custom_minimum_size = Vector2(350, 0)
		detail.add_child(stx)
	# Werte-Karte
	var dps = float(d["damage"]) * float(d["count"]) / maxf(0.5, float(d["reload"]))
	detail.add_child(_label("WERTE", 22, Color(1.0, 0.85, 0.2), 6))
	detail.add_child(_stat("heart", Color(0.4, 0.9, 0.4), float(d["hp"]) / 6500.0))
	detail.add_child(_stat("dmg", Color(1.0, 0.45, 0.35), dps / 1400.0))
	detail.add_child(_stat("speed", Color(0.4, 0.85, 1.0), float(d["speed"]) / 6.2))
	detail.add_child(_stat("target", Color(1.0, 0.8, 0.25), float(d["range"]) / 16.0))
	detail.add_child(_glyph_row("dmg", "Angriff", Color(1.0, 0.85, 0.2), 20))
	var info = "%s\nReichweite %s, Schaden %d" % [attack_kind(id), Game.range_text(id), int(d["damage"])]
	var il = _label(info, 15, Color(0.85, 0.9, 1.0), 4)
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	il.custom_minimum_size = Vector2(350, 0)
	detail.add_child(il)
	detail.add_child(_glyph_row("bolt", "Super: " + String(d["sup"]["name"]), Color(1.0, 0.85, 0.2), 20))
	var sd = _label(String(d["sup"]["desc"]) + "\n" + _super_info(id), 15, Color(0.9, 0.92, 1.0), 4)
	sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sd.custom_minimum_size = Vector2(350, 0)
	detail.add_child(sd)


func _cycle_loadout(id: String, kind: String) -> void:
	Sfx.play("click")
	Game.cycle_loadout(id, kind)
	_refresh_detail()


func _on_train(id: String) -> void:
	Sfx.play("click")
	train_pressed.emit(id)


func _unlock_text(id: String) -> String:
	var d = Game.BRAWLERS[id]
	return "Gesperrt: Level %d und %d Münzen im Shop-/Brawler-Menü (Level %d, %d Münzen vorhanden)" % [int(d["min_level"]), int(d["cost"]), Game.level, Game.coins]


func _toggle_fav(id: String) -> void:
	Sfx.play("click")
	Game.toggle_fav(id)
	_refresh_grid()
	_refresh_detail()


func _action_button(id: String) -> Button:
	var sz = Vector2(196, 56)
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
		"profile":
			prof_box = box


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


func _event_card() -> PanelContainer:
	var e = Game.event
	var p = _panel(Color(0.55, 0.3, 0.12), 18)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var v = _vbox(4)
	v.custom_minimum_size = Vector2(480, 0)
	h.add_child(v)
	var mname = String(Game.MODES[str(e["mode"])]["name"])
	v.add_child(_label("WOCHEN-EVENT: %d Matches in %s" % [int(e["goal"]), mname], 20, Color.WHITE, 5))
	var pb = Style.pbar(Color(1.0, 0.75, 0.2), 14)
	pb.value = float(e["prog"]) / float(e["goal"])
	v.add_child(pb)
	var rew = "Legendär: %s" % String(e["name"]) if str(e["bid"]) != "" else "300 Münzen"
	v.add_child(_label("%d / %d   |   %s, +100 XP" % [mini(int(e["prog"]), int(e["goal"])), int(e["goal"]), rew], 16, Color(1.0, 0.9, 0.5), 4))
	if bool(e["claimed"]):
		h.add_child(_disabled_btn("Erledigt", 22, Vector2(170, 48)))
	elif Game.event_done():
		h.add_child(_btn("Abholen", Color(0.2, 0.75, 0.3), 22, Vector2(170, 48), _claim_event))
	else:
		h.add_child(_disabled_btn("Läuft", 22, Vector2(170, 48)))
	return p


func _claim_event() -> void:
	if Game.claim_event():
		Sfx.play("win")
		_toast("Event-Belohnung erhalten")
		_refresh_all()


func _refresh_quests() -> void:
	Game._refresh_event()
	_clear(quest_box)
	var hb = HBoxContainer.new()
	quest_box.add_child(hb)
	hb.add_child(_label("TAGES-QUESTS", 40, Color(1.0, 0.85, 0.2), 10))
	var hb2 = HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 20)
	quest_box.add_child(hb2)
	var qv = _vbox(8)
	qv.custom_minimum_size = Vector2(740, 0)
	var qsc = ScrollContainer.new()
	qsc.custom_minimum_size = Vector2(780, 405)
	qsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	qsc.add_child(qv)
	hb2.add_child(qsc)
	if not Game.event.is_empty():
		qv.add_child(_event_card())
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
	v.add_child(_label(q["text"], 21, Color.WHITE, 5))
	var pb = Style.pbar(Color(0.45, 0.95, 0.5), 14)
	pb.value = float(q["prog"]) / float(q["goal"])
	v.add_child(pb)
	var rew = "+%d Münzen, +%d XP" % [int(q["coins"]), int(q["xp"])]
	if q.has("skin"):
		rew = "Skin: %s (Episch), +%d XP" % [String(q.get("skin_name", "Skin")), int(q["xp"])]
	v.add_child(_label("%d / %d   |   %s" % [int(q["prog"]), int(q["goal"]), rew], 16, Color(1.0, 0.9, 0.5), 4))
	if bool(q["claimed"]):
		h.add_child(_disabled_btn("Erledigt", 22, Vector2(170, 48)))
	elif Game.quest_done(q):
		h.add_child(_btn("Abholen", Color(0.2, 0.75, 0.3), 22, Vector2(170, 48), _claim_quest.bind(i)))
	else:
		h.add_child(_disabled_btn("Läuft", 22, Vector2(170, 48)))
	return p


func _claim_quest(i: int) -> void:
	var lv = Game.level
	var q = Game.quests[i]
	var c = int(q["coins"])
	var x = int(q["xp"])
	if Game.claim_quest(i):
		Sfx.play("win")
		var txt = "+%d Münzen, +%d XP" % [c, x]
		if q.has("skin"):
			txt = "Skin freigeschaltet: %s" % String(q.get("skin_name", ""))
		if Game.level > lv:
			txt += "  -  LEVEL %d!" % Game.level
		_toast(txt)
		_refresh_all()


func _refresh_collection() -> void:
	_clear(coll_box)
	var hb = HBoxContainer.new()
	coll_box.add_child(hb)
	hb.add_child(_label("TRIOS", 40, Color(1.0, 0.85, 0.2), 10))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(Glyph.new("trophy", 40))
	hb.add_child(_label(" %d Pokale gesamt" % Game.total_trophies(), 30, Color(1.0, 0.9, 0.5), 8))
	var sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coll_box.add_child(sc)
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	sc.add_child(g)
	for tk in Game.TRIOS:
		g.add_child(_trio_panel(tk))


func _trio_panel(tk: String) -> PanelContainer:
	var tr = Game.TRIOS[tk]
	var col: Color = tr["color"]
	var p = _panel(col.darkened(0.62), 18)
	var v = _vbox(4)
	p.add_child(v)
	var have = 0
	for id in tr["members"]:
		if Game.is_owned(id):
			have += 1
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	h.add_child(Glyph.new(String(tr["emblem"]), 44))
	h.add_child(_label(String(tr["name"]), 30, col.lightened(0.35), 8))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	h.add_child(_label("%d/3 freigeschaltet" % have, 18, Color(0.9, 0.95, 1.0), 4))
	var st = _label(String(tr["story"]), 15, Color(0.9, 0.92, 1.0), 4)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.custom_minimum_size = Vector2(560, 0)
	v.add_child(st)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for id in tr["members"]:
		var cv = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 0)
		row.add_child(cv)
		var b = _card(id, Vector2(170, 104), false, false)
		b.pressed.connect(_open_from_collection.bind(id))
		cv.add_child(b)
		cv.add_child(_glyph_row(String(Game.ROLE_GLYPH[Game.role_of(id)]), Game.role_of(id), Color(0.9, 0.95, 1.0), 13))
	return p


func _refresh_profile() -> void:
	_clear(prof_box)
	var hb = HBoxContainer.new()
	prof_box.add_child(hb)
	hb.add_child(_label("PROFIL", 40, Color(1.0, 0.85, 0.2), 10))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_label("Level %d" % Game.level, 30, Color(0.9, 0.95, 1.0), 8))
	var st = Game.stats
	var wr = 0
	if int(st["matches"]) > 0:
		wr = int(round(100.0 * float(st["wins"]) / float(st["matches"])))
	var g = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	prof_box.add_child(g)
	var cells = [["trophy", "Pokale gesamt", str(Game.total_trophies())], ["star", "Matches", str(st["matches"])], ["star", "Siege (%d%%)" % wr, str(st["wins"])],
		["skull", "Besiegte Gegner", str(st["kills"])], ["dmg", "Schaden", str(st["damage"])], ["cube", "Gesammelt", str(st["collected"])]]
	for c in cells:
		g.add_child(_glyph_row(String(c[0]), "%s: %s" % [c[1], c[2]], Color(0.92, 0.95, 1.0), 22))
	var owned_n = 0
	for id in Game.order:
		if Game.is_owned(id):
			owned_n += 1
	prof_box.add_child(_label("Brawler freigeschaltet: %d / %d" % [owned_n, Game.order.size()], 22, Color(1.0, 0.9, 0.5), 6))
	prof_box.add_child(_label("Meisterschaft (je 5 Matches eine Stufe) und Pokale pro Brawler", 20, Color(1.0, 0.85, 0.2), 6))
	var ids = Game.order.duplicate()
	ids.sort_custom(func(a, b): return int(Game.trophies.get(a, 0)) + int(Game.mastery.get(a, 0)) > int(Game.trophies.get(b, 0)) + int(Game.mastery.get(b, 0)))
	var tg = GridContainer.new()
	tg.columns = 3
	tg.add_theme_constant_override("h_separation", 24)
	tg.add_theme_constant_override("v_separation", 2)
	prof_box.add_child(tg)
	for id in ids.slice(0, 9):
		if not Game.is_owned(id):
			continue
		tg.add_child(_label("%s: %d Pokale, Meisterschaft %d" % [Game.BRAWLERS[id]["name"], int(Game.trophies.get(id, 0)), int(Game.mastery.get(id, 0)) / 5], 18, Color(0.88, 0.92, 1.0), 4))
	prof_box.add_child(_label("Version: %s, Build %s" % [Version.STAGE, Version.BUILD], 16, Color(0.7, 0.75, 0.95), 4))


func _open_from_collection(id: String) -> void:
	view_id = id
	_goto("brawler", true)
	_set_br_view("detail")
	_refresh_detail()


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
	back_btn.visible = name != "play"
	if mode_sel != null:
		mode_sel.visible = false
	if animate:
		nw.modulate.a = 0.0
		var tw = create_tween()
		tw.tween_property(nw, "modulate:a", 1.0, 0.18)
	if cam_node != null:
		cam_node.v_offset = 0.5 if (name == "brawler" or name == "creator") else 0.0
	var show3d = (name == "play" or name == "brawler" or name == "creator")
	world_root.visible = show3d
	if name == "brawler":
		_set_br_view("grid")
		_show_model(view_id)
		if model != null and (sel_tween == null or not sel_tween.is_running()):
			model.scale = Vector3.ONE * _model_scale()
	elif name == "creator":
		_cr_preview()
	elif name == "play":
		view_id = Game.selected
		_show_model(Game.selected)
		if model != null and (sel_tween == null or not sel_tween.is_running()):
			model.scale = Vector3.ONE * _model_scale()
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
		"profile":
			_refresh_profile()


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
		if page == "brawler" or page == "creator":
			if not dragging and demo.is_empty():
				spin += delta * 0.5
			pivot.rotation.y = spin
			_demo_step(delta)
		else:
			pivot.rotation.y = sin(t * 0.9) * 0.45 + 0.15
			if not demo.is_empty():
				_demo_clear()
	for d in decor:
		var n = d["n"]
		n.rotation.y += delta * d["sp"]
		n.rotation.x += delta * d["sp"] * 0.6
		n.position.y = d["y"] + sin(t * 1.2 + d["ph"]) * 0.25


# Modell auf der Detailseite per Ziehen drehen (Mitte des Bildschirms)
func _input(event) -> void:
	if page != "brawler" and page != "creator":
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		var pos = event.position
		if event.pressed:
			dragging = pos.x > (600.0 if page == "creator" else 520.0) and pos.x < 880.0 and pos.y > 260.0 and pos.y < 600.0
		else:
			dragging = false
	elif (event is InputEventScreenDrag or (event is InputEventMouseMotion and dragging)) and dragging:
		spin += event.relative.x * 0.012


# ---------------- Creator ----------------

func _build_creator(pg) -> void:
	var cp = CreatorPage.new()
	pg.add_child(cp)
	cp.preview_changed.connect(_cr_preview)
	cp.rotate_preview.connect(func(a): spin += a)
	cp.demo_requested.connect(_cr_demo)
	cp.saved.connect(_on_cr_saved)
	cp.deleted.connect(_on_cr_deleted)
	cp.train_requested.connect(_on_train)
	cp.message.connect(_toast)


func _cr_preview() -> void:
	_demo_clear()
	if Creator.draft.is_empty():
		Creator.draft = Creator.default_draft()
	var e = Creator.build_entry(Creator.draft, "c_draft")
	Game.BRAWLERS["c_draft"] = e
	if sel_tween != null:
		sel_tween.kill()
	if model != null:
		model.queue_free()
	model = BrawlerModel.new()
	model.set_meta("id", "c_draft")
	pivot.add_child(model)
	model.build("c_draft")
	model.rotation.y = PI
	model.scale = Vector3.ONE * _model_scale()
	podium_top.material_override.set_shader_parameter("albedo", e["accent"])
	_tint_world("c_draft")


# ---- Vorschau von Angriff und Super im Creator (schematisch, nur Optik) ----

const DEMO_K = 0.3

func _demo_clear() -> void:
	if demo_root != null:
		demo_root.queue_free()
	demo_root = null
	demo = {}


func _demo_shot(e: Dictionary, shape: String, col: Color, psz: float, ang: float, delay: float, spd: float, dist: float) -> void:
	var pr = Projectile.new()
	pr.shape = shape
	pr.col = col
	pr.psize = psz
	var holder = Node3D.new()
	demo_root.add_child(holder)
	pr._build_shape(holder)
	pr.free()
	holder.scale = Vector3.ONE * 0.6
	holder.visible = false
	demo["items"].append({"n": holder, "kind": "shot", "d": Vector3(1, 0, 0).rotated(Vector3.UP, ang), "delay": delay, "spd": spd, "dist": dist})


func _demo_ring(col: Color, radius: float, delay: float, dur: float) -> void:
	var r = Style.cylinder(1.0, 1.0, 0.04, col, 0.0)
	r.material_override.set_shader_parameter("flash", 0.6)
	r.position = Vector3(0, -0.8, 0)
	r.visible = false
	demo_root.add_child(r)
	demo["items"].append({"n": r, "kind": "ring", "delay": delay, "r": radius, "dur": dur})


func _cr_demo(kind: String) -> void:
	if Creator.draft.is_empty() or pivot == null:
		return
	var e = Creator.build_entry(Creator.draft, "c_draft")
	_demo_clear()
	demo_root = Node3D.new()
	demo_root.position = pivot.position + Vector3(0, 0.85, 0)
	world_root.add_child(demo_root)
	demo = {"t": 0.0, "items": [], "end": 2.0}
	spin = PI * 0.5
	var pcol: Color = e["proj_color"]
	if kind == "atk":
		var cnt = int(e["count"])
		var vol = int(e.get("volley", 1))
		var step = 0.0
		if cnt > 1:
			step = deg_to_rad(float(e["spread"])) / float(cnt - 1)
		var dist = clampf(float(e["range"]) * DEMO_K, 1.2, 4.0)
		var spd = float(e["pspeed"]) * 0.18
		for rd in 2:
			for v in vol:
				for k in cnt:
					var ang = (float(k) - float(cnt - 1) * 0.5) * step
					_demo_shot(e, String(e["shape"]), pcol, float(e["psize"]), ang, float(rd) * 1.2 + float(v) * 0.15, spd, dist)
		demo["end"] = 3.2
		_toast("Angriff: %d Geschoss%s" % [cnt * vol, "" if cnt * vol == 1 else "e"])
	else:
		var s: Dictionary = e["sup"]
		var t = String(s.get("type", ""))
		var accent: Color = e["accent"]
		if ["beam", "line", "cone", "salvo", "strike", "ram", "burst", "split", "dice", "leap", "jet", "vault"].has(t):
			var n = 7 if t in ["cone", "salvo", "burst", "split"] else 3
			var fan = 0.7 if n == 7 else (0.15 if t != "beam" else 0.0)
			for k in n:
				var ang2 = 0.0 if n == 1 else (float(k) - float(n - 1) * 0.5) * (fan / float(maxi(n - 1, 1)) * 2.0)
				_demo_shot(e, String(s.get("shape", e["shape"])), pcol if t != "beam" else accent, maxf(0.3, float(s.get("psize", 0.5))), ang2, 0.0, 6.0, 3.6)
		else:
			var heal_like = ["heal", "linkally", "pad", "shield", "satshield", "cover", "parry", "dam", "watch"].has(t)
			var rc = Color(0.5, 1.0, 0.6) if heal_like else accent
			var rr = clampf(float(s.get("radius", 4.0)) * DEMO_K, 1.0, 2.6)
			for k in 3:
				_demo_ring(rc, rr, float(k) * 0.35, 0.9)
		demo["end"] = 2.6
		_toast("Super: %s" % String(s.get("name", "")))


func _demo_step(delta: float) -> void:
	if demo.is_empty() or demo_root == null:
		return
	demo["t"] += delta
	var t = float(demo["t"])
	for it in demo["items"]:
		var n = it["n"]
		if not is_instance_valid(n):
			continue
		var lt = t - float(it["delay"])
		if lt < 0.0:
			continue
		if String(it["kind"]) == "shot":
			var d = lt * float(it["spd"])
			n.visible = d < float(it["dist"])
			n.position = Vector3(0.5, 0, 0) + Vector3(it["d"]) * d
		else:
			var f = clampf(lt / float(it["dur"]), 0.0, 1.0)
			n.visible = f < 1.0
			var rad = maxf(0.05, float(it["r"]) * f)
			n.scale = Vector3(rad, 1.0, rad)
	if t > float(demo["end"]):
		_demo_clear()


func _on_cr_saved(id: String) -> void:
	if portrait_vps.has(id):
		_refresh_portrait(id)
	else:
		_make_portrait(id)


func _on_cr_deleted(id: String) -> void:
	if portrait_vps.has(id):
		portrait_vps[id].queue_free()
		portrait_vps.erase(id)
		portraits.erase(id)
	if view_id == id:
		view_id = Game.selected
	_refresh_all()


# ---------------- Skins ----------------

func _open_skins(id: String) -> void:
	Sfx.play("click")
	skin_preview_id = id
	skin_preview = {}
	_fill_skins(id)
	skin_panel.visible = true


func _close_skins() -> void:
	Sfx.play("click")
	skin_panel.visible = false
	skin_preview = {}
	skin_preview_id = ""
	_reload_model()


func _reload_model() -> void:
	if model != null:
		model.set_meta("id", "")
	_show_model(view_id)
	if model != null:
		model.scale = Vector3.ONE * _model_scale()


func _fill_skins(id: String) -> void:
	_clear(skin_panel)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.18)
	skin_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p = _panel(Color(0.1, 0.09, 0.35, 0.97), 24)
	skin_panel.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	p.custom_minimum_size = Vector2(500, 0)
	p.position = Vector2(24, 118)
	var v = _vbox(8)
	p.add_child(v)
	var hb = HBoxContainer.new()
	v.add_child(hb)
	hb.add_child(_label("Skins: " + String(Game.BRAWLERS[id]["name"]), 28, Color(1.0, 0.85, 0.2), 8))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_label("%d Münzen" % Game.coins, 20, Color(1.0, 0.9, 0.5), 5))
	var cb = Style.button("X", Color(0.85, 0.3, 0.35), 20, Vector2(44, 40))
	cb.pressed.connect(_close_skins)
	hb.add_child(cb)
	var tl = _label("Skins ändern nur das Aussehen, nie Werte oder Sichtbarkeit.", 13, Color(0.85, 0.9, 1.0), 3)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size = Vector2(460, 0)
	v.add_child(tl)
	var equipped = String(Game.skin_for(id)["id"])
	for sk in Skins.list(id):
		var sid = String(sk["id"])
		var owned = Game.skin_owned(id, sid)
		var r = _panel(Color(0.18, 0.16, 0.5, 0.95), 14)
		v.add_child(r)
		var rh = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		r.add_child(rh)
		var info = _vbox(0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(info)
		info.add_child(_label(String(sk["name"]) + "  -  " + String(sk["rarity"]), 17, Skins.rarity_color(String(sk["rarity"])), 5))
		var st = ""
		if sid == equipped:
			st = "Ausgerüstet"
		elif owned:
			st = "Freigeschaltet"
		else:
			st = "Gesperrt: " + String(sk["path"])
			var why = Game.skin_block_reason(id, sid)
			if why != "":
				st += " (" + why + ")"
		var sl = _label(st, 14, Color(0.8, 0.95, 0.8) if owned else Color(1.0, 0.85, 0.55), 3)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size = Vector2(240, 0)
		info.add_child(sl)
		var pb = Style.button("Ansehen", Color(0.3, 0.5, 0.95), 16, Vector2(88, 44))
		pb.pressed.connect(_preview_skin.bind(id, sid))
		rh.add_child(pb)
		if owned:
			var eb = Style.button("✓" if sid == equipped else "Wählen", Color(0.2, 0.7, 0.3), 16, Vector2(88, 44))
			eb.disabled = sid == equipped
			eb.pressed.connect(_equip_skin.bind(id, sid))
			rh.add_child(eb)
		else:
			var ub = Style.button("Kaufen", Color(1.0, 0.65, 0.1), 16, Vector2(88, 44))
			ub.disabled = Game.skin_block_reason(id, sid) != ""
			ub.pressed.connect(_unlock_skin.bind(id, sid))
			rh.add_child(ub)


func _preview_skin(id: String, sid: String) -> void:
	Sfx.play("click")
	skin_preview_id = id
	skin_preview = Skins.get_skin(id, sid)
	_reload_model()


func _equip_skin(id: String, sid: String) -> void:
	if Game.equip_skin(id, sid):
		Sfx.play("click")
		skin_preview = {}
		_refresh_portrait(id)
		_reload_model()
		_fill_skins(id)
		_refresh_grid()
		_toast("Skin ausgerüstet")


func _unlock_skin(id: String, sid: String) -> void:
	if Game.unlock_skin(id, sid):
		Sfx.play("coin")
		_toast("Skin freigeschaltet!")
		_refresh_all()
		_fill_skins(id)


func _refresh_portrait(id: String) -> void:
	if not portrait_vps.has(id):
		return
	var sv = portrait_vps[id]
	for c in sv.get_children():
		if c is BrawlerModel:
			c.queue_free()
	var m = BrawlerModel.new()
	sv.add_child(m)
	m.build(id)
	m.set_skin(Game.skin_for(id))
	m.rotation.y = PI - 0.3
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
