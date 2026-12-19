class_name Skins
extends RefCounted
# Skin-System: rein optisch. Skins ändern Farben, Kopfbedeckung, Ausrüstung und (Legendär) Aura,
# Geschossfarbe, Spawn- und Siegesanimation. Sie ändern NIE Trefferfläche, Reichweite, Tempo, Sichtbarkeit oder Stärke.
# Seltenheiten: Basis, Ungewöhnlich, Episch, Legendär.

const RARITIES = ["Basis", "Ungewöhnlich", "Episch", "Legendär"]
const RARITY_COLORS = {"Basis": Color(0.75, 0.8, 0.9), "Ungewöhnlich": Color(0.45, 0.85, 0.5), "Episch": Color(0.72, 0.45, 1.0), "Legendär": Color(1.0, 0.8, 0.2)}

# Trio-Serien: jedes Trio hat eine eigene Episch-Serie. Ein Set verlangt nie alle drei Skins.
const SERIES = {
	"wildwuchs": {"name": "Herbstlaub", "kit": "laub", "hue": 0.08},
	"eisenherz": {"name": "Rittergarde", "kit": "ritter", "hue": 0.0},
	"nachtzirkel": {"name": "Mondschein", "kit": "mond", "hue": 0.1},
	"funkenflug": {"name": "Festival", "kit": "festival", "hue": -0.12},
	"hafenbande": {"name": "Pirat", "kit": "pirat", "hue": 0.05},
	"schattenpfad": {"name": "Neon-Ninja", "kit": "neon", "hue": 0.3},
	"schrott": {"name": "Chrom", "kit": "chrom", "hue": 0.0},
	"nebel": {"name": "Maskenball", "kit": "masken", "hue": 0.15},
	"wolken": {"name": "Himmelspilot", "kit": "pilot", "hue": -0.05},
	"tiefsee": {"name": "Korallenriff", "kit": "koralle", "hue": -0.2},
	"chronos": {"name": "Uhrmacher", "kit": "chrom", "hue": 0.05},
	"kristall": {"name": "Eisblume", "kit": "mond", "hue": 0.25},
	"sterne": {"name": "Weltraum", "kit": "pilot", "hue": 0.1},
	"nachtmarkt": {"name": "Karneval", "kit": "masken", "hue": -0.15},
	"nagerbande": {"name": "Käsefabrik", "kit": "chrom", "hue": 0.12}
}
const UNCOMMON_NAMES = ["Dämmerung", "Sorbet", "Frost", "Glut"]
const UNCOMMON_HUES = [0.33, -0.25, 0.5, -0.1]


static func list(bid: String) -> Array:
	var d = Game.BRAWLERS[bid]
	var tk = Game.trio_of(bid)
	var ser = SERIES[tk] if SERIES.has(tk) else SERIES[SERIES.keys()[0]]
	var idx = maxi(0, Game.order.find(bid))
	var nm = String(d["name"])
	var out = []
	out.append({"id": "basis", "name": nm + " (Basis)", "rarity": "Basis", "hue": 0.0, "sat": 1.0, "val": 1.0, "kit": "",
		"cost": 0, "need_matches": 0, "need_trophies": 0, "path": "Immer verfügbar"})
	out.append({"id": "farbe", "name": "%s %s" % [nm, UNCOMMON_NAMES[idx % 4]], "rarity": "Ungewöhnlich", "hue": UNCOMMON_HUES[idx % 4], "sat": 1.05, "val": 1.0, "kit": "",
		"cost": 0, "need_matches": 3, "need_trophies": 0, "path": "Spiele 3 Matches mit %s" % nm})
	out.append({"id": "serie", "name": "%s %s" % [nm, ser["name"]], "rarity": "Episch", "hue": float(ser["hue"]), "sat": 1.0, "val": 1.0, "kit": String(ser["kit"]),
		"cost": 1600, "need_matches": 0, "need_trophies": 0, "path": "1600 Münzen (Serie %s)" % ser["name"]})
	out.append({"id": "gold", "name": "Goldener " + nm, "rarity": "Legendär", "hue": 0.0, "sat": 1.0, "val": 1.0, "kit": "gold", "gold": true,
		"cost": 3500, "need_matches": 10, "need_trophies": 0, "path": "3500 Münzen und 10 Matches mit %s" % nm})
	return out


static func get_skin(bid: String, sid: String) -> Dictionary:
	for sk in list(bid):
		if sk["id"] == sid:
			return sk
	return list(bid)[0]


static func rarity_color(r: String) -> Color:
	return RARITY_COLORS.get(r, Color.WHITE)


# ---------- Anwenden auf ein BrawlerModel ----------

static func apply(m: BrawlerModel, skin: Dictionary) -> void:
	if skin.is_empty() or String(skin.get("id", "basis")) == "basis" or m.rig == null:
		return
	_recolor(m.rig, float(skin["hue"]), float(skin["sat"]), float(skin["val"]), bool(skin.get("gold", false)))
	m.skin = skin
	_add_kit(m, String(skin["kit"]))
	if String(skin["rarity"]) == "Legendär":
		_add_aura(m)


static func _recolor(n: Node, dh: float, ds: float, dv: float, gold: bool) -> void:
	for c in n.get_children():
		if c.has_meta("trio"):
			continue
		if c is MeshInstance3D and c.material_override is ShaderMaterial:
			var mat: ShaderMaterial = c.material_override
			var col = mat.get_shader_parameter("albedo")
			if col is Color:
				var ok_col = not (col.s < 0.14 and col.v > 0.88) and col.v > 0.2
				if gold and col.s > 0.12 and col.v > 0.2:
					mat.set_shader_parameter("albedo", Color.from_hsv(0.12, clampf(col.s * 0.8 + 0.1, 0.0, 0.85), clampf(col.v * 0.5 + 0.55, 0.0, 1.0), col.a))
				elif ok_col:
					var h = fposmod(col.h + dh, 1.0)
					mat.set_shader_parameter("albedo", Color.from_hsv(h, clampf(col.s * ds, 0.0, 1.0), clampf(col.v * dv, 0.0, 1.0), col.a))
		_recolor(c, dh, ds, dv, gold)


static func _mesh(parent: Node3D, mi: MeshInstance3D, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _add_kit(m: BrawlerModel, kit: String) -> void:
	var h: Node3D = m.head
	var rig: Node3D = m.rig
	if h == null:
		return
	var top = 0.5
	match kit:
		"laub":
			for i in 5:
				var a = TAU * float(i) / 5.0
				_mesh(h, Style.cylinder(0.0, 0.1, 0.3, Color(0.95, 0.5, 0.15) if i % 2 == 0 else Color(0.8, 0.3, 0.1), 0.0), Vector3(cos(a) * 0.3, top + 0.05, sin(a) * 0.3), Vector3(sin(a) * 25.0, 0, -cos(a) * 25.0))
			_mesh(rig, Style.sphere(0.2, Color(0.85, 0.45, 0.15), 0.6, 0.0), Vector3(0.35, 1.5, 0.3))
		"ritter":
			_mesh(h, Style.sphere(0.5, Color(0.7, 0.74, 0.82), 0.7, 0.03), Vector3(0, 0.22, 0.02))
			_mesh(h, Style.box(Vector3(0.1, 0.34, 0.5), Color(0.85, 0.2, 0.25), 0.0), Vector3(0, 0.62, 0.05))
			for sx in [-1.0, 1.0]:
				_mesh(rig, Style.sphere(0.26, Color(0.7, 0.74, 0.82), 0.7, 0.03), Vector3(sx * 0.62, 1.18, 0))
		"mond":
			_mesh(h, Style.cylinder(0.0, 0.42, 0.9, Color(0.25, 0.2, 0.5), 0.03), Vector3(-0.05, 0.85, 0.1), Vector3(-12, 0, 8))
			_mesh(h, Style.sphere(0.1, Color(1.0, 0.95, 0.5), 1.0, 0.0), Vector3(-0.2, 1.3, 0.2))
			_mesh(rig, Style.sphere(0.12, Color(1.0, 0.95, 0.6), 1.0, 0.0), Vector3(-0.5, 1.4, -0.3))
		"festival":
			_mesh(h, Style.cylinder(0.0, 0.3, 0.7, Color(1.0, 0.4, 0.7), 0.03), Vector3(0, 0.85, 0))
			_mesh(h, Style.sphere(0.12, Color(1.0, 0.95, 0.3), 1.0, 0.0), Vector3(0, 1.22, 0))
			for k in 4:
				_mesh(rig, Style.sphere(0.07, [Color(1, 0.4, 0.4), Color(0.4, 1, 0.5), Color(0.4, 0.6, 1), Color(1, 0.9, 0.3)][k], 1.0, 0.0), Vector3(-0.5 + 0.33 * float(k), 1.9, 0.5))
		"pirat":
			_mesh(h, Style.box(Vector3(1.0, 0.1, 0.8), Color(0.15, 0.12, 0.18), 0.03), Vector3(0, top, 0))
			_mesh(h, Style.box(Vector3(0.6, 0.3, 0.55), Color(0.15, 0.12, 0.18), 0.03), Vector3(0, top + 0.18, 0))
			_mesh(h, Style.sphere(0.1, Color(0.95, 0.95, 0.95), 1.0, 0.0), Vector3(0, top + 0.2, -0.3))
			_mesh(h, Style.cylinder(0.12, 0.12, 0.04, Color(0.05, 0.05, 0.08), 0.0), Vector3(0.17, 0.02, -0.42), Vector3(90, 0, 0))
			_mesh(rig, Style.box(Vector3(1.1, 0.14, 0.12), Color(0.85, 0.2, 0.2), 0.0), Vector3(0, 0.62, -0.46))
		"neon":
			_mesh(h, Style.box(Vector3(0.9, 0.09, 0.9), Color(0.2, 1.0, 0.9), 0.0), Vector3(0, 0.22, 0.0))
			for sx in [-1.0, 1.0]:
				_mesh(rig, Style.box(Vector3(0.12, 0.5, 0.2), Color(1.0, 0.25, 0.85), 0.0), Vector3(sx * 0.58, 1.1, 0))
			_mesh(rig, Style.box(Vector3(0.5, 0.08, 0.1), Color(0.2, 1.0, 0.9), 0.0), Vector3(0, 0.85, -0.44))
		"chrom":
			_mesh(h, Style.sphere(0.46, Color(0.78, 0.82, 0.9), 0.65, 0.03), Vector3(0, 0.2, 0.02))
			for sx in [-1.0, 1.0]:
				_mesh(h, Style.cylinder(0.14, 0.14, 0.08, Color(0.5, 0.9, 1.0), 0.02), Vector3(sx * 0.18, 0.08, -0.4), Vector3(90, 0, 0))
			_mesh(rig, Style.box(Vector3(0.7, 0.5, 0.3), Color(0.6, 0.64, 0.72), 0.04), Vector3(0, 0.95, 0.45))
		"masken":
			_mesh(h, Style.box(Vector3(0.74, 0.22, 0.08), Color(0.95, 0.9, 0.5), 0.02), Vector3(0, 0.02, -0.4))
			_mesh(h, Style.cylinder(0.0, 0.08, 0.6, Color(0.95, 0.3, 0.5), 0.0), Vector3(0.3, 0.7, 0.0), Vector3(0, 0, -25))
			_mesh(h, Style.cylinder(0.0, 0.08, 0.5, Color(0.3, 0.9, 0.6), 0.0), Vector3(0.1, 0.72, 0.0), Vector3(0, 0, -8))
		"pilot":
			for sx in [-1.0, 1.0]:
				_mesh(h, Style.cylinder(0.16, 0.16, 0.06, Color(0.6, 0.9, 1.0), 0.02), Vector3(sx * 0.17, 0.14, -0.38), Vector3(90, 0, 0))
			_mesh(h, Style.box(Vector3(0.8, 0.08, 0.1), Color(0.3, 0.2, 0.12), 0.0), Vector3(0, 0.14, -0.36))
			_mesh(rig, Style.box(Vector3(0.18, 0.08, 1.0), Color(0.95, 0.9, 0.7), 0.0), Vector3(0.3, 1.25, 0.6), Vector3(0, 12, 0))
		"koralle":
			for i in 3:
				_mesh(h, Style.cylinder(0.0, 0.1, 0.4, Color(1.0, 0.5, 0.55), 0.02), Vector3((float(i) - 1.0) * 0.2, top + 0.15, 0), Vector3(0, 0, (float(i) - 1.0) * -22.0))
			_mesh(h, Style.sphere(0.09, Color(0.95, 0.97, 1.0), 1.0, 0.0), Vector3(0, top, -0.25))
			_mesh(rig, Style.sphere(0.2, Color(0.95, 0.6, 0.65), 0.6, 0.02), Vector3(-0.55, 1.2, 0.0))
		"gold":
			for i in 5:
				var a = TAU * float(i) / 5.0
				_mesh(h, Style.cylinder(0.0, 0.08, 0.3, Color(1.0, 0.85, 0.2), 0.02), Vector3(cos(a) * 0.28, top + 0.06, sin(a) * 0.28))
			_mesh(h, Style.cylinder(0.3, 0.3, 0.12, Color(1.0, 0.85, 0.2), 0.02), Vector3(0, top - 0.02, 0))
			_mesh(rig, Style.box(Vector3(0.9, 1.0, 0.06), Color(0.85, 0.15, 0.2), 0.02), Vector3(0, 0.95, 0.5), Vector3(-6, 0, 0))
			for sx in [-1.0, 1.0]:
				_mesh(rig, Style.sphere(0.2, Color(1.0, 0.85, 0.2), 0.6, 0.02), Vector3(sx * 0.6, 1.2, 0))


static func _add_aura(m: BrawlerModel) -> void:
	var col = Color(1.0, 0.85, 0.3)
	var ring = Style.cylinder(0.95, 0.95, 0.03, col, 0.0)
	ring.material_override.set_shader_parameter("flash", 0.5)
	ring.position = Vector3(0, 0.06, 0)
	m.rig.get_parent().add_child(ring)
	m.aura = ring
	for i in 4:
		var sp = Style.sphere(0.07, col, 1.0, 0.0)
		sp.material_override.set_shader_parameter("flash", 0.8)
		m.rig.get_parent().add_child(sp)
		m.aura_sparks.append(sp)


# Geschossfarbe der Legendär-Skins (nur Optik)
static func proj_color(skin: Dictionary, base: Color) -> Color:
	if String(skin.get("rarity", "")) == "Legendär":
		return Color(1.0, 0.85, 0.3).lerp(base, 0.25)
	return base
