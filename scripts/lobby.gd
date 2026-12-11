class_name Lobby
extends Node
# Hauptmenue: 3D-Buehne mit drehbarer Figur, Brawler-Auswahl, Werte, Einstellungen

signal play_pressed

var world_root = null
var pivot = null
var model = null
var podium_top = null
var decor = []
var t = 0.0
var cards = {}
var stat_hp = null
var stat_dmg = null
var stat_spd = null
var stat_rng = null
var name_label = null
var role_label = null
var super_label = null
var super_desc = null
var trophy_label = null
var settings_panel = null
var settings_btns = {}
var sel_tween = null
var play_btn = null


func _ready() -> void:
	_build_3d()
	_build_ui()
	_select(Game.selected, false)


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


func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = MarginContainer.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 22)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	root.add_child(vb)

	# Kopfzeile
	var top = HBoxContainer.new()
	vb.add_child(top)
	var chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Style.panel(Color(0.12, 0.1, 0.4), 18))
	top.add_child(chip)
	var chip_h = HBoxContainer.new()
	chip_h.add_theme_constant_override("separation", 10)
	chip.add_child(chip_h)
	chip_h.add_child(Glyph.new("trophy", 40))
	trophy_label = Style.label(str(Game.total_trophies()), 36, Color(1.0, 0.85, 0.2))
	chip_h.add_child(trophy_label)
	var title = Style.label("TURBO ARENA", 58, Color(1.0, 0.85, 0.2), 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.rotation = -0.03
	top.add_child(title)
	var gear = Style.button("  Einstellungen", Color(0.3, 0.35, 0.75), 24, Vector2(230, 64))
	gear.pressed.connect(_toggle_settings)
	top.add_child(gear)

	# Mitte
	var mid = HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mid)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(250, 0)
	mid.add_child(left)
	for id in Game.order:
		var d = Game.BRAWLERS[id]
		var b = Style.button("%s\n%d Pokale" % [d["name"], int(Game.trophies.get(id, 0))], Color(0.25, 0.32, 0.8), 24, Vector2(250, 84))
		b.pressed.connect(_select.bind(id, true))
		left.add_child(b)
		cards[id] = b
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(spacer)
	var right = PanelContainer.new()
	right.add_theme_stylebox_override("panel", Style.panel(Color(0.12, 0.1, 0.4, 0.92)))
	mid.add_child(right)
	var rv = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rv.custom_minimum_size = Vector2(350, 0)
	right.add_child(rv)
	name_label = Style.label("", 44, Color(1.0, 0.85, 0.2), 10)
	rv.add_child(name_label)
	role_label = Style.label("", 22, Color(0.75, 0.85, 1.0), 6)
	rv.add_child(role_label)
	stat_hp = StatBar.new("heart", Color(0.4, 0.9, 0.4))
	rv.add_child(stat_hp)
	stat_dmg = StatBar.new("dmg", Color(1.0, 0.45, 0.35))
	rv.add_child(stat_dmg)
	stat_spd = StatBar.new("speed", Color(0.4, 0.85, 1.0))
	rv.add_child(stat_spd)
	stat_rng = StatBar.new("target", Color(1.0, 0.8, 0.25))
	rv.add_child(stat_rng)
	var sep = Control.new()
	sep.custom_minimum_size = Vector2(0, 6)
	rv.add_child(sep)
	super_label = Style.label("", 26, Color(1.0, 0.85, 0.2), 8)
	rv.add_child(super_label)
	super_desc = Style.label("", 20, Color(0.9, 0.92, 1.0), 5)
	super_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	super_desc.custom_minimum_size = Vector2(340, 70)
	rv.add_child(super_desc)

	# Unten
	var bottom = CenterContainer.new()
	vb.add_child(bottom)
	play_btn = Style.button("SPIELEN", Color(1.0, 0.72, 0.1), 50, Vector2(400, 104))
	play_btn.pressed.connect(_on_play)
	bottom.add_child(play_btn)
	var pulse = create_tween().set_loops()
	play_btn.pivot_offset = Vector2(200, 52)
	pulse.tween_property(play_btn, "scale", Vector2(1.05, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play_btn, "scale", Vector2(1.0, 1.0), 0.7).set_trans(Tween.TRANS_SINE)

	_build_settings(layer)


func _build_settings(layer) -> void:
	settings_panel = ColorRect.new()
	settings_panel.color = Color(0, 0, 0, 0.65)
	settings_panel.visible = false
	layer.add_child(settings_panel)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c = CenterContainer.new()
	settings_panel.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Style.panel(Color(0.14, 0.12, 0.45)))
	c.add_child(pc)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	var h = Style.label("EINSTELLUNGEN", 40, Color(1.0, 0.85, 0.2), 10)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	for key in ["sound_on", "music_on", "auto_aim", "low_quality"]:
		var b = Style.button("", Color(0.3, 0.35, 0.75), 28, Vector2(420, 66))
		b.pressed.connect(_toggle_setting.bind(key))
		v.add_child(b)
		settings_btns[key] = b
	var close = Style.button("Schließen", Color(0.2, 0.7, 0.3), 30, Vector2(420, 70))
	close.pressed.connect(_toggle_settings)
	v.add_child(close)
	_refresh_settings()


func _setting_text(key: String) -> String:
	var on = bool(Game.get(key))
	match key:
		"sound_on":
			return "Soundeffekte: " + ("AN" if on else "AUS")
		"music_on":
			return "Musik: " + ("AN" if on else "AUS")
		"auto_aim":
			return "Auto-Zielen beim Tippen: " + ("AN" if on else "AUS")
		"low_quality":
			return "Grafik: " + ("NIEDRIG" if on else "HOCH")
	return key


func _refresh_settings() -> void:
	for key in settings_btns:
		settings_btns[key].text = _setting_text(key)


func _toggle_setting(key: String) -> void:
	Game.set(key, not bool(Game.get(key)))
	Game.save_data()
	if key == "music_on":
		if Game.music_on:
			Sfx.start_music(-10.0)
		else:
			Sfx.stop_music()
	_refresh_settings()
	Sfx.play("click")


func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	Sfx.play("click")


func _on_play() -> void:
	Sfx.play("click")
	play_pressed.emit()


func _select(id: String, snd: bool = true) -> void:
	Game.selected = id
	Game.save_data()
	if snd:
		Sfx.play("click")
	var d = Game.BRAWLERS[id]
	if sel_tween != null:
		sel_tween.kill()
	if model != null:
		model.queue_free()
	model = BrawlerModel.new()
	pivot.add_child(model)
	model.build(id)
	model.rotation.y = PI
	model.scale = Vector3(0.2, 0.2, 0.2)
	sel_tween = create_tween()
	sel_tween.tween_property(model, "scale", Vector3(1.25, 1.25, 1.25), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	podium_top.material_override.set_shader_parameter("albedo", d["accent"])
	name_label.text = d["name"]
	role_label.text = d["role"]
	stat_hp.ratio = float(d["hp"]) / 6000.0
	var dps = float(d["damage"]) * float(d["count"]) / maxf(0.5, float(d["reload"]))
	stat_dmg.ratio = dps / 1700.0
	stat_spd.ratio = float(d["speed"]) / 6.2
	stat_rng.ratio = float(d["range"]) / 16.0
	super_label.text = "Super: " + String(d["super_name"])
	super_desc.text = d["super_desc"]
	for cid in cards:
		var b = cards[cid]
		var col = Color(1.0, 0.72, 0.1) if cid == id else Color(0.25, 0.32, 0.8)
		Style.style_button(b, col)
		b.text = "%s\n%d Pokale" % [Game.BRAWLERS[cid]["name"], int(Game.trophies.get(cid, 0))]
	trophy_label.text = str(Game.total_trophies())


func _process(delta: float) -> void:
	t += delta
	if pivot != null:
		pivot.rotation.y = sin(t * 0.9) * 0.45 + 0.15
	for d in decor:
		var n = d["n"]
		n.rotation.y += delta * d["sp"]
		n.rotation.x += delta * d["sp"] * 0.6
		n.position.y = d["y"] + sin(t * 1.2 + d["ph"]) * 0.25
