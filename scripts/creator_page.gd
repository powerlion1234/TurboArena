class_name CreatorPage
extends Control
# Menüseite des Brawler-Creators: links alle Optionen, rechts Zusammenfassung, Stärke und Speichern.
# Die 3D-Vorschau zeigt die Lobby (Signal preview_changed).

signal preview_changed
signal saved(id)
signal deleted(id)
signal train_requested(id)
signal message(text)
signal rotate_preview(amount)
signal demo_requested(kind)

var desc_labels: Dictionary = {}

var d: Dictionary = {}
var labels: Dictionary = {}
var opts: Dictionary = {}
var rows: VBoxContainer = null
var name_edit: LineEdit = null
var summary_label: Label = null
var power_bar: ProgressBar = null
var power_label: Label = null
var save_btn: Button = null
var try_btn: Button = null
var list_box: VBoxContainer = null
var pending_delete = ""
var gadget_opts: Array = []
var star_opts: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Creator.draft.is_empty():
		Creator.draft = Creator.default_draft()
	d = Creator.draft
	gadget_opts = Creator.gadget_labels()
	star_opts = Creator.star_labels()
	var hb = HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var left = PanelContainer.new()
	left.add_theme_stylebox_override("panel", Style.panel(Color(0.07, 0.09, 0.27, 0.95), 22))
	hb.add_child(left)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	rows.custom_minimum_size = Vector2(540, 0)
	sc.add_child(rows)
	var mid = Control.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(mid)
	var right = PanelContainer.new()
	right.add_theme_stylebox_override("panel", Style.panel(Color(0.07, 0.09, 0.27, 0.95), 22))
	hb.add_child(right)
	var rs = ScrollContainer.new()
	rs.custom_minimum_size = Vector2(380, 0)
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(rs)
	var rv = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rv.custom_minimum_size = Vector2(360, 0)
	rs.add_child(rv)
	_build_rows()
	_build_right(rv)
	_refresh()


# ---------- Zeilen links ----------

func _header(text: String) -> void:
	var l = Style.label(text, 22, Color(1.0, 0.85, 0.2), 5)
	l.custom_minimum_size = Vector2(0, 34)
	rows.add_child(l)


func _row(text: String) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var l = Style.label(text, 17, Color(0.85, 0.9, 1.0), 4)
	l.custom_minimum_size = Vector2(130, 0)
	h.add_child(l)
	rows.add_child(h)
	return h


func _small(text: String, cb: Callable) -> Button:
	var b = Style.button(text, Color(0.3, 0.35, 0.75), 18, Vector2(40, 40))
	b.pressed.connect(cb)
	return b


func _value(key: String) -> Label:
	var v = Style.label("", 16, Color(1.0, 0.92, 0.6), 4)
	v.custom_minimum_size = Vector2(170, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.clip_text = true
	labels[key] = v
	return v


func _choice(text: String, key: String, options: Array, jump: int = 0) -> void:
	var h = _row(text)
	opts[key] = options
	if jump > 0:
		h.add_child(_small("«", _step.bind(key, -jump)))
	h.add_child(_small("‹", _step.bind(key, -1)))
	h.add_child(_value(key))
	h.add_child(_small("›", _step.bind(key, 1)))
	if jump > 0:
		h.add_child(_small("»", _step.bind(key, jump)))


func _desc(key: String) -> void:
	var l = Style.label("", 14, Color(0.7, 0.95, 0.8), 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	desc_labels[key] = l
	rows.add_child(l)


func _step(key: String, delta: int) -> void:
	if key == "role_i":
		var ri = Creator.ROLES.find(String(d["role"]))
		d["role"] = Creator.ROLES[posmod(ri + delta, Creator.ROLES.size())]
		_changed(key)
		return
	var n = opts[key].size()
	d[key] = posmod(int(d[key]) + delta, n)
	_changed(key)


func _num(s: Dictionary) -> void:
	var h = _row(String(s["n"]))
	var big = (float(s["max"]) - float(s["min"])) / float(s["step"]) > 12.0
	if big:
		h.add_child(_small("−−", _nstep.bind(s, -5.0)))
	h.add_child(_small("−", _nstep.bind(s, -1.0)))
	h.add_child(_value(String(s["k"])))
	h.add_child(_small("+", _nstep.bind(s, 1.0)))
	if big:
		h.add_child(_small("++", _nstep.bind(s, 5.0)))


func _nstep(s: Dictionary, mult: float) -> void:
	var k = String(s["k"])
	var v = float(d[k]) + mult * float(s["step"])
	v = snappedf(clampf(v, float(s["min"]), float(s["max"])), float(s["step"]))
	d[k] = clampf(v, float(s["min"]), float(s["max"]))
	_changed(k)


func _fmt(s: Dictionary, v: float) -> String:
	if bool(s["i"]):
		return String(s["f"]) % int(round(v))
	return String(s["f"]) % v


func _build_rows() -> void:
	_header("Grundlagen")
	var h = _row("Name")
	name_edit = LineEdit.new()
	name_edit.max_length = 10
	name_edit.custom_minimum_size = Vector2(250, 40)
	name_edit.text = String(d["name"])
	name_edit.text_changed.connect(_on_name)
	h.add_child(name_edit)
	_choice("Rolle", "role_i", Creator.ROLES)
	_header("Werte")
	for s in Creator.STATS:
		if String(s["k"]) == "sup_scale":
			continue
		_num(s)
	_header("Angriff")
	_choice("Form", "shape", Creator.SHAPE_NAMES, 5)
	var fxn = []
	for f in Creator.FX:
		fxn.append(String(f["n"]))
	_choice("Effekt", "fx", fxn, 5)
	_desc("fx")
	_choice("Durchschlagend", "pierce", ["Nein", "Ja"])
	_header("Super")
	_choice("Super wie bei", "sup_from", Creator.base_names(), 5)
	_desc("sup_from")
	for s in Creator.STATS:
		if String(s["k"]) == "sup_scale":
			_num(s)
	_header("Gadgets")
	_choice("Gadget 1", "g1", gadget_opts, 10)
	_desc("g1")
	_choice("Gadget 2", "g2", gadget_opts, 10)
	_desc("g2")
	_header("Starpowers")
	_choice("Starpower 1", "s1", star_opts, 10)
	_desc("s1")
	_choice("Starpower 2", "s2", star_opts, 10)
	_desc("s2")
	_header("Farben")
	_choice("Hauptfarbe", "c_main", Creator.SWATCH_NAMES, 5)
	_choice("Zweitfarbe", "c_acc", Creator.SWATCH_NAMES, 5)
	_choice("Kopffarbe", "c_head", Creator.SWATCH_NAMES, 5)
	_choice("Geschossfarbe", "c_proj", Creator.SWATCH_NAMES, 5)
	_header("Aussehen")
	for l in Creator.LOOK:
		_choice(String(l["n"]), String(l["k"]), l["o"])
	for s in Creator.LOOK_NUMS:
		_num(s)


# ---------- rechte Seite ----------

func _build_right(rv: VBoxContainer) -> void:
	rv.add_child(Style.label("Dein Brawler", 26, Color(1.0, 0.85, 0.2), 6))
	var vh = Style.label("Vorschau: in der Mitte ziehen oder drehen", 14, Color(0.7, 0.85, 1.0), 3)
	rv.add_child(vh)
	var rot = HBoxContainer.new()
	rot.add_theme_constant_override("separation", 6)
	var rl = Style.button("Links drehen", Color(0.3, 0.35, 0.75), 16, Vector2(110, 40))
	rl.pressed.connect(func(): rotate_preview.emit(-0.8))
	rot.add_child(rl)
	var rr = Style.button("Rechts drehen", Color(0.3, 0.35, 0.75), 16, Vector2(110, 40))
	rr.pressed.connect(func(): rotate_preview.emit(0.8))
	rot.add_child(rr)
	var rz = Style.button("Zufall", Color(0.75, 0.45, 0.2), 16, Vector2(110, 40))
	rz.pressed.connect(_on_random)
	rot.add_child(rz)
	rv.add_child(rot)
	var dm = HBoxContainer.new()
	dm.add_theme_constant_override("separation", 6)
	var da = Style.button("Angriff zeigen", Color(0.85, 0.5, 0.15), 17, Vector2(170, 44))
	da.pressed.connect(func(): demo_requested.emit("atk"))
	dm.add_child(da)
	var ds = Style.button("Super zeigen", Color(0.8, 0.3, 0.7), 17, Vector2(170, 44))
	ds.pressed.connect(func(): demo_requested.emit("sup"))
	dm.add_child(ds)
	rv.add_child(dm)
	rv.add_child(_note("Schematische Vorschau: Form, Zahl, Streuung und Reichweite des Angriffs; beim Super die Art der Wirkung."))
	summary_label = Style.label("", 15, Color(0.9, 0.93, 1.0), 4)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.custom_minimum_size = Vector2(350, 0)
	rv.add_child(summary_label)
	power_label = Style.label("", 16, Color(1.0, 0.92, 0.6), 4)
	rv.add_child(power_label)
	power_bar = Style.pbar(Color(0.3, 0.85, 0.45), 22.0)
	rv.add_child(power_bar)
	save_btn = Style.button("Speichern", Color(0.2, 0.65, 0.4), 24, Vector2(350, 52))
	save_btn.pressed.connect(_on_save)
	rv.add_child(save_btn)
	try_btn = Style.button("Speichern und ausprobieren", Color(0.2, 0.6, 0.85), 18, Vector2(350, 44))
	try_btn.pressed.connect(_on_try)
	rv.add_child(try_btn)
	var nb = Style.button("Neuer Brawler", Color(0.55, 0.4, 0.85), 20, Vector2(350, 44))
	nb.pressed.connect(_on_new)
	rv.add_child(nb)
	rv.add_child(Style.label("Gespeichert", 20, Color(1.0, 0.85, 0.2), 5))
	list_box = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 6)
	rv.add_child(list_box)


func _rebuild_list() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	if Creator.customs.is_empty():
		var none = Style.label("Noch nichts gespeichert (max. %d)." % Creator.MAX_CUSTOM, 15, Color(0.8, 0.85, 1.0), 4)
		list_box.add_child(none)
		return
	for cid in Creator.customs:
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		var nl = Style.label(String(Creator.customs[cid]["name"]), 17, Color.WHITE, 4)
		nl.custom_minimum_size = Vector2(110, 0)
		nl.clip_text = true
		hb.add_child(nl)
		var eb = Style.button("Ändern", Color(0.3, 0.35, 0.75), 16, Vector2(100, 40))
		eb.pressed.connect(_on_edit.bind(cid))
		hb.add_child(eb)
		var db = Style.button("Sicher?" if pending_delete == cid else "Löschen", Color(0.8, 0.25, 0.3), 16, Vector2(100, 40))
		db.pressed.connect(_on_delete.bind(cid))
		hb.add_child(db)
		list_box.add_child(hb)


# ---------- Aktionen ----------

func _on_name(t: String) -> void:
	d["name"] = t
	_refresh_info()


func _changed(key: String) -> void:
	_refresh()
	if Creator.LOOK_KEYS.has(key):
		preview_changed.emit()


func _note(text: String) -> Label:
	var l = Style.label(text, 13, Color(0.7, 0.8, 1.0), 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(350, 0)
	return l


func _on_random() -> void:
	Creator.randomize_look(d)
	_refresh()
	preview_changed.emit()


func _on_new() -> void:
	Creator.draft = Creator.default_draft()
	d = Creator.draft
	name_edit.text = String(d["name"])
	pending_delete = ""
	_refresh()
	preview_changed.emit()


func _on_edit(cid: String) -> void:
	Creator.draft = Creator.customs[cid].duplicate(true)
	d = Creator.draft
	name_edit.text = String(d["name"])
	pending_delete = ""
	_refresh()
	preview_changed.emit()


func _on_delete(cid: String) -> void:
	if pending_delete != cid:
		pending_delete = cid
		_rebuild_list()
		return
	pending_delete = ""
	Creator.delete_custom(cid)
	if String(d.get("cid", "")) == cid:
		d.erase("cid")
	deleted.emit(cid)
	message.emit("Brawler gelöscht")
	_rebuild_list()


func _save() -> String:
	var n = Creator.norm(d)
	for k in n:
		if k != "cid":
			d[k] = n[k]
	var cid = Creator.save_draft(d)
	if cid == "":
		message.emit("Maximal %d eigene Brawler" % Creator.MAX_CUSTOM)
		return ""
	d["cid"] = cid
	name_edit.text = String(d["name"])
	saved.emit(cid)
	_refresh()
	return cid


func _on_save() -> void:
	var cid = _save()
	if cid != "":
		message.emit("%s gespeichert" % String(d["name"]))


func _on_try() -> void:
	var cid = _save()
	if cid != "":
		train_requested.emit(cid)


# ---------- Anzeige ----------

func _refresh() -> void:
	for key in labels:
		var l: Label = labels[key]
		var k = String(key)
		if k == "role_i":
			l.text = String(d["role"])
			continue
		var stat = _find_stat(k)
		if not stat.is_empty():
			l.text = _fmt(stat, float(d[k]))
		elif opts.has(k):
			var o: Array = opts[k]
			l.text = String(o[clampi(int(d[k]), 0, o.size() - 1)])
	for dk in desc_labels:
		var dl: Label = desc_labels[dk]
		match String(dk):
			"fx":
				dl.text = Creator.FX_DESC[clampi(int(d["fx"]), 0, Creator.FX_DESC.size() - 1)]
			"sup_from":
				dl.text = Creator.super_desc(int(d["sup_from"]))
			"g1", "g2":
				dl.text = Creator.gadget_desc(int(d[String(dk)]))
			"s1", "s2":
				dl.text = Creator.star_desc(int(d[String(dk)]))
	_refresh_info()
	_rebuild_list()


func _find_stat(k: String) -> Dictionary:
	for s in Creator.STATS:
		if String(s["k"]) == k:
			return s
	for s in Creator.LOOK_NUMS:
		if String(s["k"]) == k:
			return s
	return {}


func _refresh_info() -> void:
	var sc = Creator.score(d)
	var ok_name = String(d.get("name", "")).strip_edges() != ""
	var over = sc > Creator.SCORE_LIMIT
	summary_label.text = Creator.summary(d)
	power_bar.value = clampf(sc / (Creator.SCORE_LIMIT * 1.3), 0.0, 1.0)
	power_label.text = "Stärke %d%% (Grenze %d%%)" % [int(round(sc * 100.0)), int(round(Creator.SCORE_LIMIT * 100.0))]
	power_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5) if over else Color(1.0, 0.92, 0.6))
	save_btn.disabled = over or not ok_name
	try_btn.disabled = over or not ok_name
	save_btn.text = "Zu stark: Werte senken" if over else "Speichern"
