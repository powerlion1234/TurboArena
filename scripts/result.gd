class_name ResultScreen
extends Node
# Ergebnis-Bildschirm nach dem Match: Platz, Pokale, Konfetti bei Sieg

signal continue_pressed

var res = {}
var rep = {}
var place = 1
var kills = 0
var delta_t = 0
var total = 0
var brawler_id = "bolt"
var model = null
var win = false
var t = 0.0


func _ready() -> void:
	place = int(res.get("place", 6))
	kills = int(res.get("kills", 0))
	delta_t = int(rep.get("delta", 0))
	total = int(rep.get("total", 0))
	brawler_id = str(res.get("brawler", "bolt"))
	win = bool(res.get("won", false))
	_build_3d()
	_build_ui()
	if win:
		Sfx.play("win")


func _build_3d() -> void:
	var root = Node3D.new()
	add_child(root)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.15, 0.55) if win else Color(0.1, 0.12, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 1.0)
	env.ambient_light_energy = 0.8
	var we = WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	root.add_child(sun)
	var cam = Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(-1.6, 2.4, 8.4)
	cam.rotation_degrees = Vector3(-8, 0, 0)
	root.add_child(cam)
	cam.make_current()
	var pod = Style.cylinder(1.7, 1.7, 0.3, Game.BRAWLERS[brawler_id]["accent"], 0.03)
	pod.position = Vector3(-3.2, 0.15, 0)
	root.add_child(pod)
	model = BrawlerModel.new()
	model.position = Vector3(-3.2, 0.3, 0)
	root.add_child(model)
	model.build(brawler_id)
	model.scale = Vector3(1.4, 1.4, 1.4)
	model.rotation.y = PI - 0.35
	model.speed_factor = 0.0
	model.win_pose = win
	model.sad_pose = not win and not bool(res.get("draw", false))


func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var root = MarginContainer.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 40)
	root.add_theme_constant_override("margin_right", 60)
	root.add_theme_constant_override("margin_top", 40)
	root.add_theme_constant_override("margin_bottom", 40)
	var hb = HBoxContainer.new()
	root.add_child(hb)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(spacer)
	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	hb.add_child(vb)

	var team_mode = int(Game.MODES.get(String(res.get("mode", "solo")), {}).get("teams", 6)) == 2
	var head = "SIEG!" if win else "Platz %d" % place
	if bool(res.get("draw", false)):
		head = "Unentschieden"
	elif team_mode and not win:
		head = "Niederlage"
	var hcol = Color(1.0, 0.85, 0.2) if win else Color(0.85, 0.9, 1.0)
	var title = Style.label(head, 110, hcol, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub = String(Game.MODES[String(res.get("mode", "solo"))]["name"]) + " - " + String(Game.DIFFS[String(res.get("difficulty", "normal"))]["name"])
	if bool(rep.get("left", false)):
		sub = "Match verlassen"
	elif not win and not team_mode:
		sub = _sub_text()
	var sl = Style.label(sub, 30, Color(0.85, 0.9, 1.0), 8)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sl)

	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.panel(Color(0.12, 0.1, 0.4, 0.95)))
	vb.add_child(card)
	var cv = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	cv.add_child(row)
	row.add_child(Glyph.new("trophy", 56))
	var dcol = Color(0.45, 1.0, 0.5) if delta_t >= 0 else Color(1.0, 0.45, 0.45)
	var dtxt = ("+%d" % delta_t) if delta_t >= 0 else str(delta_t)
	row.add_child(Style.label(dtxt, 60, dcol, 12))
	var tl = Style.label("Gesamt: %d Pokale" % total, 26, Color(1.0, 0.85, 0.2), 8)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(tl)
	var kl = Style.label("Besiegte Gegner: %d" % kills, 26, Color(1, 1, 1), 8)
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(kl)

	var st = Style.label("Schaden %d  |  Eingesteckt %d  |  Supers %d" % [int(rep.get("damage", res.get("damage", 0))), int(res.get("taken", 0)), int(res.get("supers", 0))], 20, Color(0.85, 0.9, 1.0), 5)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(st)
	var xl = Style.label("+%d XP   +%d Münzen" % [int(rep.get("xp", 0)), int(rep.get("coins", 0))], 26, Color(0.6, 0.9, 1.0), 8)
	xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(xl)
	var xb = Style.pbar(Color(0.4, 0.85, 1.0), 18)
	xb.value = float(Game.xp) / float(Game.xp_need())
	cv.add_child(xb)
	if int(rep.get("level_after", 1)) > int(rep.get("level_before", 1)):
		var ll = Style.label("LEVEL %d erreicht!" % int(rep["level_after"]), 30, Color(1.0, 0.85, 0.2), 8)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(ll)
	for q in rep.get("quests", []):
		var ql = Style.label("%s: %d/%d%s" % [q["text"], int(q["prog"]), int(q["goal"]), "  (fertig!)" if q["done"] else ""], 18, Color(0.5, 1.0, 0.6) if q["done"] else Color(0.85, 0.9, 1.0), 4)
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(ql)

	var btn = Style.button("Weiter", Color(0.2, 0.75, 0.3), 44, Vector2(380, 96))
	btn.pressed.connect(_on_continue)
	vb.add_child(btn)

	if win:
		_confetti(layer)
	title.pivot_offset = Vector2(250, 55)
	title.scale = Vector2(0.2, 0.2)
	var tw = create_tween()
	tw.tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sub_text() -> String:
	match place:
		2:
			return "Fast geschafft!"
		3:
			return "Auf dem Podest!"
		4:
			return "Knapp daneben."
	return "Nächstes Mal klappt's."


func _confetti(layer) -> void:
	var cols = [Color(1.0, 0.8, 0.2), Color(1.0, 0.4, 0.6), Color(0.3, 0.9, 1.0), Color(0.5, 1.0, 0.4)]
	var vs = layer.get_viewport().get_visible_rect().size
	for i in 60:
		var r = ColorRect.new()
		r.color = cols[i % cols.size()]
		r.size = Vector2(randf_range(8, 16), randf_range(14, 26))
		r.position = Vector2(randf() * vs.x, randf_range(-400.0, -20.0))
		r.rotation = randf() * TAU
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(r)
		var tw = create_tween().set_loops()
		var dur = randf_range(2.0, 4.0)
		tw.tween_property(r, "position:y", vs.y + 40.0, dur).from(-30.0)


func _on_continue() -> void:
	Sfx.play("click")
	continue_pressed.emit()
