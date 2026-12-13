class_name SettingsPanel
extends ColorRect
# Einstellungen für Menü und Pause: Sound, Musik, Auto-Zielen, Grafik

signal closed
signal redeemed

var btns = {}
var dev_code = false
var code_edit = null
var code_msg = null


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
	if dev_code:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		code_edit = LineEdit.new()
		code_edit.placeholder_text = "Code eingeben"
		code_edit.custom_minimum_size = Vector2(300, 50)
		code_edit.add_theme_font_size_override("font_size", 22)
		code_edit.text_submitted.connect(_redeem)
		row.add_child(code_edit)
		var ok = Style.button("OK", Color(0.35, 0.4, 0.8), 22, Vector2(148, 50))
		ok.pressed.connect(_redeem_click)
		row.add_child(ok)
		code_msg = Style.label("", 18, Color(0.5, 1.0, 0.6), 4)
		code_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(code_msg)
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


func _redeem_click() -> void:
	_redeem(code_edit.text)


func _redeem(text: String) -> void:
	Sfx.play("click")
	if Game.redeem_code(text):
		code_msg.text = "Alle Brawler freigeschaltet!"
		code_msg.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
		code_edit.text = ""
		redeemed.emit()
	else:
		code_msg.text = "Code unbekannt."
		code_msg.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))


func _close() -> void:
	visible = false
	Sfx.play("click")
	closed.emit()
