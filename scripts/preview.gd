class_name Preview
extends Node3D
# Flache, durchsichtige Zielvorschau auf dem Boden (Bahnen, Kreise, Reichweitenringe).
# Bekommt dieselben Bahn-/Kreisdaten wie die echte Wirkung (Fighter.attack_lanes / make_super_spec).

var mi = null
var im = null
var mat = null


func _ready() -> void:
	im = ImmediateMesh.new()
	mi = MeshInstance3D.new()
	mi.mesh = im
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0, 0.12, 0)
	mi.visible = false
	add_child(mi)


func hide_all() -> void:
	if mi != null:
		mi.visible = false
		im.clear_surfaces()


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	im.surface_set_color(col)
	im.surface_add_vertex(a)
	im.surface_set_color(col)
	im.surface_add_vertex(b)
	im.surface_set_color(col)
	im.surface_add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, e, col)


func _lane(l: Dictionary, col: Color) -> void:
	var o = Vector3(l["o"])
	var dd = Vector3(l["d"])
	var perp = Vector3(-dd.z, 0, dd.x) * float(l["w"]) * 0.5
	var e = o + dd * float(l["len"])
	_quad(o - perp, o + perp, e + perp, e - perp, col)
	var core = perp.normalized() * 0.07
	_quad(o - core, o + core, e + core, e - core, Color(col.r, col.g, col.b, minf(0.7, col.a * 2.6)))


func _disc(c: Vector3, r: float, col: Color) -> void:
	var n = 40
	for i in n:
		var a0 = TAU * float(i) / float(n)
		var a1 = TAU * float(i + 1) / float(n)
		_tri(c, c + Vector3(cos(a0), 0, sin(a0)) * r, c + Vector3(cos(a1), 0, sin(a1)) * r, col)


func _ring(c: Vector3, r: float, w: float, col: Color) -> void:
	var n = 48
	for i in n:
		var a0 = TAU * float(i) / float(n)
		var a1 = TAU * float(i + 1) / float(n)
		var d0 = Vector3(cos(a0), 0, sin(a0))
		var d1 = Vector3(cos(a1), 0, sin(a1))
		_quad(c + d0 * (r - w), c + d0 * r, c + d1 * r, c + d1 * (r - w), col)


# lanes: Array aus {o,d,len,w}, circles: Array aus {c,r}, rings: Array aus {c,r}
func show_shapes(lanes: Array, circles: Array, rings: Array, col: Color, alpha: float = 0.2) -> void:
	im.clear_surfaces()
	if lanes.is_empty() and circles.is_empty() and rings.is_empty():
		mi.visible = false
		return
	mi.visible = true
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var fill = Color(col.r, col.g, col.b, alpha)
	for l in lanes:
		_lane(l, fill)
	for c in circles:
		_disc(Vector3(c["c"]), float(c["r"]), fill)
		_ring(Vector3(c["c"]), float(c["r"]), 0.14, Color(col.r, col.g, col.b, 0.75))
	for r in rings:
		_ring(Vector3(r["c"]), float(r["r"]), 0.08, Color(col.r, col.g, col.b, 0.4))
	im.surface_end()
