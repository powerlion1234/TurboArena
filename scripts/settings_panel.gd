class_name SettingsPanel
extends ColorRect
# Einstellungen für Menü und Pause: Sound, Musik, Auto-Zielen, Grafik

signal closed

var btns = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0, 0.7)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c = CenterContainer.new()
	add_child(c)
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
		var b = Style.button("", Color(0.3, 0.35, 0.75), 28, Vector2(460, 66))
		b.pressed.connect(_toggle.bind(key))
		v.add_child(b)
		btns[key] = b
	var close = Style.button("Schließen", Color(0.2, 0.7, 0.3), 30, Vector2(460, 70))
	close.pressed.connect(_close)
	v.add_child(close)
	refresh()


func _text(key: String) -> String:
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


func refresh() -> void:
	for key in btns:
		btns[key].text = _text(key)


func _toggle(key: String) -> void:
	Game.set(key, not bool(Game.get(key)))
	Game.save_data()
	if key == "music_on":
		if Game.music_on:
			Sfx.start_music(-12.0)
		else:
			Sfx.stop_music()
	refresh()
	Sfx.play("click")


func _close() -> void:
	visible = false
	Sfx.play("click")
	closed.emit()
