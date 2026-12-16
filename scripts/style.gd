class_name Style
extends RefCounted
# Zentrale Optik: Toon-Materialien mit dicker Outline, Meshes, UI-Buttons und Labels

static var OUTLINE = Color(0.07, 0.04, 0.14)
static var _sh_toon = null
static var _sh_outline = null
static var _sh_radial = null


static func _load() -> void:
	if _sh_toon == null:
		_sh_toon = load("res://shaders/toon.gdshader")
		_sh_outline = load("res://shaders/outline.gdshader")
		_sh_radial = load("res://shaders/outline_radial.gdshader")


static func env_outline() -> float:
	return 0.0 if Game.low_quality else 0.05


static func toon(color: Color, outline: float = 0.045, radial: bool = false) -> ShaderMaterial:
	_load()
	var m = ShaderMaterial.new()
	m.shader = _sh_toon
	m.set_shader_parameter("albedo", color)
	if outline > 0.0:
		var o = ShaderMaterial.new()
		o.shader = _sh_radial if radial else _sh_outline
		o.set_shader_parameter("thickness", outline)
		m.next_pass = o
	return m


static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	return mi


static func sphere(r: float, color: Color, sy: float = 1.0, outline: float = 0.045) -> MeshInstance3D:
	var m = SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * sy
	m.radial_segments = 20
	m.rings = 10
	return _mi(m, toon(color, outline))


static func box(size: Vector3, color: Color, outline: float = 0.05) -> MeshInstance3D:
	var m = BoxMesh.new()
	m.size = size
	var mi = _mi(m, toon(color, outline, true))
	mi.material_override.set_shader_parameter("gloss", 0.0)
	return mi


static func cylinder(top: float, bottom: float, h: float, color: Color, outline: float = 0.04) -> MeshInstance3D:
	var m = CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 18
	m.rings = 1
	return _mi(m, toon(color, outline, true))


static func capsule(r: float, h: float, color: Color, outline: float = 0.045) -> MeshInstance3D:
	var m = CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0 + 0.01)
	m.radial_segments = 18
	m.rings = 6
	return _mi(m, toon(color, outline))


static func blob_shadow(radius: float, alpha: float = 0.28) -> MeshInstance3D:
	var cm = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.01
	cm.radial_segments = 20
	cm.rings = 1
	var sm = StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, alpha)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _mi(cm, sm)


# ---------- UI ----------

static func sb(color: Color, pressed: bool = false) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(18)
	s.border_color = OUTLINE
	s.set_border_width_all(5)
	s.border_width_bottom = 6 if pressed else 12
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	s.border_blend = false
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 8 if pressed else 14
	return s


static func panel(color: Color, radius: int = 22) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = OUTLINE
	s.set_border_width_all(4)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 5)
	return s


# Karte mit Rahmenfarbe (Seltenheit) und getöntem Hintergrund (Trio)
static func card_sb(bg: Color, border: Color, pressed: bool = false) -> StyleBoxFlat:
	var s = sb(bg, pressed)
	s.border_color = border
	s.set_border_width_all(6)
	s.border_width_bottom = 8 if pressed else 12
	s.set_corner_radius_all(20)
	return s


static func style_button(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", sb(color))
	b.add_theme_stylebox_override("hover", sb(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", sb(color.darkened(0.15), true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func button(text: String, color: Color, fsize: int = 30, min_size: Vector2 = Vector2(180, 64)) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", OUTLINE)
	b.add_theme_constant_override("outline_size", 8)
	style_button(b, color)
	b.button_down.connect(_press.bind(b, true))
	b.button_up.connect(_press.bind(b, false))
	return b


# Druck-Rückmeldung: Button wird kurz kleiner
static func _press(b: Button, down: bool) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw = b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.94, 0.94) if down else Vector2.ONE, 0.07)


static func label(text: String, fsize: int = 28, color: Color = Color.WHITE, outline: int = 8) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", outline)
	return l


static func pbar(color: Color, height: float = 22.0) -> ProgressBar:
	var pb = ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.custom_minimum_size = Vector2(0, height)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.22, 0.18, 0.42)
	bg.set_corner_radius_all(8)
	bg.border_color = OUTLINE
	bg.set_border_width_all(3)
	var fg = StyleBoxFlat.new()
	fg.bg_color = color
	fg.set_corner_radius_all(6)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb
