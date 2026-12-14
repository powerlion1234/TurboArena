class_name SettingsPanel
extends ColorRect
# Einstellungen für Menü und Pause: Sound, Musik, Auto-Zielen, Grafik

signal closed
signal redeemed

const TABS = ["Steuerung", "Audio", "Grafik", "Zugang"]
const KEYS = {
	"Steuerung": ["auto_aim", "left_hand", "stick_scale"],
	"Audio": ["sound_on", "music_on", "sfx_vol", "music_vol"],
	"Grafik": ["low_quality", "screen_shake"],
	"Zugang": ["colorblind", "reduce_flash", "big_text", "tut_reset"],
}
var tab_btns = {}
var tab_boxes = {}
var labels = {}
var sliders = {}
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
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for tn in TABS:
		var tb = Style.button(tn, Color(0.3, 0.35, 0.75), 20, Vector2(112, 46))
		tb.pressed.connect(_show_tab.bind(tn))
		tabs.add_child(tb)
		tab_btns[tn] = tb
	for tn in TABS:
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		box.custom_minimum_size = Vector2(460, 300)
		v.add_child(box)
		tab_boxes[tn] = box
		for key in KEYS[tn]:
			if key == "sfx_vol" or key == "music_vol":
				var lb = Style.label("", 22, Color.WHITE, 5)
				box.add_child(lb)
				labels[key] = lb
				var sl = HSlider.new()
				sl.min_value = 0.0
				sl.max_value = 1.0
				sl.step = 0.05
				sl.custom_minimum_size = Vector2(460, 40)
				sl.value = float(Game.get(key))
				sl.value_changed.connect(_slide.bind(key))
				box.add_child(sl)
				sliders[key] = sl
			else:
				var bt = Style.button("", Color(0.3, 0.35, 0.75), 24, Vector2(460, 56))
				bt.pressed.connect(_toggle.bind(key))
				box.add_child(bt)
				btns[key] = bt
	_show_tab("Steuerung")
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


func _show_tab(tn: String) -> void:
	for k in tab_boxes:
		tab_boxes[k].visible = (k == tn)
		tab_btns[k].modulate = Color(1, 1, 1) if k == tn else Color(0.7, 0.7, 0.8)
	Sfx.play("click")


func _slide(val: float, key: String) -> void:
	Game.set(key, val)
	Game.save_data()
	if key == "music_vol":
		Sfx.apply_music_vol()
	refresh()


func _text(key: String) -> String:
	var on = bool(Game.get(key)) if typeof(Game.get(key)) == TYPE_BOOL else false
	match key:
		"tut_reset":
			return "Tipps zurücksetzen (%d gesehen)" % Game.tut_seen.size()
		"left_hand":
			return "Linkshänder-Layout: " + ("AN" if on else "AUS")
		"stick_scale":
			return "Tastengröße: %d %%" % int(round(Game.stick_scale * 100.0))
		"screen_shake":
			return "Bildschirmwackeln: " + ("AN" if on else "AUS")
		"colorblind":
			return "Farbenblind-Modus (Blau/Gelb): " + ("AN" if on else "AUS")
		"reduce_flash":
			return "Weniger Blitze: " + ("AN" if on else "AUS")
		"big_text":
			return "Große Schrift im Spiel: " + ("AN" if on else "AUS")
		"sfx_vol":
			return "Effekte: %d %%" % int(round(Game.sfx_vol * 100.0))
		"music_vol":
			return "Musik: %d %%" % int(round(Game.music_vol * 100.0))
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
	for key in labels:
		labels[key].text = _text(key)
		sliders[key].set_value_no_signal(float(Game.get(key)))


func _toggle(key: String) -> void:
	if key == "tut_reset":
		Game.tut_seen = {}
		Game.save_data()
		refresh()
		Sfx.play("click")
		return
	if key == "stick_scale":
		var steps = [0.8, 1.0, 1.15, 1.3]
		var i = 0
		for k in steps.size():
			if absf(steps[k] - Game.stick_scale) < 0.03:
				i = k
		Game.stick_scale = steps[(i + 1) % steps.size()]
		Game.save_data()
		refresh()
		Sfx.play("click")
		return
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
