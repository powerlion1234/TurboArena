class_name BrawlerModel
extends Node3D
# Baut die Figuren komplett aus Primitiven (Kugeln, Kapseln, Boxen) mit Toon-Shader und Outline.
# Vorne ist -Z. Fuesse stehen auf y=0.

var rig = null
var head = null
var arm_l = null
var arm_r = null
var foot_l = null
var foot_r = null
var mats: Array = []
var speed_factor = 0.0
var kick = 0.0
var flash = 0.0
var _last_flash = 0.0
var t = 0.0
var foot_by = 0.12
var pop = 0.0
var win_pose = false
var bid = ""
var greet = 0.0
var ear_nodes: Array = []
var tail_nodes: Array = []
var anim_style = {"bob": 1.0, "sway": 1.0, "lean": 0.0, "step": 1.0, "arm": 1.0}
var skin = {}
var aura = null
var aura_sparks = []
var sad_pose = false
var swing = 0.0
var cast = 0.0
var react = 0.0
var stunned = false
var dead = false
var tilt = 0.0
var hover = 0.0


func _put(parent, node, pos: Vector3 = Vector3.ZERO):
	node.position = pos
	parent.add_child(node)
	if node is MeshInstance3D and node.material_override is ShaderMaterial:
		mats.append(node.material_override)
	return node


func _sph(parent, r: float, col: Color, pos: Vector3, sy: float = 1.0):
	return _put(parent, Style.sphere(r, col, sy), pos)


func _box(parent, size: Vector3, col: Color, pos: Vector3, outline: float = 0.04):
	return _put(parent, Style.box(size, col, outline), pos)


func _cyl(parent, tr: float, br: float, h: float, col: Color, pos: Vector3, outline: float = 0.035):
	return _put(parent, Style.cylinder(tr, br, h, col, outline), pos)


func _cap(parent, r: float, h: float, col: Color, pos: Vector3):
	return _put(parent, Style.capsule(r, h, col), pos)


func _eyes(parent, y: float, z: float, spread: float, size: float) -> void:
	for sx in [-1.0, 1.0]:
		_sph(parent, size, Color(1, 1, 1), Vector3(sx * spread, y, z))
		_sph(parent, size * 0.55, Color(0.08, 0.05, 0.14), Vector3(sx * spread, y - size * 0.05, z - size * 0.68))
		_glow(parent, _sph(parent, size * 0.2, Color(1, 1, 1), Vector3(sx * spread + size * 0.14, y + size * 0.14, z - size * 0.92)), 1.0)


func _arm(shoulder: Vector3, col: Color, hand_col: Color, hand_r: float, length: float, thick: float = 0.12):
	var a = Node3D.new()
	a.position = shoulder
	rig.add_child(a)
	_cap(a, thick, length, col, Vector3(0, -length * 0.5, 0))
	_sph(a, hand_r, hand_col, Vector3(0, -length, -0.04))
	return a


func _feet(col: Color, size: Vector3, x: float = 0.24) -> void:
	foot_by = size.y * 0.5
	foot_l = Node3D.new()
	foot_l.position = Vector3(-x, foot_by, 0)
	add_child(foot_l)
	_box(foot_l, size, col, Vector3.ZERO, 0.035)
	foot_r = Node3D.new()
	foot_r.position = Vector3(x, foot_by, 0)
	add_child(foot_r)
	_box(foot_r, size, col, Vector3.ZERO, 0.035)


func build(id: String) -> void:
	var d = Game.BRAWLERS[id]
	var c1: Color = d["color"]
	var c2: Color = d["accent"]
	rig = Node3D.new()
	add_child(rig)
	add_child(_shadow())
	match id:
		"bolt":
			_build_bolt(c1, c2)
		"rocko":
			_build_rocko(c1, c2)
		"mira":
			_build_mira(c1, c2)
		"dorn":
			_build_dorn(c1, c2)
		"flare":
			_build_flare(c1, c2)
		"brutus":
			_build_brutus(c1, c2)
		"vex":
			_build_vex(c1, c2)
		"moss":
			_build_moss(c1, c2)
		"riko":
			_build_riko(c1, c2)
		"nyx":
			_build_nyx(c1, c2)
		"pip":
			_build_pip(c1, c2)
		"tika":
			_build_tika(c1, c2)
		"bruno":
			_build_bruno(c1, c2)
		"gus":
			_build_gus(c1, c2)
		"lumi":
			_build_lumi(c1, c2)
		"kaz":
			_build_kaz(c1, c2)
		"marlo":
			_build_marlo(c1, c2)
		"rivet":
			_build_rivet(c1, c2)
		"pogo":
			_build_pogo(c1, c2)
		"torque":
			_build_torque(c1, c2)
		"morrow":
			_build_morrow(c1, c2)
		"klink":
			_build_klink(c1, c2)
		"velvet":
			_build_velvet(c1, c2)
		"skiff":
			_build_skiff(c1, c2)
		"mica":
			_build_mica(c1, c2)
		"rumble":
			_build_rumble(c1, c2)
		"nori":
			_build_nori(c1, c2)
		"brine":
			_build_brine(c1, c2)
		"astra":
			_build_astra(c1, c2)
		"sumi":
			_build_sumi(c1, c2)
		"tempus":
			_build_tempus(c1, c2)
		"echo":
			_build_echo(c1, c2)
		"kronos":
			_build_kronos(c1, c2)
		"frost":
			_build_frost(c1, c2)
		"prisma":
			_build_prisma(c1, c2)
		"geode":
			_build_geode(c1, c2)
		"vesper":
			_build_vesper(c1, c2)
		"joker":
			_build_joker(c1, c2)
		"mull":
			_build_mull(c1, c2)
		"nova":
			_build_nova(c1, c2)
		"orbit":
			_build_orbit(c1, c2)
		"kosmo":
			_build_kosmo(c1, c2)
		"mike":
			_build_mike(c1, c2)
		"nuss":
			_build_nuss(c1, c2)
		"bibo":
			_build_bibo(c1, c2)
		_:
			if d.has("look"):
				_build_custom(c1, c2, d["look"])
	_bs_style(id)
	_trio_detail(id)
	bid = id
	_set_anim_style(id)


# Trio-Erkennung: farbiger Bodenring, Schulterpolster und kleines Emblem-Juwel
# Bewegungsstil je Rolle: Tanks stapfen breit und ruhig, Assassinen federn und lehnen sich vor
func _set_anim_style(id: String) -> void:
	var role = Game.role_of(id)
	match role:
		"Tank", "Wandbrecher":
			anim_style = {"bob": 0.65, "sway": 1.5, "lean": 0.0, "step": 0.8, "arm": 0.7}
		"Assassine":
			anim_style = {"bob": 1.25, "sway": 0.8, "lean": 0.16, "step": 1.2, "arm": 1.2}
		"Scharfschütze":
			anim_style = {"bob": 0.8, "sway": 0.6, "lean": 0.04, "step": 0.9, "arm": 0.6}
		"Artillerie":
			anim_style = {"bob": 0.9, "sway": 1.1, "lean": 0.05, "step": 0.9, "arm": 0.8}
		"Unterstützer":
			anim_style = {"bob": 1.15, "sway": 1.0, "lean": 0.0, "step": 1.0, "arm": 1.0}
		"Kontrolleur":
			anim_style = {"bob": 0.9, "sway": 0.9, "lean": 0.03, "step": 1.0, "arm": 0.9}
		_:
			anim_style = {"bob": 1.0, "sway": 1.0, "lean": 0.0, "step": 1.0, "arm": 1.0}


func _trio_detail(id: String) -> void:
	var tk = Game.trio_of(id)
	if tk == "":
		return
	var tc: Color = Game.TRIOS[tk]["color"]
	var ring = Style.cylinder(0.78, 0.78, 0.04, tc, 0.03)
	ring.position = Vector3(0, 0.02, 0)
	add_child(ring)
	var ring2 = Style.cylinder(0.56, 0.56, 0.05, tc.darkened(0.35), 0.0)
	ring2.position = Vector3(0, 0.03, 0)
	add_child(ring2)
	for a in [arm_l, arm_r]:
		if a != null:
			var pad = Style.sphere(0.2, tc, 0.7, 0.035)
			pad.position = Vector3(0, 0.02, 0)
			pad.set_meta("trio", true)
			a.add_child(pad)


# leuchtende Teile: werden beim Treffer-Blitz nicht weiß
func _glow(_parent, node, strength: float = 0.6):
	node.material_override.set_shader_parameter("flash", strength)
	mats.erase(node.material_override)
	return node


func _build_flare(c1: Color, c2: Color) -> void:
	var dark = Color(0.12, 0.1, 0.16)
	var skin = Color(1.0, 0.82, 0.7)
	_cap(rig, 0.42, 1.1, c1, Vector3(0, 0.84, 0))
	_box(rig, Vector3(0.64, 0.16, 0.1), c2, Vector3(0, 0.62, -0.4), 0.02)
	_box(rig, Vector3(0.12, 1.0, 0.06), dark, Vector3(-0.2, 0.9, -0.42), 0.0)
	_box(rig, Vector3(0.12, 1.0, 0.06), dark, Vector3(0.2, 0.9, -0.42), 0.0)
	_glow(rig, _sph(rig, 0.11, c2, Vector3(0, 0.98, -0.42)), 0.8)
	var cape = _box(rig, Vector3(0.84, 0.95, 0.08), c1.darkened(0.3), Vector3(0, 0.95, 0.42), 0.03)
	cape.rotation_degrees = Vector3(14, 0, 0)
	for sx in [-0.24, 0.24]:
		_cyl(rig, 0.17, 0.17, 0.8, Color(0.55, 0.58, 0.68), Vector3(sx, 0.95, 0.62), 0.03)
		_cyl(rig, 0.0, 0.14, 0.24, c2, Vector3(sx, 0.4, 0.62), 0.02)
		_glow(rig, _sph(rig, 0.1, Color(1.0, 0.8, 0.3), Vector3(sx, 0.24, 0.62), 0.8), 0.9)
	var scarf = _cyl(rig, 0.34, 0.4, 0.2, c2, Vector3(0, 1.4, 0), 0.03)
	scarf.rotation_degrees = Vector3(0, 0, 0)
	var tail = _box(rig, Vector3(0.22, 0.7, 0.06), c2, Vector3(-0.3, 1.1, -0.36), 0.02)
	tail.rotation_degrees = Vector3(0, 0, -12)
	head = Node3D.new()
	head.position = Vector3(0, 1.66, 0)
	rig.add_child(head)
	_sph(head, 0.46, skin, Vector3.ZERO)
	_sph(head, 0.5, c1.darkened(0.15), Vector3(0, 0.14, 0.06), 0.75)
	_cyl(head, 0.5, 0.5, 0.12, dark, Vector3(0, 0.1, -0.02), 0.02)
	for sx in [-0.2, 0.2]:
		_sph(head, 0.17, Color(0.8, 0.95, 1.0), Vector3(sx, 0.06, -0.4), 0.9)
		_sph(head, 0.08, dark, Vector3(sx, 0.05, -0.54), 1.0)
		_sph(head, 0.035, Color(1, 1, 1), Vector3(sx + 0.03, 0.09, -0.6), 1.0)
		_cyl(head, 0.19, 0.19, 0.06, c2, Vector3(sx, 0.06, -0.4), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_smile(head, -0.22, -0.4, 0.2, Color(0.5, 0.2, 0.2), true)
	for i in 5:
		var fl = _cyl(head, 0.0, 0.1, 0.4 + 0.12 * float(i % 2), c2, Vector3((float(i) - 2.0) * 0.1, 0.54, 0.0), 0.015)
		fl.rotation_degrees = Vector3(0, 0, (float(i) - 2.0) * 16.0)
		_glow(head, fl, 0.5)
	arm_l = _arm(Vector3(-0.58, 1.1, 0), c1, dark, 0.17, 0.5)
	arm_r = _arm(Vector3(0.58, 1.1, 0), c1, dark, 0.17, 0.5)
	_cyl(arm_l, 0.16, 0.16, 0.1, c2, Vector3(0, -0.35, 0), 0.02)
	var gun = _cyl(arm_r, 0.11, 0.15, 0.62, dark, Vector3(0, -0.5, -0.4), 0.025)
	gun.rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.17, 0.17, 0.1, c2, Vector3(0, -0.5, -0.66), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_r, _sph(arm_r, 0.1, c2, Vector3(0, -0.5, -0.76)), 0.9)
	_feet(dark, Vector3(0.3, 0.24, 0.48))


func _build_brutus(c1: Color, c2: Color) -> void:
	var steel = c1.darkened(0.15)
	var dark = Color(0.08, 0.08, 0.14)
	_box(rig, Vector3(1.5, 1.3, 1.0), c1, Vector3(0, 0.98, 0), 0.05)
	_box(rig, Vector3(1.56, 0.22, 1.06), steel, Vector3(0, 0.45, 0), 0.04)
	_box(rig, Vector3(1.1, 0.16, 0.1), c2, Vector3(0, 0.62, -0.54), 0.02)
	for sx in [-0.38, 0.0, 0.38]:
		_glow(rig, _box(rig, Vector3(0.14, 0.8, 0.06), c2, Vector3(sx, 1.0, -0.52), 0.01), 0.7)
	for k in 4:
		_sph(rig, 0.05, steel.lightened(0.3), Vector3(-0.6 + 0.4 * float(k), 1.55, -0.52), 1.0)
	for sx in [-1.0, 1.0]:
		var pad = _sph(rig, 0.64, steel.lightened(0.1), Vector3(sx * 0.98, 1.62, 0), 0.7)
		_box(rig, Vector3(0.78, 0.14, 0.62), c2, Vector3(sx * 0.98, 1.62, 0.0), 0.02)
		for k in 3:
			_cyl(rig, 0.0, 0.09, 0.3, steel.lightened(0.35), Vector3(sx * (0.7 + 0.28 * float(k)), 2.02, 0.0), 0.015)
		pad.rotation_degrees = Vector3(0, 0, sx * -12.0)
	head = Node3D.new()
	head.position = Vector3(0, 1.95, -0.05)
	rig.add_child(head)
	_box(head, Vector3(0.72, 0.58, 0.64), steel.lightened(0.15), Vector3.ZERO, 0.04)
	_box(head, Vector3(0.76, 0.1, 0.66), c2, Vector3(0, 0.3, 0), 0.02)
	_box(head, Vector3(0.58, 0.2, 0.08), dark, Vector3(0, 0.02, -0.34), 0.01)
	for sx in [-0.16, 0.16]:
		_glow(head, _sph(head, 0.07, c2.lightened(0.2), Vector3(sx, 0.02, -0.4), 1.0), 0.9)
	_brow(head, -0.16, 0.16, -0.4, 0.3, -22.0, dark)
	_brow(head, 0.16, 0.16, -0.4, 0.3, 22.0, dark)
	_box(head, Vector3(0.4, 0.1, 0.05), dark, Vector3(0, -0.2, -0.34), 0.0)
	for k in 4:
		_box(head, Vector3(0.05, 0.12, 0.05), Color(0.9, 0.9, 0.95), Vector3(-0.15 + 0.1 * float(k), -0.2, -0.37), 0.0)
	arm_l = _arm(Vector3(-0.98, 1.3, 0), c1, steel, 0.32, 0.62, 0.24)
	arm_r = _arm(Vector3(0.98, 1.3, 0), c1, steel, 0.32, 0.62, 0.24)
	for a in [arm_l, arm_r]:
		_cyl(a, 0.28, 0.28, 0.14, c2, Vector3(0, -0.34, 0), 0.02)
		for k in 3:
			_box(a, Vector3(0.1, 0.1, 0.1), steel.lightened(0.3), Vector3((float(k) - 1.0) * 0.17, -0.72, -0.28), 0.01)
	_feet(steel.darkened(0.2), Vector3(0.62, 0.34, 0.72), 0.42)


func _build_vex(c1: Color, c2: Color) -> void:
	var dark = Color(0.1, 0.07, 0.18)
	_cyl(rig, 0.26, 0.42, 1.35, dark, Vector3(0, 0.78, 0), 0.04)
	_glow(rig, _box(rig, Vector3(0.1, 1.2, 0.05), c2, Vector3(0, 0.8, -0.3), 0.01), 0.9)
	_cyl(rig, 0.46, 0.46, 0.1, c2, Vector3(0, 0.52, 0), 0.02)
	for k in 3:
		var tail = _box(rig, Vector3(0.3, 0.9, 0.05), dark.lightened(0.05), Vector3(-0.3 + 0.3 * float(k), 0.4, 0.38), 0.02)
		tail.rotation_degrees = Vector3(18 + 6.0 * float(k % 2), 0, (float(k) - 1.0) * 12.0)
	var scarf = _cyl(rig, 0.3, 0.34, 0.16, c2, Vector3(0, 1.42, 0), 0.02)
	scarf.rotation_degrees = Vector3(0, 0, 0)
	var st = _box(rig, Vector3(0.18, 0.7, 0.05), c2, Vector3(0.2, 1.05, 0.3), 0.02)
	st.rotation_degrees = Vector3(15, 0, 14)
	head = Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	rig.add_child(head)
	_sph(head, 0.46, c1, Vector3.ZERO, 1.05)
	var hood = _cyl(head, 0.0, 0.52, 0.6, c1, Vector3(0, 0.38, 0.12), 0.035)
	hood.rotation_degrees = Vector3(-12, 0, 0)
	_sph(head, 0.32, Color(0.04, 0.02, 0.08), Vector3(0, -0.02, -0.2), 0.95)
	for sx in [-0.13, 0.13]:
		_glow(head, _sph(head, 0.1, c2, Vector3(sx, 0.02, -0.42), 0.7), 1.0)
		_sph(head, 0.035, Color(1, 1, 1), Vector3(sx + 0.03, 0.05, -0.5))
	_brow(head, -0.13, 0.16, -0.44, 0.22, -26.0, c2)
	_brow(head, 0.13, 0.16, -0.44, 0.22, 26.0, c2)
	var sm = _box(head, Vector3(0.22, 0.04, 0.04), c2, Vector3(0, -0.16, -0.46), 0.0)
	sm.rotation_degrees = Vector3(0, 0, 4)
	arm_l = _arm(Vector3(-0.42, 1.2, 0), dark, c1, 0.12, 0.55, 0.08)
	arm_r = _arm(Vector3(0.42, 1.2, 0), dark, c1, 0.12, 0.55, 0.08)
	for a in [arm_l, arm_r]:
		_glow(a, _box(a, Vector3(0.05, 0.05, 0.6), c2, Vector3(0, -0.55, -0.35), 0.005), 0.9)
		_box(a, Vector3(0.14, 0.14, 0.1), c2.darkened(0.2), Vector3(0, -0.34, 0), 0.01)
	var wisp = _glow(rig, _cyl(rig, 0.0, 0.14, 0.5, c2, Vector3(0, 1.1, 0.45), 0.01), 0.8)
	wisp.rotation_degrees = Vector3(70, 0, 0)
	_feet(dark, Vector3(0.24, 0.2, 0.46), 0.17)


func _build_moss(c1: Color, c2: Color) -> void:
	var leaf = c1.lightened(0.15)
	var bark = Color(0.45, 0.3, 0.18)
	_cap(rig, 0.46, 1.2, c1, Vector3(0, 0.86, 0))
	_sph(rig, 0.3, c1.darkened(0.2), Vector3(0, 0.5, 0), 0.6)
	_box(rig, Vector3(0.9, 0.1, 0.08), bark, Vector3(0, 0.7, -0.42), 0.02)
	_box(rig, Vector3(0.28, 0.34, 0.1), bark.lightened(0.1), Vector3(0, 0.66, -0.46), 0.02)
	for k in 4:
		var lf = _sph(rig, 0.2, leaf, Vector3(-0.42 + 0.28 * float(k), 0.98 - 0.12 * float(k % 2), -0.36), 0.5)
		lf.scale = Vector3(0.6, 1.0, 1.4)
	head = Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	rig.add_child(head)
	_sph(head, 0.44, c1.lightened(0.25), Vector3.ZERO, 1.05)
	_eyes(head, 0.04, -0.34, 0.16, 0.11)
	_brow(head, -0.16, 0.22, -0.4, 0.2, 14.0, Color(0.2, 0.35, 0.15))
	_brow(head, 0.16, 0.22, -0.4, 0.2, -14.0, Color(0.2, 0.35, 0.15))
	_sph(head, 0.06, Color(1.0, 0.6, 0.6), Vector3(-0.28, -0.1, -0.34), 0.6)
	_sph(head, 0.06, Color(1.0, 0.6, 0.6), Vector3(0.28, -0.1, -0.34), 0.6)
	_smile(head, -0.18, -0.38, 0.16, Color(0.3, 0.5, 0.2), false)
	for i in 5:
		var ang = (float(i) - 2.0) * 0.5
		var l = _sph(head, 0.28, leaf if i % 2 == 0 else c1, Vector3(sin(ang) * 0.42, 0.58 + (0.1 if i == 2 else 0.0), -0.02), 0.45)
		l.scale = Vector3(0.55, 1.0, 1.7)
		l.rotation_degrees = Vector3(-30, 0, -ang * 55.0)
	_glow(head, _sph(head, 0.1, c2, Vector3(0, 0.5, -0.28)), 0.9)
	for i in 3:
		var v = _cyl(rig, 0.045, 0.045, 1.05, c2.darkened(0.15), Vector3(-0.3 + float(i) * 0.3, 0.95, 0.4), 0.015)
		v.rotation_degrees = Vector3(0, 0, 18.0 - float(i) * 18.0)
		_glow(rig, _sph(rig, 0.07, c2, Vector3(-0.38 + float(i) * 0.3, 1.1, 0.44)), 0.9)
	arm_l = _arm(Vector3(-0.58, 1.1, 0), c1, leaf, 0.17, 0.5, 0.11)
	arm_r = _arm(Vector3(0.58, 1.1, 0), c1, leaf, 0.17, 0.5, 0.11)
	_cyl(arm_l, 0.14, 0.14, 0.1, bark, Vector3(0, -0.34, 0), 0.02)
	_cyl(arm_r, 0.14, 0.14, 0.1, bark, Vector3(0, -0.34, 0), 0.02)
	_glow(arm_r, _sph(arm_r, 0.14, c2, Vector3(0, -0.52, -0.3)), 0.9)
	_feet(c1.darkened(0.35), Vector3(0.32, 0.22, 0.46))


func _build_riko(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.82, 0.7)
	var dark = Color(0.08, 0.08, 0.14)
	_cap(rig, 0.34, 0.9, c1, Vector3(0, 0.78, 0))
	_box(rig, Vector3(0.66, 0.14, 0.06), c2, Vector3(0, 0.82, -0.3), 0.01)
	_box(rig, Vector3(0.14, 0.64, 0.06), c2, Vector3(0, 0.76, -0.31), 0.01)
	_box(rig, Vector3(0.5, 0.12, 0.12), dark, Vector3(0, 0.44, -0.2), 0.0)
	_box(rig, Vector3(0.12, 0.16, 0.14), Color(1.0, 0.85, 0.3), Vector3(0, 0.44, -0.26), 0.01)
	var pk = _box(rig, Vector3(0.54, 0.9, 0.12), c1.darkened(0.25), Vector3(0, 0.9, 0.34), 0.03)
	pk.rotation_degrees = Vector3(8, 0, 0)
	head = Node3D.new()
	head.position = Vector3(0, 1.5, 0)
	rig.add_child(head)
	_sph(head, 0.44, skin, Vector3.ZERO)
	_sph(head, 0.47, c1, Vector3(0, 0.12, 0.04), 0.7)
	_box(head, Vector3(0.84, 0.3, 0.16), dark, Vector3(0, 0.02, -0.38), 0.02)
	_glow(head, _box(head, Vector3(0.7, 0.18, 0.05), c2.lightened(0.1), Vector3(0, 0.02, -0.47), 0.01), 0.7)
	for sx in [-0.17, 0.17]:
		_sph(head, 0.07, Color(1, 1, 1), Vector3(sx, 0.02, -0.5), 1.0)
		_sph(head, 0.035, dark, Vector3(sx, 0.02, -0.55), 1.0)
	_box(head, Vector3(0.9, 0.08, 0.6), c2, Vector3(0, 0.3, 0), 0.02)
	_smile(head, -0.28, -0.42, 0.22, Color(0.5, 0.2, 0.2), true)
	_sph(head, 0.05, Color(1.0, 0.55, 0.55), Vector3(-0.3, -0.12, -0.38), 0.6)
	_sph(head, 0.05, Color(1.0, 0.55, 0.55), Vector3(0.3, -0.12, -0.38), 0.6)
	arm_l = _arm(Vector3(-0.46, 1.0, 0), skin, c2, 0.15, 0.42, 0.09)
	arm_r = _arm(Vector3(0.46, 1.0, 0), skin, c2, 0.15, 0.42, 0.09)
	for a in [arm_l, arm_r]:
		_cyl(a, 0.13, 0.13, 0.1, c1, Vector3(0, -0.3, 0), 0.02)
	_feet(c2, Vector3(0.4, 0.3, 0.62), 0.22)
	for ft in [foot_l, foot_r]:
		_box(ft, Vector3(0.42, 0.06, 0.64), Color(1, 1, 1), Vector3(0, -0.14, 0), 0.01)
		_box(ft, Vector3(0.3, 0.1, 0.1), dark, Vector3(0, 0.1, -0.2), 0.0)


func _build_nyx(c1: Color, c2: Color) -> void:
	var ice = Color(0.55, 0.85, 1.0)
	var dark = Color(0.04, 0.05, 0.12)
	_cyl(rig, 0.3, 0.55, 1.5, c1, Vector3(0, 0.82, 0), 0.04)
	for p in [Vector3(0, 1.1, -0.38), Vector3(-0.22, 0.78, -0.45), Vector3(0.22, 0.78, -0.45)]:
		var s1 = _box(rig, Vector3(0.2, 0.05, 0.03), c2, p, 0.005)
		var s2 = _box(rig, Vector3(0.05, 0.2, 0.03), c2, p, 0.005)
		var s3 = _box(rig, Vector3(0.12, 0.04, 0.03), ice, p + Vector3(0, 0, -0.01), 0.005)
		s3.rotation_degrees = Vector3(0, 0, 45)
		_glow(rig, s1, 0.5)
		_glow(rig, s2, 0.5)
	_cyl(rig, 0.6, 0.6, 0.08, c2, Vector3(0, 0.16, 0), 0.02)
	var cl = _box(rig, Vector3(0.9, 1.2, 0.06), c1.darkened(0.3), Vector3(0, 0.95, 0.36), 0.03)
	cl.rotation_degrees = Vector3(10, 0, 0)
	for k in 4:
		_glow(rig, _sph(rig, 0.05, ice, Vector3(-0.3 + 0.2 * float(k), 0.6 + 0.3 * float(k % 2), 0.42), 1.0), 0.9)
	head = Node3D.new()
	head.position = Vector3(0, 1.8, 0)
	rig.add_child(head)
	_sph(head, 0.46, c1.lightened(0.08), Vector3.ZERO)
	_sph(head, 0.5, dark, Vector3(0, 0.12, 0.06), 0.8)
	_box(head, Vector3(0.7, 0.24, 0.12), dark, Vector3(0, 0.0, -0.4), 0.01)
	for sx in [-0.17, 0.17]:
		_glow(head, _sph(head, 0.1, ice, Vector3(sx, 0.0, -0.46), 0.8), 1.0)
		_sph(head, 0.035, Color(1, 1, 1), Vector3(sx + 0.03, 0.03, -0.54))
	_brow(head, -0.17, 0.16, -0.48, 0.22, 12.0, c2)
	_brow(head, 0.17, 0.16, -0.48, 0.22, -12.0, c2)
	var sm = _box(head, Vector3(0.14, 0.04, 0.04), ice, Vector3(0.04, -0.2, -0.44), 0.0)
	sm.rotation_degrees = Vector3(0, 0, 10)
	_cyl(head, 0.52, 0.52, 0.06, c2, Vector3(0, 0.24, 0), 0.015)
	for sx in [-1.0, 1.0]:
		var ring = _cyl(rig, 0.26, 0.26, 0.1, c2, Vector3(sx * 0.46, 1.4, 0), 0.02)
		ring.rotation_degrees = Vector3(0, 0, 90)
	arm_l = _arm(Vector3(-0.46, 1.25, 0), c1, c2, 0.14, 0.55, 0.1)
	arm_r = _arm(Vector3(0.46, 1.25, 0), c1, c2, 0.14, 0.55, 0.1)
	var rifle = _cyl(arm_r, 0.07, 0.09, 1.2, Color(0.55, 0.6, 0.72), Vector3(0, -0.55, -0.5), 0.02)
	rifle.rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.1, 0.1, 0.14, c2, Vector3(0, -0.55, -0.2), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_r, _sph(arm_r, 0.08, ice, Vector3(0, -0.55, -1.12)), 1.0)
	_feet(Color(0.08, 0.1, 0.25), Vector3(0.26, 0.2, 0.44), 0.18)


func _build_pip(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.93, 0.8)
	var dark = Color(0.2, 0.14, 0.12)
	_cap(rig, 0.34, 0.9, skin, Vector3(0, 0.6, 0))
	_box(rig, Vector3(0.52, 0.12, 0.1), c1.darkened(0.25), Vector3(0, 0.5, -0.31), 0.01)
	for sx in [-0.14, 0.14]:
		_box(rig, Vector3(0.1, 0.5, 0.06), c1, Vector3(sx, 0.78, -0.31), 0.01)
	_sph(rig, 0.1, c2, Vector3(0, 0.96, -0.32), 1.0)
	_sph(rig, 0.24, c1.darkened(0.2), Vector3(0, 0.55, 0.36), 0.8)
	head = Node3D.new()
	head.position = Vector3(0, 1.32, 0)
	rig.add_child(head)
	_sph(head, 0.42, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.3, 0.16, 0.12)
	_brow(head, -0.16, 0.18, -0.38, 0.2, 14.0, dark)
	_brow(head, 0.16, 0.18, -0.38, 0.2, -14.0, dark)
	_sph(head, 0.06, Color(1.0, 0.6, 0.6), Vector3(-0.29, -0.14, -0.3), 0.6)
	_sph(head, 0.06, Color(1.0, 0.6, 0.6), Vector3(0.29, -0.14, -0.3), 0.6)
	_smile(head, -0.2, -0.37, 0.15, dark, false)
	for k in 4:
		_sph(head, 0.025, Color(0.8, 0.5, 0.4), Vector3(-0.1 + 0.07 * float(k), -0.07, -0.4), 1.0)
	_sph(head, 0.8, c1, Vector3(0, 0.52, 0.02), 0.55)
	_cyl(head, 0.5, 0.5, 0.08, c1.darkened(0.3), Vector3(0, 0.3, 0.0), 0.02)
	for dp in [Vector3(-0.35, 0.84, -0.25), Vector3(0.3, 0.9, -0.18), Vector3(0.0, 0.98, 0.2), Vector3(-0.5, 0.64, 0.2), Vector3(0.52, 0.64, 0.1)]:
		var d = _sph(head, 0.13, Color(1, 1, 1), dp, 0.6)
		d.scale = Vector3(1.0, 0.5, 1.0)
	arm_l = _arm(Vector3(-0.44, 0.9, 0), skin, c2, 0.13, 0.36, 0.09)
	arm_r = _arm(Vector3(0.44, 0.9, 0), skin, c2, 0.13, 0.36, 0.09)
	var tube = _cyl(arm_r, 0.07, 0.1, 0.5, c1.darkened(0.3), Vector3(0, -0.38, -0.32), 0.02)
	tube.rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.12, 0.12, 0.08, c2, Vector3(0, -0.38, -0.1), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_r, _sph(arm_r, 0.09, c2, Vector3(0, -0.38, -0.6)), 0.9)
	_feet(Color(0.5, 0.32, 0.22), Vector3(0.26, 0.22, 0.4), 0.2)


func _build_tika(c1: Color, c2: Color) -> void:
	var dark = Color(0.16, 0.2, 0.3)
	_cap(rig, 0.38, 1.0, c1, Vector3(0, 0.78, 0))
	for i in 3:
		_box(rig, Vector3(0.5 - float(i) * 0.06, 0.07, 0.08), dark, Vector3(0, 0.55 + float(i) * 0.2, -0.36), 0.01)
	_cyl(rig, 0.4, 0.4, 0.1, c2, Vector3(0, 0.46, 0), 0.02)
	_box(rig, Vector3(0.3, 0.3, 0.06), c2, Vector3(0.0, 0.44, -0.4), 0.02)
	var tail = _cap(rig, 0.1, 1.0, c1, Vector3(0.0, 0.6, 0.45))
	tail.rotation_degrees = Vector3(-62, 0, 0)
	for k in 3:
		_cyl(rig, 0.11, 0.11, 0.07, dark, Vector3(0.0, 0.7 + 0.12 * float(k), 0.6 + 0.14 * float(k)), 0.0).rotation_degrees = Vector3(28, 0, 0)
	_sph(rig, 0.12, dark, Vector3(0.0, 1.0, 0.82))
	var scarf = _cyl(rig, 0.3, 0.36, 0.16, c2, Vector3(0, 1.3, 0), 0.02)
	scarf.rotation_degrees = Vector3(0, 0, 0)
	head = Node3D.new()
	head.position = Vector3(0, 1.55, 0)
	rig.add_child(head)
	_sph(head, 0.44, c1.lightened(0.1), Vector3.ZERO, 0.92)
	_sph(head, 0.2, Color(1, 1, 1), Vector3(0, -0.14, -0.3), 0.7)
	_sph(head, 0.07, c2, Vector3(0, -0.06, -0.47), 0.7)
	for sx in [-0.17, 0.17]:
		_sph(head, 0.11, Color(0.8, 1.0, 0.6), Vector3(sx, 0.06, -0.33), 1.0)
		_sph(head, 0.045, Color(0.05, 0.05, 0.1), Vector3(sx, 0.06, -0.42), 1.0).scale = Vector3(0.5, 1.0, 1.0)
		_sph(head, 0.03, Color(1, 1, 1), Vector3(sx + 0.03, 0.1, -0.43), 1.0)
	_brow(head, -0.17, 0.22, -0.4, 0.2, -18.0, dark)
	_brow(head, 0.17, 0.22, -0.4, 0.2, 18.0, dark)
	_smile(head, -0.24, -0.38, 0.14, dark, true)
	for sx in [-1.0, 1.0]:
		var ear = _cyl(head, 0.0, 0.17, 0.34, c1, Vector3(sx * 0.27, 0.42, 0.0), 0.02)
		ear.rotation_degrees = Vector3(0, 0, -sx * 14.0)
		var ie = _cyl(head, 0.0, 0.09, 0.2, c2, Vector3(sx * 0.27, 0.4, -0.06), 0.0)
		ie.rotation_degrees = Vector3(0, 0, -sx * 14.0)
		for k in 3:
			_box(head, Vector3(0.12, 0.02, 0.02), dark, Vector3(sx * 0.4, -0.08 + float(k) * 0.07, -0.3), 0.0)
	arm_l = _arm(Vector3(-0.5, 1.12, 0), c1, Color(1, 1, 1), 0.16, 0.46, 0.1)
	arm_r = _arm(Vector3(0.5, 1.12, 0), c1, Color(1, 1, 1), 0.16, 0.46, 0.1)
	for a in [arm_l, arm_r]:
		_cyl(a, 0.13, 0.13, 0.1, c2, Vector3(0, -0.34, 0), 0.02)
		for k in 3:
			var cl = _cyl(a, 0.0, 0.04, 0.24, Color(1.0, 0.98, 0.9), Vector3((float(k) - 1.0) * 0.07, -0.55, -0.16), 0.0)
			cl.rotation_degrees = Vector3(-80, 0, 0)
	_feet(dark, Vector3(0.28, 0.22, 0.46), 0.2)


func _build_bruno(c1: Color, c2: Color) -> void:
	var belly = c1.lightened(0.35)
	var dark = Color(0.18, 0.1, 0.08)
	_sph(rig, 0.66, c1, Vector3(0, 0.95, 0), 1.1)
	_sph(rig, 0.42, belly, Vector3(0, 0.88, -0.38), 1.1)
	_cyl(rig, 0.66, 0.66, 0.12, c2, Vector3(0, 0.55, 0), 0.02)
	_box(rig, Vector3(0.2, 0.2, 0.06), Color(1.0, 0.85, 0.3), Vector3(0, 0.55, -0.66), 0.01)
	for sx in [-0.26, 0.26]:
		var st = _box(rig, Vector3(0.1, 0.9, 0.06), c2, Vector3(sx, 1.2, -0.58), 0.01)
		st.rotation_degrees = Vector3(0, 0, sx * -30.0)
	head = Node3D.new()
	head.position = Vector3(0, 1.82, 0)
	rig.add_child(head)
	_sph(head, 0.5, c1, Vector3.ZERO, 0.92)
	_sph(head, 0.24, belly, Vector3(0, -0.1, -0.36), 0.75)
	_sph(head, 0.09, dark, Vector3(0, -0.04, -0.58), 0.8)
	_eyes(head, 0.1, -0.38, 0.2, 0.1)
	_brow(head, -0.2, 0.26, -0.44, 0.24, -20.0, dark)
	_brow(head, 0.2, 0.26, -0.44, 0.24, 20.0, dark)
	_smile(head, -0.2, -0.52, 0.16, dark, false)
	for sx in [-1.0, 1.0]:
		_sph(head, 0.17, c1.darkened(0.1), Vector3(sx * 0.38, 0.38, 0.0))
		_sph(head, 0.09, belly, Vector3(sx * 0.38, 0.38, -0.08), 0.8)
	arm_l = _arm(Vector3(-0.72, 1.28, 0), c1, c1, 0.22, 0.46, 0.2)
	arm_r = _arm(Vector3(0.72, 1.28, 0), c1, c1, 0.2, 0.46, 0.18)
	_cyl(arm_r, 0.22, 0.22, 0.14, c2, Vector3(0, -0.3, 0), 0.02)
	for k in 3:
		_cyl(arm_r, 0.0, 0.05, 0.16, Color(1.0, 0.98, 0.9), Vector3((float(k) - 1.0) * 0.1, -0.62, -0.2), 0.0).rotation_degrees = Vector3(-80, 0, 0)
	var shield = _cyl(arm_l, 0.52, 0.52, 0.12, c2, Vector3(-0.1, -0.5, -0.4), 0.03)
	shield.rotation_degrees = Vector3(90, 0, 0)
	var rim = _cyl(arm_l, 0.6, 0.6, 0.08, Color(1.0, 0.85, 0.3), Vector3(-0.1, -0.5, -0.36), 0.02)
	rim.rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_l, _cyl(arm_l, 0.2, 0.2, 0.14, Color(0.8, 1.0, 1.0), Vector3(-0.1, -0.5, -0.46), 0.0), 0.8).rotation_degrees = Vector3(90, 0, 0)
	_feet(c1.darkened(0.3), Vector3(0.38, 0.26, 0.5), 0.3)


func _build_gus(c1: Color, c2: Color) -> void:
	var coat = c1
	var skin = Color(1.0, 0.82, 0.68)
	var dark = Color(0.12, 0.12, 0.2)
	_cap(rig, 0.46, 1.1, coat, Vector3(0, 0.85, 0))
	_box(rig, Vector3(0.92, 0.12, 0.1), Color(0.2, 0.12, 0.1), Vector3(0, 0.72, -0.42), 0.01)
	_box(rig, Vector3(0.18, 0.14, 0.06), Color(1.0, 0.85, 0.3), Vector3(0, 0.72, -0.48), 0.01)
	for i in 3:
		_glow(rig, _sph(rig, 0.06, Color(1.0, 0.85, 0.3), Vector3(0, 1.05 + float(i) * 0.14, -0.43)), 0.6)
	for sx in [-1.0, 1.0]:
		var lap = _box(rig, Vector3(0.3, 0.5, 0.06), coat.darkened(0.2), Vector3(sx * 0.22, 1.2, -0.42), 0.02)
		lap.rotation_degrees = Vector3(0, 0, sx * -18.0)
	_cyl(rig, 0.5, 0.52, 0.14, c2, Vector3(0, 0.3, 0), 0.02)
	head = Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	rig.add_child(head)
	_sph(head, 0.42, skin, Vector3.ZERO)
	_sph(head, 0.4, Color(0.96, 0.94, 0.88), Vector3(0, -0.22, -0.12), 0.85)
	_eyes(head, 0.08, -0.33, 0.16, 0.1)
	_brow(head, -0.16, 0.24, -0.4, 0.22, -10.0, Color(0.7, 0.68, 0.62))
	_brow(head, 0.16, 0.24, -0.4, 0.22, 10.0, Color(0.7, 0.68, 0.62))
	_sph(head, 0.11, Color(0.96, 0.94, 0.88), Vector3(-0.16, -0.06, -0.46), 0.7)
	_sph(head, 0.11, Color(0.96, 0.94, 0.88), Vector3(0.16, -0.06, -0.46), 0.7)
	_smile(head, -0.22, -0.46, 0.14, Color(0.5, 0.3, 0.2), false)
	_cyl(head, 0.56, 0.56, 0.06, dark, Vector3(0, 0.3, 0), 0.02)
	_cyl(head, 0.3, 0.38, 0.4, dark, Vector3(0, 0.52, 0), 0.025)
	_box(head, Vector3(0.78, 0.07, 0.04), c2, Vector3(0, 0.36, -0.38), 0.0)
	arm_l = _arm(Vector3(-0.56, 1.15, 0), coat, skin, 0.16, 0.46, 0.12)
	arm_r = _arm(Vector3(0.56, 1.15, 0), coat, skin, 0.16, 0.46, 0.12)
	_cyl(arm_l, 0.15, 0.15, 0.1, c2, Vector3(0, -0.34, 0), 0.02)
	_cyl(arm_r, 0.15, 0.15, 0.1, c2, Vector3(0, -0.34, 0), 0.02)
	var cannon = _cyl(arm_r, 0.16, 0.22, 0.8, Color(0.25, 0.27, 0.32), Vector3(0, -0.46, -0.5), 0.03)
	cannon.rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.24, 0.24, 0.1, c2, Vector3(0, -0.46, -0.88), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.2, 0.2, 0.06, Color(0.08, 0.08, 0.12), Vector3(0, -0.46, -0.93), 0.0).rotation_degrees = Vector3(90, 0, 0)
	_feet(Color(0.2, 0.12, 0.1), Vector3(0.32, 0.3, 0.46), 0.22)


func _build_lumi(c1: Color, c2: Color) -> void:
	var dark = Color(0.2, 0.2, 0.3)
	var skin = Color(1.0, 0.92, 0.78)
	_cap(rig, 0.3, 0.9, c1, Vector3(0, 0.9, 0))
	var glowb = _sph(rig, 0.34, c2, Vector3(0, 0.78, 0.38), 1.2)
	_glow(rig, glowb, 0.85)
	for i in 2:
		_box(rig, Vector3(0.5, 0.07, 0.06), dark, Vector3(0, 0.95 + float(i) * 0.2, -0.28), 0.01)
	_cyl(rig, 0.3, 0.46, 0.5, c1.lightened(0.1), Vector3(0, 0.4, 0), 0.03)
	_cyl(rig, 0.47, 0.47, 0.08, c2, Vector3(0, 0.2, 0), 0.02)
	for k in 4:
		_glow(rig, _sph(rig, 0.045, Color(1.0, 0.95, 0.5), Vector3(-0.3 + 0.2 * float(k), 0.42, -0.44), 1.0), 0.9)
	head = Node3D.new()
	head.position = Vector3(0, 1.6, 0)
	rig.add_child(head)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_sph(head, 0.43, dark, Vector3(0, 0.14, 0.06), 0.65)
	_eyes(head, 0.0, -0.31, 0.15, 0.12)
	_brow(head, -0.15, 0.2, -0.36, 0.18, 12.0, dark)
	_brow(head, 0.15, 0.2, -0.36, 0.18, -12.0, dark)
	_sph(head, 0.05, Color(1.0, 0.6, 0.6), Vector3(-0.27, -0.12, -0.28), 0.6)
	_sph(head, 0.05, Color(1.0, 0.6, 0.6), Vector3(0.27, -0.12, -0.28), 0.6)
	_smile(head, -0.18, -0.35, 0.13, Color(0.5, 0.25, 0.2), false)
	for sx in [-1.0, 1.0]:
		var an = _cyl(head, 0.025, 0.025, 0.55, dark, Vector3(sx * 0.18, 0.56, -0.05), 0.0)
		an.rotation_degrees = Vector3(0, 0, -sx * 22.0)
		_glow(head, _sph(head, 0.09, c2, Vector3(sx * 0.3, 0.84, -0.05)), 1.0)
		var wing = _sph(rig, 0.5, Color(0.8, 0.98, 1.0), Vector3(sx * 0.46, 1.25, 0.42), 0.12)
		wing.scale = Vector3(1.0, 0.1, 2.0)
		wing.rotation_degrees = Vector3(0, -sx * 24.0, sx * 20.0)
		_glow(rig, wing, 0.5)
	arm_l = _arm(Vector3(-0.42, 1.12, 0), c1, skin, 0.13, 0.4, 0.08)
	arm_r = _arm(Vector3(0.42, 1.12, 0), c1, skin, 0.13, 0.4, 0.08)
	_cyl(arm_l, 0.12, 0.12, 0.08, c2, Vector3(0, -0.3, 0), 0.02)
	_cyl(arm_r, 0.12, 0.12, 0.08, c2, Vector3(0, -0.3, 0), 0.02)
	_glow(arm_r, _sph(arm_r, 0.18, c2, Vector3(0, -0.4, -0.16)), 0.95)
	_feet(dark, Vector3(0.24, 0.18, 0.38), 0.17)


func _build_kaz(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.84, 0.7)
	var dark = Color(0.14, 0.1, 0.18)
	_cap(rig, 0.4, 1.05, c1, Vector3(0, 0.82, 0))
	_box(rig, Vector3(0.84, 0.14, 0.1), dark, Vector3(0, 0.72, -0.34), 0.01)
	_box(rig, Vector3(0.2, 0.7, 0.06), c2, Vector3(0, 1.0, -0.4), 0.01)
	var sword = _box(rig, Vector3(0.08, 1.3, 0.08), Color(0.8, 0.85, 0.95), Vector3(0.26, 1.2, 0.42), 0.01)
	sword.rotation_degrees = Vector3(0, 0, -28)
	_box(rig, Vector3(0.18, 0.1, 0.12), Color(1.0, 0.85, 0.3), Vector3(0.0, 0.7, 0.42), 0.01)
	head = Node3D.new()
	head.position = Vector3(0, 1.64, 0)
	rig.add_child(head)
	_sph(head, 0.42, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.32, 0.16, 0.085)
	_sph(head, 0.44, dark, Vector3(0, 0.16, 0.08), 0.6)
	var hat = _cyl(head, 0.06, 0.95, 0.34, Color(0.96, 0.88, 0.6), Vector3(0, 0.52, 0), 0.03)
	_cyl(head, 0.12, 0.12, 0.1, c1.darkened(0.1), Vector3(0, 0.72, 0), 0.01)
	hat.position.y = 0.5
	arm_l = _arm(Vector3(-0.52, 1.1, 0), c1, skin, 0.14, 0.46, 0.1)
	arm_r = _arm(Vector3(0.52, 1.1, 0), c1, skin, 0.14, 0.46, 0.1)
	_box(arm_r, Vector3(0.9, 0.08, 0.1), dark, Vector3(0, -0.46, -0.36), 0.02)
	var arrow = _cyl(arm_r, 0.03, 0.03, 0.7, c2, Vector3(0, -0.46, -0.5), 0.0)
	arrow.rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_r, _sph(arm_r, 0.07, c2.lightened(0.3), Vector3(0, -0.46, -0.86)), 0.9)
	_feet(dark, Vector3(0.28, 0.2, 0.44), 0.2)



func _build_marlo(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.75, 0.6)
	_cap(rig, 0.46, 1.1, c1, Vector3(0, 0.8, 0))
	_box(rig, Vector3(0.9, 0.12, 0.1), Color(0.2, 0.2, 0.25), Vector3(0, 0.62, -0.42), 0.01)
	for bx in [-0.2, 0.0, 0.2]:
		_sph(rig, 0.05, Color(0.95, 0.9, 0.6), Vector3(bx, 0.95, -0.44), 0.8)
	head = Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	rig.add_child(head)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.3, 0.15, 0.085)
	_box(head, Vector3(0.5, 0.1, 0.1), Color(0.35, 0.25, 0.2), Vector3(0, -0.2, -0.33), 0.01)
	_cyl(head, 0.38, 0.44, 0.22, c2, Vector3(0, 0.34, 0), 0.03)
	_cyl(head, 0.5, 0.5, 0.05, c2.darkened(0.2), Vector3(0, 0.22, -0.18), 0.02)
	_sph(head, 0.09, Color(0.95, 0.9, 0.3), Vector3(0, 0.45, -0.1), 0.6)
	arm_l = _arm(Vector3(-0.54, 1.12, 0), c1, skin, 0.14, 0.46, 0.11)
	arm_r = _arm(Vector3(0.54, 1.12, 0), c1, skin, 0.14, 0.46, 0.11)
	var rope = _cyl(arm_l, 0.04, 0.04, 0.5, Color(0.7, 0.55, 0.3), Vector3(0, -0.5, -0.1), 0.01)
	rope.rotation_degrees = Vector3(0, 0, 90)
	var shaft = _cyl(arm_r, 0.05, 0.05, 0.9, Color(0.4, 0.3, 0.25), Vector3(0, -0.46, -0.4), 0.02)
	shaft.rotation_degrees = Vector3(90, 0, 0)
	var hook = _cyl(arm_r, 0.1, 0.1, 0.06, Color(0.82, 0.84, 0.9), Vector3(0, -0.46, -0.9), 0.02)
	hook.rotation_degrees = Vector3(90, 0, 0)
	_box(arm_r, Vector3(0.05, 0.3, 0.05), Color(0.82, 0.84, 0.9), Vector3(0.1, -0.34, -0.9), 0.01)
	_feet(Color(0.15, 0.2, 0.3), Vector3(0.3, 0.22, 0.46), 0.22)


func _build_sumi(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.86, 0.72)
	_cap(rig, 0.34, 1.0, c1, Vector3(0, 0.78, 0))
	_box(rig, Vector3(0.7, 0.1, 0.1), c2, Vector3(0, 0.66, -0.3), 0.01)
	var tail = _box(rig, Vector3(0.14, 0.7, 0.05), c2, Vector3(0.3, 0.9, 0.34), 0.01)
	tail.rotation_degrees = Vector3(20, 0, -18)
	head = Node3D.new()
	head.position = Vector3(0, 1.56, 0)
	rig.add_child(head)
	_sph(head, 0.4, c1, Vector3.ZERO)
	_box(head, Vector3(0.62, 0.2, 0.06), skin, Vector3(0, -0.02, -0.34), 0.0)
	_eyes(head, -0.02, -0.38, 0.14, 0.07)
	_box(head, Vector3(0.84, 0.1, 0.86), c2, Vector3(0, 0.14, 0.0), 0.02)
	_box(head, Vector3(0.1, 0.3, 0.08), c2, Vector3(0.4, 0.1, 0.34), 0.0)
	arm_l = _arm(Vector3(-0.44, 1.05, 0), c1, skin, 0.12, 0.44, 0.09)
	arm_r = _arm(Vector3(0.44, 1.05, 0), c1, skin, 0.12, 0.44, 0.09)
	for sx in [-0.1, 0.0, 0.1]:
		var st = _box(arm_r, Vector3(0.04, 0.04, 0.4), Color(0.85, 0.85, 0.95), Vector3(sx, -0.44, -0.3), 0.0)
		st.rotation_degrees = Vector3(0, sx * 120.0, 0)
	_feet(Color(0.1, 0.1, 0.16), Vector3(0.24, 0.2, 0.4), 0.18)


func _head(y: float) -> Node3D:
	head = Node3D.new()
	head.position = Vector3(0, y, 0)
	rig.add_child(head)
	return head


func _build_rivet(c1: Color, c2: Color) -> void:
	var skin = Color(0.9, 0.68, 0.52)
	_cap(rig, 0.52, 1.1, c1, Vector3(0, 0.78, 0))
	_box(rig, Vector3(1.0, 0.14, 0.16), Color(0.3, 0.25, 0.2), Vector3(0, 0.62, -0.46), 0.01)
	for sx in [-0.3, 0.3]:
		_box(rig, Vector3(0.18, 0.5, 0.1), c2, Vector3(sx, 0.95, -0.5), 0.01)
	_head(1.6)
	_sph(head, 0.42, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.33, 0.15, 0.085)
	_box(head, Vector3(0.5, 0.12, 0.1), Color(0.35, 0.22, 0.15), Vector3(0, -0.18, -0.35), 0.01)
	_cyl(head, 0.46, 0.46, 0.16, Color(0.5, 0.52, 0.6), Vector3(0, 0.4, -0.05), 0.03)
	var mask = _box(head, Vector3(0.62, 0.34, 0.1), Color(0.35, 0.38, 0.45), Vector3(0, 0.48, -0.3), 0.02)
	mask.rotation_degrees = Vector3(-50, 0, 0)
	arm_l = _arm(Vector3(-0.6, 1.1, 0), c1, skin, 0.15, 0.46, 0.14)
	arm_r = _arm(Vector3(0.6, 1.1, 0), c1, skin, 0.15, 0.46, 0.14)
	for k in 3:
		_cyl(arm_r, 0.07, 0.07, 0.5, Color(0.8, 0.2, 0.2), Vector3((float(k) - 1.0) * 0.12, -0.5, -0.2), 0.02)
	_cyl(arm_r, 0.02, 0.02, 0.3, Color(0.95, 0.85, 0.4), Vector3(0, -0.8, -0.2), 0.0)
	_feet(Color(0.25, 0.2, 0.18), Vector3(0.34, 0.24, 0.5), 0.26)


func _build_pogo(c1: Color, c2: Color) -> void:
	_sph(rig, 0.5, c1, Vector3(0, 0.95, 0), 0.9)
	_sph(rig, 0.34, Color(0.85, 1.0, 0.7), Vector3(0, 0.88, -0.3), 0.8)
	for sx in [-1.0, 1.0]:
		for k in 4:
			var ring = _cyl(rig, 0.16, 0.16, 0.06, c2, Vector3(sx * 0.24, 0.1 + float(k) * 0.12, 0.0), 0.01)
	_head(1.62)
	_sph(head, 0.4, c1, Vector3.ZERO, 0.85)
	for sx in [-1.0, 1.0]:
		_sph(head, 0.2, Color(1, 1, 1), Vector3(sx * 0.22, 0.28, -0.12))
		_sph(head, 0.1, Color(0.08, 0.05, 0.14), Vector3(sx * 0.22, 0.28, -0.3))
	_box(head, Vector3(0.5, 0.06, 0.06), Color(0.15, 0.3, 0.15), Vector3(0, -0.12, -0.34), 0.0)
	var an = _cyl(head, 0.03, 0.03, 0.5, Color(0.85, 0.85, 0.9), Vector3(0, 0.55, 0.0), 0.0)
	_sph(head, 0.1, c2, Vector3(0, 0.85, 0))
	arm_l = _arm(Vector3(-0.5, 1.05, 0), c1, c2, 0.14, 0.4, 0.1)
	arm_r = _arm(Vector3(0.5, 1.05, 0), c1, c2, 0.14, 0.4, 0.1)
	_feet(c2, Vector3(0.3, 0.14, 0.44), 0.24)


func _build_torque(c1: Color, c2: Color) -> void:
	_box(rig, Vector3(0.9, 0.9, 0.7), c1, Vector3(0, 0.85, 0), 0.05)
	_box(rig, Vector3(0.6, 0.3, 0.1), Color(0.2, 0.25, 0.3), Vector3(0, 0.9, -0.38), 0.01)
	for k in 3:
		_sph(rig, 0.06, c2 if k != 1 else Color(1, 0.4, 0.4), Vector3(-0.15 + float(k) * 0.15, 0.9, -0.43), 0.9)
	_head(1.62)
	_box(head, Vector3(0.78, 0.6, 0.66), c1.lightened(0.1), Vector3.ZERO, 0.05)
	for sx in [-1.0, 1.0]:
		_sph(head, 0.16, c2, Vector3(sx * 0.2, 0.04, -0.34), 1.0)
		_sph(head, 0.07, Color(0.05, 0.1, 0.15), Vector3(sx * 0.2, 0.04, -0.48), 1.0)
	_box(head, Vector3(0.3, 0.05, 0.05), Color(0.15, 0.2, 0.25), Vector3(0, -0.2, -0.35), 0.0)
	_cyl(head, 0.03, 0.03, 0.4, Color(0.8, 0.8, 0.85), Vector3(0.2, 0.5, 0), 0.0)
	_sph(head, 0.1, Color(1, 0.9, 0.3), Vector3(0.2, 0.74, 0))
	arm_l = _arm(Vector3(-0.58, 1.05, 0), c1, c2, 0.13, 0.4, 0.1)
	arm_r = _arm(Vector3(0.58, 1.05, 0), c1, c2, 0.13, 0.4, 0.1)
	var wr = _box(arm_r, Vector3(0.1, 0.1, 0.7), Color(0.85, 0.87, 0.95), Vector3(0, -0.5, -0.35), 0.02)
	_cyl(arm_r, 0.18, 0.18, 0.08, c2, Vector3(0, -0.5, -0.78), 0.02)
	var wh = _cyl(rig, 0.3, 0.3, 0.2, Color(0.2, 0.22, 0.28), Vector3(-0.28, 0.22, 0), 0.03)
	wh.rotation_degrees = Vector3(0, 0, 90)
	var wh2 = _cyl(rig, 0.3, 0.3, 0.2, Color(0.2, 0.22, 0.28), Vector3(0.28, 0.22, 0), 0.03)
	wh2.rotation_degrees = Vector3(0, 0, 90)
	foot_l = Node3D.new()
	foot_r = Node3D.new()
	foot_l.position = Vector3(-0.28, 0.2, 0)
	foot_r.position = Vector3(0.28, 0.2, 0)
	rig.add_child(foot_l)
	rig.add_child(foot_r)
	foot_by = 0.2


func _build_morrow(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.82, 0.7)
	_cap(rig, 0.4, 1.1, c1, Vector3(0, 0.78, 0))
	var cape = _box(rig, Vector3(0.95, 1.15, 0.08), c1.darkened(0.25), Vector3(0, 0.85, 0.44), 0.03)
	cape.rotation_degrees = Vector3(-8, 0, 0)
	_box(rig, Vector3(0.3, 0.4, 0.06), c2, Vector3(0, 0.95, -0.4), 0.0)
	_head(1.58)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_box(head, Vector3(0.74, 0.2, 0.08), Color(0.08, 0.05, 0.12), Vector3(0, 0.0, -0.34), 0.01)
	_eyes(head, 0.0, -0.37, 0.15, 0.07)
	_cyl(head, 0.55, 0.55, 0.06, c1.darkened(0.3), Vector3(0, 0.34, 0), 0.02)
	_cyl(head, 0.36, 0.36, 0.7, c1.darkened(0.3), Vector3(0, 0.7, 0), 0.03)
	_cyl(head, 0.37, 0.37, 0.12, c2, Vector3(0, 0.45, 0), 0.0)
	arm_l = _arm(Vector3(-0.48, 1.08, 0), c1, Color(1, 1, 1), 0.13, 0.42, 0.1)
	arm_r = _arm(Vector3(0.48, 1.08, 0), c1, Color(1, 1, 1), 0.13, 0.42, 0.1)
	_box(arm_r, Vector3(0.3, 0.02, 0.42), Color(1, 1, 1), Vector3(0, -0.52, -0.25), 0.01)
	_feet(Color(0.1, 0.08, 0.14), Vector3(0.26, 0.22, 0.42), 0.2)


func _build_klink(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.8, 0.68)
	_cap(rig, 0.46, 1.15, c1, Vector3(0, 0.8, 0))
	_cyl(rig, 0.6, 0.4, 0.2, c2, Vector3(0, 1.38, 0), 0.02)
	for k in 3:
		_sph(rig, 0.07, c2, Vector3(0, 0.6 + float(k) * 0.22, -0.43), 1.0)
	_head(1.68)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, 0.0, -0.33, 0.14, 0.08)
	_box(head, Vector3(0.45, 0.04, 0.05), Color(0.3, 0.15, 0.15), Vector3(0, -0.18, -0.36), 0.0)
	_cyl(head, 0.3, 0.42, 0.2, c1.darkened(0.2), Vector3(0, 0.34, 0), 0.03)
	var pl = _cap(head, 0.06, 0.8, c2, Vector3(0.1, 0.62, 0.15))
	pl.rotation_degrees = Vector3(0, 0, -30)
	arm_l = _arm(Vector3(-0.54, 1.12, 0), c1, Color(1, 1, 1), 0.14, 0.44, 0.12)
	arm_r = _arm(Vector3(0.54, 1.12, 0), c1, Color(1, 1, 1), 0.14, 0.44, 0.12)
	_box(arm_r, Vector3(0.05, 0.05, 1.1), Color(0.85, 0.88, 0.95), Vector3(0, -0.52, -0.6), 0.02)
	_box(arm_r, Vector3(0.3, 0.05, 0.08), c2, Vector3(0, -0.52, -0.12), 0.01)
	_feet(Color(0.2, 0.12, 0.12), Vector3(0.3, 0.26, 0.5), 0.24)


func _build_velvet(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.85, 0.75)
	_cap(rig, 0.36, 1.0, c1, Vector3(0, 0.78, 0))
	var sk = _cyl(rig, 0.36, 0.7, 0.55, c1, Vector3(0, 0.4, 0), 0.03)
	for k in 3:
		var rb = _box(rig, Vector3(0.14, 0.04, 0.9), c2, Vector3(0.4, 0.85 - float(k) * 0.12, 0.4 + float(k) * 0.3), 0.0)
		rb.rotation_degrees = Vector3(0, 20.0 * float(k), 0)
	_head(1.55)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, 0.0, -0.33, 0.14, 0.085)
	_box(head, Vector3(0.16, 0.05, 0.05), Color(0.85, 0.25, 0.35), Vector3(0, -0.17, -0.37), 0.0)
	_sph(head, 0.5, c2.darkened(0.1), Vector3(0, 0.12, 0.2), 0.85)
	for sx in [-1.0, 1.0]:
		_sph(head, 0.2, c2, Vector3(sx * 0.4, 0.2, 0.0))
	_sph(head, 0.1, Color(1, 0.9, 0.3), Vector3(0.3, 0.45, -0.15))
	arm_l = _arm(Vector3(-0.46, 1.08, 0), skin, skin, 0.12, 0.44, 0.08)
	arm_r = _arm(Vector3(0.46, 1.08, 0), skin, skin, 0.12, 0.44, 0.08)
	_cyl(arm_r, 0.04, 0.04, 0.8, c2, Vector3(0, -0.55, -0.3), 0.01).rotation_degrees = Vector3(90, 0, 0)
	_feet(c2, Vector3(0.24, 0.2, 0.4), 0.18)


func _build_skiff(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.78, 0.62)
	_cap(rig, 0.4, 1.05, c1, Vector3(0, 0.78, 0))
	for sx in [-1.0, 1.0]:
		var wing = _box(rig, Vector3(0.9, 0.06, 0.5), c2, Vector3(sx * 0.7, 0.95, 0.4), 0.02)
		wing.rotation_degrees = Vector3(0, sx * 20.0, sx * -12.0)
	_box(rig, Vector3(0.5, 0.6, 0.22), Color(0.55, 0.35, 0.2), Vector3(0, 0.95, 0.4), 0.03)
	_head(1.6)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.33, 0.14, 0.07)
	_cyl(head, 0.43, 0.43, 0.2, Color(0.45, 0.28, 0.15), Vector3(0, 0.24, 0), 0.03)
	for sx in [-1.0, 1.0]:
		var gl = _cyl(head, 0.17, 0.17, 0.08, Color(0.6, 0.9, 1.0), Vector3(sx * 0.17, 0.3, -0.36), 0.02)
		gl.rotation_degrees = Vector3(90, 0, 0)
	_box(head, Vector3(0.5, 0.1, 0.06), c2, Vector3(0, -0.25, -0.34), 0.0)
	arm_l = _arm(Vector3(-0.5, 1.08, 0), c1, skin, 0.13, 0.44, 0.1)
	arm_r = _arm(Vector3(0.5, 1.08, 0), c1, skin, 0.13, 0.44, 0.1)
	for sgn in [-1.0, 1.0]:
		var bw = _box(arm_r, Vector3(0.08, 0.04, 0.5), c2, Vector3(sgn * 0.14, -0.55, -0.15), 0.01)
		bw.rotation_degrees = Vector3(0, sgn * 30.0, 0)
	_feet(Color(0.3, 0.2, 0.12), Vector3(0.28, 0.24, 0.46), 0.22)


func _build_mica(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.82, 0.7)
	_cap(rig, 0.4, 1.05, c1, Vector3(0, 0.78, 0))
	var cl = _cyl(rig, 0.3, 0.62, 0.85, c1.lightened(0.1), Vector3(0, 0.9, 0.12), 0.03)
	for k in 3:
		_sph(rig, 0.14, Color(1, 1, 1), Vector3(-0.3 + float(k) * 0.3, 0.45, 0.22 + 0.1 * float(k % 2)), 0.8)
	_head(1.62)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.33, 0.14, 0.085)
	var hood = _sph(head, 0.52, c1.lightened(0.15), Vector3(0, 0.08, 0.1), 0.85)
	_cyl(head, 0.16, 0.16, 0.06, Color(0.9, 0.95, 1.0), Vector3(0.18, -0.02, -0.4), 0.02).rotation_degrees = Vector3(90, 0, 0)
	arm_l = _arm(Vector3(-0.5, 1.1, 0), c1, skin, 0.13, 0.44, 0.1)
	arm_r = _arm(Vector3(0.5, 1.1, 0), c1, skin, 0.13, 0.44, 0.1)
	_box(arm_r, Vector3(0.08, 0.1, 1.3), Color(0.3, 0.32, 0.4), Vector3(0, -0.5, -0.55), 0.02)
	_cyl(arm_r, 0.1, 0.1, 0.4, c2, Vector3(0, -0.4, -0.5), 0.02).rotation_degrees = Vector3(90, 0, 0)
	_feet(Color(0.25, 0.27, 0.35), Vector3(0.26, 0.22, 0.44), 0.2)
	_box(rig, Vector3(0.9, 0.08, 0.56), Color(0.45, 0.35, 0.25), Vector3(0, 0.62, 0.02), 0.02)
	_sph(rig, 0.1, c2, Vector3(0, 0.62, -0.3), 0.8)
	var sc = _box(rig, Vector3(0.18, 0.5, 0.06), c2, Vector3(0.28, 1.18, 0.42), 0.02)
	sc.rotation_degrees = Vector3(10, 0, 8)


func _build_rumble(c1: Color, c2: Color) -> void:
	var skin = Color(0.92, 0.7, 0.55)
	_sph(rig, 0.78, c1, Vector3(0, 0.9, 0), 0.95)
	_sph(rig, 0.5, c2, Vector3(0, 0.82, -0.45), 0.8)
	for sx in [-1.0, 1.0]:
		_sph(rig, 0.26, c2.darkened(0.2), Vector3(sx * 0.72, 1.3, 0.0))
	_head(1.82)
	_sph(head, 0.36, skin, Vector3.ZERO)
	_eyes(head, 0.0, -0.3, 0.13, 0.075)
	_box(head, Vector3(0.4, 0.06, 0.06), Color(0.3, 0.15, 0.12), Vector3(0, -0.15, -0.33), 0.0)
	_cyl(head, 0.3, 0.38, 0.14, c2, Vector3(0, 0.3, 0), 0.02)
	arm_l = _arm(Vector3(-0.8, 1.3, 0), c1, skin, 0.18, 0.4, 0.16)
	arm_r = _arm(Vector3(0.8, 1.3, 0), c1, skin, 0.18, 0.4, 0.16)
	_sph(arm_r, 0.34, Color(0.25, 0.1, 0.1), Vector3(0, -0.6, -0.3))
	_sph(arm_r, 0.06, Color(1, 1, 1), Vector3(0.1, -0.45, -0.58))
	_feet(Color(0.25, 0.15, 0.1), Vector3(0.4, 0.26, 0.56), 0.3)
	for kx in [-0.2, 0.0, 0.2]:
		_cyl(head, 0.0, 0.07, 0.2, c2.lightened(0.2), Vector3(kx, 0.46, 0), 0.01)
	for gx in [-0.4, 0.0, 0.4]:
		_box(rig, Vector3(0.18, 0.1, 0.06), c2.darkened(0.2), Vector3(gx, 0.55, -0.62), 0.01)


func _build_nori(c1: Color, c2: Color) -> void:
	_sph(rig, 0.62, c1, Vector3(0, 0.78, 0.05), 0.7)
	_sph(rig, 0.55, c1.darkened(0.15), Vector3(0, 0.95, 0.22), 0.55)
	for k in 3:
		_sph(rig, 0.1, c2, Vector3(-0.2 + float(k) * 0.2, 1.1, 0.3))
	_head(1.38)
	_sph(head, 0.36, c1.lightened(0.1), Vector3.ZERO, 0.8)
	for sx in [-1.0, 1.0]:
		_cyl(head, 0.04, 0.04, 0.36, c1, Vector3(sx * 0.16, 0.3, -0.08), 0.01)
		_sph(head, 0.13, Color(1, 1, 1), Vector3(sx * 0.16, 0.52, -0.1))
		_sph(head, 0.07, Color(0.08, 0.05, 0.14), Vector3(sx * 0.16, 0.52, -0.2))
	_box(head, Vector3(0.3, 0.05, 0.05), Color(0.4, 0.15, 0.15), Vector3(0, -0.14, -0.3), 0.0)
	arm_l = _arm(Vector3(-0.6, 1.0, 0), c1, c2, 0.1, 0.4, 0.12)
	arm_r = _arm(Vector3(0.6, 1.0, 0), c1, c2, 0.1, 0.4, 0.12)
	for a in [arm_l, arm_r]:
		_box(a, Vector3(0.34, 0.2, 0.5), c1.lightened(0.05), Vector3(0, -0.6, -0.3), 0.03)
		var pin = _box(a, Vector3(0.12, 0.2, 0.36), c1.lightened(0.05), Vector3(0.12, -0.6, -0.62), 0.03)
		pin.rotation_degrees = Vector3(0, 12, 0)
	_feet(c1.darkened(0.2), Vector3(0.3, 0.2, 0.4), 0.26)


func _build_brine(c1: Color, c2: Color) -> void:
	var skin = Color(1.0, 0.85, 0.78)
	_cap(rig, 0.4, 1.0, c2, Vector3(0, 0.78, 0))
	var shell = _sph(rig, 0.62, c1, Vector3(0, 1.0, 0.4), 1.0)
	for k in 4:
		var rr = _box(shell, Vector3(0.04, 0.9, 0.04), c1.darkened(0.2), Vector3(-0.3 + float(k) * 0.2, 0, 0.0), 0.0)
		rr.rotation_degrees = Vector3(0, 0, (float(k) - 1.5) * 14.0)
	_head(1.58)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, -0.02, -0.33, 0.14, 0.085)
	_box(head, Vector3(0.2, 0.05, 0.05), Color(0.8, 0.3, 0.4), Vector3(0, -0.18, -0.35), 0.0)
	_sph(head, 0.5, c1, Vector3(0, 0.32, 0.0), 0.5)
	_sph(head, 0.1, Color(1, 1, 1), Vector3(0, 0.55, -0.1))
	arm_l = _arm(Vector3(-0.46, 1.08, 0), c2, skin, 0.13, 0.42, 0.1)
	arm_r = _arm(Vector3(0.46, 1.08, 0), c2, skin, 0.13, 0.42, 0.1)
	_sph(arm_r, 0.24, c1, Vector3(0, -0.6, -0.22), 0.7)
	_feet(c2.darkened(0.2), Vector3(0.26, 0.2, 0.42), 0.2)


func _build_astra(c1: Color, c2: Color) -> void:
	var skin = Color(0.95, 0.82, 0.78)
	_cap(rig, 0.4, 1.05, c1, Vector3(0, 0.78, 0))
	var rb = _cyl(rig, 0.3, 0.75, 0.6, c1.lightened(0.05), Vector3(0, 0.38, 0), 0.03)
	for k in 5:
		_sph(rig, 0.05, c2, Vector3(-0.3 + float(k) * 0.15, 0.2 + 0.2 * float(k % 2), -0.3), 1.0)
	_head(1.58)
	_sph(head, 0.4, skin, Vector3.ZERO)
	_eyes(head, 0.0, -0.33, 0.14, 0.085)
	_box(head, Vector3(0.14, 0.05, 0.05), Color(0.8, 0.35, 0.45), Vector3(0, -0.17, -0.36), 0.0)
	_sph(head, 0.5, Color(0.8, 0.85, 1.0), Vector3(0, 0.1, 0.2), 0.9)
	for k in 5:
		var an = float(k) / 4.0 * PI
		var sp = _cyl(head, 0.0, 0.07, 0.24, c2, Vector3(cos(an) * 0.38, 0.42 + sin(an) * 0.2, -0.05), 0.0)
		sp.rotation_degrees = Vector3(0, 0, (float(k) - 2.0) * -25.0)
	arm_l = _arm(Vector3(-0.46, 1.08, 0), c1, skin, 0.12, 0.42, 0.1)
	arm_r = _arm(Vector3(0.46, 1.08, 0), c1, skin, 0.12, 0.42, 0.1)
	_cyl(arm_r, 0.03, 0.03, 0.9, Color(0.8, 0.8, 0.9), Vector3(0, -0.5, -0.2), 0.01).rotation_degrees = Vector3(90, 0, 0)
	_cyl(arm_r, 0.0, 0.18, 0.3, c2, Vector3(0, -0.5, -0.7), 0.02).rotation_degrees = Vector3(-90, 0, 0)
	_feet(c1.darkened(0.2), Vector3(0.24, 0.2, 0.4), 0.18)


# ---------- Neue Trios: Schwebe-Design (leuchtende Kerne, freie Haende, Kronen und Ringe) ----------

func _fhand(shoulder: Vector3, col: Color, r: float = 0.16):
	var a = Node3D.new()
	a.position = shoulder
	rig.add_child(a)
	_sph(a, r, col, Vector3(0, -0.55, -0.1))
	_glow(a, _sph(a, r * 0.4, col.lightened(0.5), Vector3(0, -0.3, -0.05)), 0.8)
	return a


func _glow_eyes(parent, y: float, z: float, spread: float, col: Color, size: float = 0.09) -> void:
	for sx in [-1.0, 1.0]:
		_glow(parent, _box(parent, Vector3(size * 1.6, size, 0.05), col, Vector3(sx * spread, y, z), 0.0), 1.0)


func _build_tempus(c1: Color, c2: Color) -> void:
	hover = 0.35
	_cyl(rig, 0.1, 0.52, 0.95, c1, Vector3(0, 0.55, 0))
	_cyl(rig, 0.52, 0.1, 0.95, c1, Vector3(0, 1.5, 0))
	_glow(rig, _sph(rig, 0.24, Color(1.0, 0.95, 0.6), Vector3(0, 1.02, 0)), 1.0)
	_glow(rig, _cyl(rig, 0.78, 0.78, 0.07, c2, Vector3(0, 1.02, 0)), 0.6)
	_head(2.35)
	_sph(head, 0.44, c1.lightened(0.15), Vector3.ZERO)
	_glow(head, _cyl(head, 0.3, 0.3, 0.05, Color(1, 1, 0.95), Vector3(0, 0, -0.39)), 0.2).rotation_degrees = Vector3(90, 0, 0)
	_box(head, Vector3(0.05, 0.22, 0.04), Color(0.1, 0.1, 0.2), Vector3(0, 0.06, -0.43), 0.0)
	_box(head, Vector3(0.16, 0.05, 0.04), Color(0.1, 0.1, 0.2), Vector3(0.06, 0.0, -0.43), 0.0)
	_cyl(head, 0.0, 0.2, 0.35, c2, Vector3(0, 0.55, 0))
	arm_l = _fhand(Vector3(-0.7, 1.7, 0), c2)
	arm_r = _fhand(Vector3(0.7, 1.7, 0), c2)
	for i in 4:
		var tan_ = TAU * float(i) / 4.0
		_glow(rig, _box(rig, Vector3(0.08, 0.2, 0.05), Color(1.0, 0.95, 0.6), Vector3(cos(tan_) * 0.95, 1.02, sin(tan_) * 0.95), 0.0), 0.9)
	_glow(rig, _cyl(rig, 0.95, 0.95, 0.03, c2.lightened(0.2), Vector3(0, 1.02, 0), 0.0), 0.5)


func _build_echo(c1: Color, c2: Color) -> void:
	hover = 0.3
	for gx in [-0.28, 0.28]:
		var gh = _cap(rig, 0.38, 1.3, c1.lightened(0.3), Vector3(gx, 1.05, 0.28))
		gh.scale = Vector3(0.85, 1.0, 0.7)
		_glow(rig, gh, 0.55)
	_cap(rig, 0.42, 1.3, c1, Vector3(0, 1.1, 0))
	_glow(rig, _sph(rig, 0.16, c2, Vector3(0, 1.1, -0.38)), 1.0)
	_head(2.15)
	_sph(head, 0.4, c1.lightened(0.1), Vector3.ZERO)
	_glow_eyes(head, 0.0, -0.37, 0.15, c2)
	for i in 3:
		var rg = _cyl(head, 0.5 + 0.12 * float(i), 0.5 + 0.12 * float(i), 0.03, c2, Vector3(0, 0.55 + 0.12 * float(i), 0))
		_glow(head, rg, 0.6)
	arm_l = _fhand(Vector3(-0.62, 1.55, 0), c1.lightened(0.3))
	arm_r = _fhand(Vector3(0.62, 1.55, 0), c1.lightened(0.3))
	for i in 3:
		var er = _cyl(rig, 0.62 + 0.14 * float(i), 0.62 + 0.14 * float(i), 0.025, c2, Vector3(0, 0.55 + 0.35 * float(i), 0), 0.0)
		_glow(rig, er, 0.5)


func _build_kronos(c1: Color, c2: Color) -> void:
	_box(rig, Vector3(1.1, 1.9, 0.8), c1, Vector3(0, 1.15, 0), 0.05)
	_glow(rig, _box(rig, Vector3(0.74, 1.2, 0.06), Color(0.3, 0.55, 0.6), Vector3(0, 1.1, -0.42), 0.02), 0.5)
	_cyl(rig, 0.07, 0.07, 0.8, c2, Vector3(0, 1.2, -0.46))
	var pb = _cyl(rig, 0.2, 0.2, 0.06, c2, Vector3(0, 0.75, -0.47))
	pb.rotation_degrees = Vector3(90, 0, 0)
	_head(2.45)
	_cyl(head, 0.55, 0.55, 0.3, c1.lightened(0.1), Vector3.ZERO).rotation_degrees = Vector3(90, 0, 0)
	_glow(head, _cyl(head, 0.44, 0.44, 0.06, Color(1, 1, 0.92), Vector3(0, 0, -0.17)), 0.2).rotation_degrees = Vector3(90, 0, 0)
	_box(head, Vector3(0.07, 0.34, 0.05), Color(0.1, 0.1, 0.15), Vector3(0, 0.15, -0.22), 0.0)
	_box(head, Vector3(0.26, 0.07, 0.05), Color(0.1, 0.1, 0.15), Vector3(0.1, 0.0, -0.22), 0.0)
	_cyl(head, 0.0, 0.4, 0.4, c2, Vector3(0, 0.6, 0))
	arm_l = _arm(Vector3(-0.7, 1.7, 0), c1, c2, 0.24, 0.55, 0.16)
	arm_r = _arm(Vector3(0.7, 1.7, 0), c1, c2, 0.24, 0.55, 0.16)
	_feet(Color(0.25, 0.2, 0.15), Vector3(0.4, 0.22, 0.55), 0.3)
	for sx in [-1.0, 1.0]:
		var gr = _cyl(rig, 0.3, 0.3, 0.12, c2, Vector3(sx * 0.66, 1.9, 0), 0.02)
		gr.rotation_degrees = Vector3(0, 0, 90)
		_cyl(rig, 0.1, 0.1, 0.16, c1.darkened(0.3), Vector3(sx * 0.66, 1.9, 0), 0.0).rotation_degrees = Vector3(0, 0, 90)
	_cyl(rig, 0.03, 0.03, 0.7, c2, Vector3(0, 0.55, -0.1), 0.0)
	_glow(rig, _sph(rig, 0.14, c2, Vector3(0, 0.2, -0.1)), 0.8)


func _build_frost(c1: Color, c2: Color) -> void:
	hover = 0.4
	var body = _sph(rig, 0.5, c1, Vector3(0, 1.0, 0), 1.7)
	_glow(rig, body, 0.35)
	_glow(rig, _sph(rig, 0.2, c2.lightened(0.3), Vector3(0, 1.1, -0.4)), 1.0)
	for i in 5:
		var an = -0.9 + 0.45 * float(i)
		var sh = _cyl(rig, 0.0, 0.14, 0.8 + 0.2 * float(i % 2), Color(0.85, 0.97, 1.0), Vector3(sin(an) * 0.55, 1.5 + 0.1 * cos(an), 0.35))
		sh.rotation_degrees = Vector3(20, 0, -an * 55.0)
		_glow(rig, sh, 0.5)
	_head(2.15)
	_sph(head, 0.38, c1.lightened(0.2), Vector3.ZERO)
	_glow_eyes(head, 0.0, -0.34, 0.14, c2)
	for i in 5:
		var ang = -0.7 + 0.35 * float(i)
		var ic = _cyl(head, 0.0, 0.07, 0.45 + 0.15 * float(i % 2), Color(0.9, 0.98, 1.0), Vector3(sin(ang) * 0.3, 0.5, 0))
		_glow(head, ic, 0.6)
	arm_l = _fhand(Vector3(-0.62, 1.5, 0), Color(0.85, 0.97, 1.0))
	arm_r = _fhand(Vector3(0.62, 1.5, 0), Color(0.85, 0.97, 1.0))


func _build_prisma(c1: Color, c2: Color) -> void:
	hover = 0.4
	var pr = _cyl(rig, 0.65, 0.65, 1.8, c1, Vector3(0, 1.1, 0))
	pr.mesh.radial_segments = 3
	_glow(rig, pr, 0.4)
	_head(2.4)
	var hp = _cyl(head, 0.46, 0.46, 0.55, c1.lightened(0.2), Vector3.ZERO)
	hp.mesh.radial_segments = 3
	hp.rotation_degrees = Vector3(90, 0, 0)
	_glow(head, _sph(head, 0.2, Color(1, 1, 1), Vector3(0, 0, -0.3)), 0.7)
	_sph(head, 0.09, Color(0.1, 0.1, 0.25), Vector3(0, 0, -0.45))
	var cols = [Color(1.0, 0.4, 0.4), Color(0.4, 1.0, 0.5), Color(0.4, 0.6, 1.0)]
	for i in 3:
		_glow(rig, _sph(rig, 0.18, cols[i], Vector3((float(i) - 1.0) * 0.5, 2.0 - absf(float(i) - 1.0) * 0.2, 0.5)), 1.0)
	arm_l = _fhand(Vector3(-0.8, 1.7, 0), c2)
	arm_r = _fhand(Vector3(0.8, 1.7, 0), c2)
	for i in 3:
		var tr_ = _cyl(rig, 0.16, 0.16, 0.05, cols[i], Vector3((float(i) - 1.0) * 0.55, 3.0 + 0.1 * float(i % 2), 0.0), 0.0)
		tr_.mesh.radial_segments = 3
		_glow(rig, tr_, 0.9)


func _build_geode(c1: Color, c2: Color) -> void:
	_sph(rig, 0.8, c1, Vector3(0, 1.0, 0), 0.9)
	for i in 7:
		var an = TAU * float(i) / 7.0
		var cr = _cyl(rig, 0.0, 0.2, 0.9 + 0.3 * float(i % 3), c2 if i % 2 == 0 else Color(0.6, 0.95, 1.0), Vector3(cos(an) * 0.55, 1.75 + 0.1 * float(i % 3), sin(an) * 0.45 + 0.2))
		cr.rotation_degrees = Vector3(sin(an) * 20.0, 0, -cos(an) * 25.0)
		_glow(rig, cr, 0.45)
	_glow(rig, _sph(rig, 0.24, c2, Vector3(0, 1.0, -0.72)), 0.9)
	_head(1.95)
	_box(head, Vector3(0.7, 0.5, 0.6), c1.lightened(0.1), Vector3.ZERO, 0.04)
	_glow_eyes(head, 0.02, -0.31, 0.16, c2)
	arm_l = _arm(Vector3(-0.85, 1.3, 0), c1, c2, 0.3, 0.55, 0.2)
	arm_r = _arm(Vector3(0.85, 1.3, 0), c1, c2, 0.3, 0.55, 0.2)
	_feet(Color(0.3, 0.4, 0.55), Vector3(0.45, 0.25, 0.55), 0.35)
	for i in 5:
		var gan = TAU * float(i) / 5.0 + 0.3
		var sh = _cyl(rig, 0.0, 0.12, 0.45, Color(0.6, 0.95, 1.0), Vector3(cos(gan) * 0.7, 0.35, sin(gan) * 0.6), 0.02)
		sh.rotation_degrees = Vector3(sin(gan) * 25.0, 0, -cos(gan) * 25.0)
		_glow(rig, sh, 0.5)
	_glow(rig, _cyl(rig, 0.82, 0.82, 0.06, c2, Vector3(0, 0.62, 0), 0.0), 0.6)


func _build_vesper(c1: Color, c2: Color) -> void:
	hover = 0.3
	for sx in [-1.0, 1.0]:
		for j in 2:
			var wg = _box(rig, Vector3(1.3 - 0.3 * float(j), 0.07, 0.8 - 0.2 * float(j)), c1.lightened(0.05 * float(j)), Vector3(sx * (0.95 + 0.25 * float(j)), 1.5 - 0.35 * float(j), 0.4), 0.03)
			wg.rotation_degrees = Vector3(0, sx * -15.0, sx * (20.0 + 12.0 * float(j)))
	_cap(rig, 0.38, 1.4, c1, Vector3(0, 1.0, 0))
	_glow(rig, _box(rig, Vector3(0.5, 0.2, 0.1), c2, Vector3(0, 1.3, -0.36), 0.0), 0.8)
	_head(2.0)
	_sph(head, 0.4, Color(0.92, 0.85, 0.9), Vector3.ZERO)
	_glow_eyes(head, 0.04, -0.37, 0.14, c2)
	for sx in [-1.0, 1.0]:
		_cyl(head, 0.0, 0.14, 0.4, c1, Vector3(sx * 0.26, 0.48, 0))
		_cyl(head, 0.0, 0.04, 0.2, Color(1, 1, 1), Vector3(sx * 0.1, -0.2, -0.36)).rotation_degrees = Vector3(180, 0, 0)
	arm_l = _fhand(Vector3(-0.5, 1.5, 0), Color(0.92, 0.85, 0.9), 0.14)
	arm_r = _fhand(Vector3(0.5, 1.5, 0), Color(0.92, 0.85, 0.9), 0.14)


func _build_joker(c1: Color, c2: Color) -> void:
	hover = 0.1
	_cap(rig, 0.46, 1.2, c1, Vector3(0, 0.95, 0))
	for i in 3:
		var dm = _box(rig, Vector3(0.28, 0.28, 0.06), c2 if i % 2 == 0 else Color(0.15, 0.12, 0.2), Vector3(0, 0.6 + 0.3 * float(i), -0.44), 0.0)
		dm.rotation_degrees = Vector3(0, 0, 45)
	_head(1.9)
	_sph(head, 0.42, Color(0.97, 0.93, 0.88), Vector3.ZERO)
	_glow_eyes(head, 0.08, -0.38, 0.15, Color(0.1, 0.1, 0.2))
	_box(head, Vector3(0.4, 0.1, 0.05), Color(0.7, 0.1, 0.15), Vector3(0, -0.14, -0.4), 0.0)
	for sx in [-1.0, 1.0]:
		var ho = _cyl(head, 0.0, 0.2, 0.8, c1 if sx < 0.0 else c2, Vector3(sx * 0.4, 0.55, 0))
		ho.rotation_degrees = Vector3(0, 0, -sx * 55.0)
		_glow(head, _sph(head, 0.1, Color(1.0, 0.85, 0.3), Vector3(sx * 0.78, 0.7, 0)), 0.7)
	arm_l = _fhand(Vector3(-0.6, 1.4, 0), Color(0.97, 0.93, 0.88))
	arm_r = _fhand(Vector3(0.6, 1.4, 0), Color(0.97, 0.93, 0.88))
	var die = _box(arm_r, Vector3(0.28, 0.28, 0.28), Color(1, 1, 1), Vector3(0, -0.95, -0.25), 0.03)
	die.rotation_degrees = Vector3(20, 30, 0)
	_sph(die, 0.05, Color(0.1, 0.1, 0.1), Vector3(0, 0.15, 0))
	_feet(Color(0.2, 0.1, 0.25), Vector3(0.28, 0.2, 0.5), 0.2)


func _build_mull(c1: Color, c2: Color) -> void:
	_sph(rig, 0.62, c1, Vector3(0, 0.85, 0), 0.95)
	_sph(rig, 0.38, c1.lightened(0.25), Vector3(0, 0.75, -0.38))
	_head(1.75)
	_sph(head, 0.42, c1.lightened(0.05), Vector3.ZERO)
	_cyl(head, 0.0, 0.2, 0.4, Color(1.0, 0.6, 0.7), Vector3(0, -0.06, -0.5)).rotation_degrees = Vector3(-90, 0, 0)
	for sx in [-1.0, 1.0]:
		_sph(head, 0.05, Color(0.05, 0.05, 0.1), Vector3(sx * 0.17, 0.1, -0.38))
	var hl = _sph(head, 0.46, c2, Vector3(0, 0.18, 0.0), 0.7)
	hl.scale = Vector3(1.0, 0.6, 1.0)
	_glow(head, _sph(head, 0.12, Color(1.0, 1.0, 0.7), Vector3(0, 0.3, -0.42)), 1.0)
	arm_l = _arm(Vector3(-0.62, 1.1, 0), c1, Color(0.85, 0.85, 0.9), 0.2, 0.5, 0.13)
	arm_r = _arm(Vector3(0.62, 1.1, 0), c1, Color(0.85, 0.85, 0.9), 0.2, 0.5, 0.13)
	for a in [arm_l, arm_r]:
		for k in 3:
			_cyl(a, 0.0, 0.05, 0.3, Color(0.95, 0.95, 1.0), Vector3((float(k) - 1.0) * 0.1, -0.62, -0.22)).rotation_degrees = Vector3(-90, 0, 0)
	_feet(Color(0.35, 0.25, 0.2), Vector3(0.3, 0.2, 0.45), 0.22)



# Brawl-Stars-artige Proportionen: grosser Kopf, dicke Arme/Haende, grosse Fuesse
func _bs_style(id: String) -> void:
	if head != null:
		head.scale = head.scale * 1.3
		head.position.y += 0.1
	for a in [arm_l, arm_r]:
		if a != null:
			a.scale = Vector3(1.25, 1.0, 1.25)
	for ft in [foot_l, foot_r]:
		if ft != null:
			ft.scale = Vector3(1.2, 1.2, 1.3)


func _build_nova(c1: Color, c2: Color) -> void:
	_cap(rig, 0.5, 1.2, c1, Vector3(0, 0.95, 0))
	_box(rig, Vector3(0.7, 0.2, 0.5), c2, Vector3(0, 0.85, 0), 0.03)
	var pk = _box(rig, Vector3(0.7, 0.9, 0.4), Color(0.75, 0.78, 0.85), Vector3(0, 1.1, 0.5), 0.04)
	for sx in [-1.0, 1.0]:
		_cyl(rig, 0.18, 0.22, 0.6, Color(0.9, 0.9, 0.95), Vector3(sx * 0.22, 1.1, 0.62))
		_glow(rig, _cyl(rig, 0.0, 0.16, 0.5, c2, Vector3(sx * 0.22, 0.6, 0.62)), 0.8).rotation_degrees = Vector3(180, 0, 0)
	_head(1.95)
	_sph(head, 0.5, c1, Vector3.ZERO)
	var vz = _sph(head, 0.4, Color(0.1, 0.12, 0.25), Vector3(0, 0, -0.2), 0.85)
	vz.scale = Vector3(1.0, 0.8, 0.6)
	_glow(head, _sph(head, 0.09, Color(0.6, 0.85, 1.0), Vector3(-0.15, 0.1, -0.47)), 0.8)
	_cyl(head, 0.0, 0.05, 0.4, c2, Vector3(0.35, 0.6, 0))
	arm_l = _arm(Vector3(-0.62, 1.3, 0), c1, c2, 0.2, 0.5, 0.18)
	arm_r = _arm(Vector3(0.62, 1.3, 0), c1, c2, 0.2, 0.5, 0.18)
	_feet(c2.darkened(0.2), Vector3(0.34, 0.24, 0.5), 0.25)
	_glow(rig, _sph(rig, 0.1, c2, Vector3(0, 1.1, -0.5)), 0.9)
	_glow(head, _sph(head, 0.07, Color(0.6, 0.85, 1.0), Vector3(0.35, 1.0, 0)), 1.0)
	for sx in [-1.0, 1.0]:
		_box(rig, Vector3(0.24, 0.1, 0.5), c2, Vector3(sx * 0.62, 0.95, 0.0), 0.02)


func _build_orbit(c1: Color, c2: Color) -> void:
	hover = 0.15
	_cap(rig, 0.42, 1.1, c1, Vector3(0, 0.95, 0))
	_glow(rig, _sph(rig, 0.14, c2, Vector3(0, 1.0, -0.4)), 1.0)
	for i in 3:
		var sat = _sph(rig, 0.14, c2, Vector3(cos(float(i) * 2.1) * 0.8, 1.5 + 0.1 * float(i), sin(float(i) * 2.1) * 0.8))
		_glow(rig, sat, 0.8)
	_head(1.9)
	_sph(head, 0.52, c1.lightened(0.1), Vector3.ZERO)
	var sc = _box(head, Vector3(0.62, 0.38, 0.06), Color(0.05, 0.1, 0.15), Vector3(0, 0, -0.45), 0.02)
	_glow_eyes(head, 0.02, -0.49, 0.14, Color(0.5, 1.0, 0.95), 0.1)
	var dish = _cyl(head, 0.0, 0.32, 0.18, c2, Vector3(0, 0.62, 0))
	_glow(head, _sph(head, 0.07, Color(1, 1, 1), Vector3(0, 0.74, 0)), 1.0)
	arm_l = _arm(Vector3(-0.55, 1.35, 0), c1, c2, 0.17, 0.5, 0.16)
	arm_r = _arm(Vector3(0.55, 1.35, 0), c1, c2, 0.17, 0.5, 0.16)
	_feet(c2.darkened(0.3), Vector3(0.3, 0.2, 0.42), 0.22)


func _whiskers(par, y: float, z: float, spread: float, col: Color) -> void:
	for sx in [-1.0, 1.0]:
		for k in 3:
			var w = _box(par, Vector3(0.5, 0.025, 0.025), col, Vector3(sx * (spread + 0.22), y + (float(k) - 1.0) * 0.07, z), 0.0)
			w.rotation_degrees = Vector3(0, sx * (-8.0 + float(k) * 8.0), sx * (float(k) - 1.0) * -10.0)


func _build_mike(c1: Color, c2: Color) -> void:
	# Mike: weisse Maus (c1 = Fell, c2 = rosa) mit blauer Jacke, goldenen Schulterpolstern und Sneakern
	var jacket = Color(0.2, 0.42, 0.88)
	var gold = Color(1.0, 0.8, 0.25)
	var pants = Color(0.3, 0.33, 0.42)
	var brown = Color(0.3, 0.17, 0.1)
	# Koerper: Hose, Jackenrumpf, weisse Brust, Kragen und goldener Saum
	_cyl(rig, 0.38, 0.34, 0.3, pants, Vector3(0, 0.5, 0), 0.03)
	_cap(rig, 0.4, 0.95, jacket, Vector3(0, 1.0, 0))
	_sph(rig, 0.27, c1, Vector3(0, 0.98, -0.28), 1.1)
	_cyl(rig, 0.41, 0.41, 0.1, gold, Vector3(0, 0.63, 0), 0.02)
	_cyl(rig, 0.4, 0.45, 0.12, jacket.lightened(0.15), Vector3(0, 1.46, 0), 0.03)
	_box(rig, Vector3(0.05, 0.5, 0.04), gold, Vector3(-0.2, 1.0, -0.4), 0.0)
	_box(rig, Vector3(0.05, 0.5, 0.04), gold, Vector3(0.2, 1.0, -0.4), 0.0)
	# Schwanz: lang, rosa, nach hinten geschwungen, wedelt (tail_nodes)
	tail_nodes.clear()
	for k in 10:
		var tf = float(k) / 9.0
		var tn = _sph(rig, 0.075 - 0.035 * tf, c2, Vector3(0, 0.45 + 0.4 * sin(tf * 3.0), 0.4 + tf * 0.85), 1.0)
		tail_nodes.append(tn)
	# Kopf: runde Stirn, Wangen, Schnauze, grosse Augen, Brauen, Nase, Mund mit Zaehnen
	_head(1.78)
	_sph(head, 0.52, c1, Vector3.ZERO, 0.96)
	_sph(head, 0.2, c1, Vector3(-0.26, -0.14, -0.3), 0.9)
	_sph(head, 0.2, c1, Vector3(0.26, -0.14, -0.3), 0.9)
	_sph(head, 0.22, c1, Vector3(0, -0.12, -0.4), 0.8)
	_eyes(head, 0.1, -0.4, 0.2, 0.13)
	for sx in [-1.0, 1.0]:
		var br = _box(head, Vector3(0.19, 0.05, 0.05), brown, Vector3(sx * 0.2, 0.28, -0.44), 0.0)
		br.rotation_degrees = Vector3(0, 0, sx * 12.0)
		_sph(head, 0.05, c2.lightened(0.15), Vector3(sx * 0.17, -0.18, -0.52), 1.0)
	_sph(head, 0.1, c2.darkened(0.05), Vector3(0, -0.05, -0.6), 1.0)
	_glow(head, _sph(head, 0.03, Color(1, 1, 1), Vector3(-0.03, -0.02, -0.68)), 1.0)
	_sph(head, 0.11, Color(0.45, 0.12, 0.15), Vector3(0, -0.26, -0.5), 0.5)
	_box(head, Vector3(0.09, 0.14, 0.05), Color(1, 0.98, 0.92), Vector3(-0.047, -0.31, -0.56), 0.02)
	_box(head, Vector3(0.09, 0.14, 0.05), Color(1, 0.98, 0.92), Vector3(0.047, -0.31, -0.56), 0.02)
	_whiskers(head, -0.17, -0.5, 0.12, Color(0.95, 0.95, 1.0))
	# Ohren: gross, rund, mit rosa Innenform; leicht nach aussen geneigt (ear_nodes)
	ear_nodes.clear()
	for sx in [-1.0, 1.0]:
		var ear = Node3D.new()
		ear.position = Vector3(sx * 0.42, 0.42, 0.02)
		ear.rotation.z = sx * -0.28
		head.add_child(ear)
		_sph(ear, 0.32, c1, Vector3.ZERO, 1.0).scale = Vector3(1.0, 1.0, 0.35)
		_sph(ear, 0.22, c2, Vector3(0, -0.01, -0.07), 1.0).scale = Vector3(1.0, 1.0, 0.3)
		ear_nodes.append(ear)
	# Arme: Jackenaermel, goldene Schulterpolster und Manschetten, weisse Pfoten mit rosa Zehen
	arm_l = _arm(Vector3(-0.52, 1.2, 0), jacket, c1, 0.16, 0.48, 0.13)
	arm_r = _arm(Vector3(0.52, 1.2, 0), jacket, c1, 0.16, 0.48, 0.13)
	for a in [arm_l, arm_r]:
		_sph(a, 0.21, gold, Vector3(0, 0.06, 0), 0.65)
		_cyl(a, 0.15, 0.15, 0.1, gold, Vector3(0, -0.38, 0), 0.02)
		for k in 3:
			_sph(a, 0.05, c2, Vector3((float(k) - 1.0) * 0.075, -0.6, -0.15), 1.0)
	# Beine und Sneaker
	_feet(Color(0.96, 0.96, 1.0), Vector3(0.3, 0.2, 0.52), 0.2)
	for ft in [foot_l, foot_r]:
		_cyl(ft, 0.12, 0.14, 0.42, pants, Vector3(0, 0.3, 0.05), 0.02)
		_cyl(ft, 0.145, 0.145, 0.08, c1, Vector3(0, 0.12, 0.05), 0.02)
		_box(ft, Vector3(0.32, 0.05, 0.3), gold, Vector3(0, 0.0, 0.08), 0.0)
		_sph(ft, 0.16, Color(1, 1, 1), Vector3(0, 0.0, -0.2), 0.7)

func _build_nuss(c1: Color, c2: Color) -> void:
	_cap(rig, 0.4, 0.95, c1, Vector3(0, 0.78, 0))
	_sph(rig, 0.3, c2, Vector3(0, 0.76, -0.25), 0.95)
	# buschiger Schwanz
	var tl = _sph(rig, 0.45, c1.lightened(0.1), Vector3(0, 1.15, 0.55), 1.3)
	tl.scale = Vector3(0.7, 1.5, 0.8)
	_sph(rig, 0.3, c2, Vector3(0, 1.75, 0.5), 1.0)
	_head(1.65)
	_sph(head, 0.48, c1, Vector3.ZERO, 0.95)
	_sph(head, 0.22, c2, Vector3(0, -0.14, -0.36), 0.8)
	for sx in [-1.0, 1.0]:
		_cyl(head, 0.0, 0.17, 0.45, c1, Vector3(sx * 0.3, 0.55, 0.0))
		_sph(head, 0.07, Color(0.1, 0.07, 0.05), Vector3(sx * 0.19, 0.1, -0.42))
		_sph(head, 0.03, Color(1, 1, 1), Vector3(sx * 0.17, 0.13, -0.48))
	_sph(head, 0.07, Color(0.2, 0.1, 0.08), Vector3(0, -0.06, -0.52))
	_box(head, Vector3(0.09, 0.12, 0.05), Color(1, 0.98, 0.9), Vector3(-0.04, -0.25, -0.46), 0.02)
	_box(head, Vector3(0.09, 0.12, 0.05), Color(1, 0.98, 0.9), Vector3(0.04, -0.25, -0.46), 0.02)
	arm_l = _arm(Vector3(-0.48, 1.05, 0), c1, c2, 0.15, 0.45, 0.11)
	arm_r = _arm(Vector3(0.48, 1.05, 0), c1, c2, 0.15, 0.45, 0.11)
	# Eichel in der Hand
	_sph(arm_r, 0.14, Color(0.7, 0.45, 0.2), Vector3(0, -0.52, -0.16))
	_feet(c1.darkened(0.2), Vector3(0.3, 0.16, 0.5), 0.2)


func _build_bibo(c1: Color, c2: Color) -> void:
	_sph(rig, 0.68, c1, Vector3(0, 0.9, 0), 0.95)
	_sph(rig, 0.45, c2, Vector3(0, 0.82, -0.35), 0.9)
	# flacher breiter Schwanz
	var tl = _box(rig, Vector3(0.55, 0.1, 0.85), c1.darkened(0.3), Vector3(0, 0.4, 0.8), 0.04)
	tl.rotation_degrees = Vector3(-12, 0, 0)
	_head(1.75)
	_sph(head, 0.5, c1, Vector3.ZERO, 0.95)
	_sph(head, 0.22, c1.lightened(0.1), Vector3(0, -0.14, -0.38), 0.8)
	_sph(head, 0.1, Color(0.15, 0.1, 0.08), Vector3(0, -0.04, -0.56))
	for sx in [-1.0, 1.0]:
		_sph(head, 0.15, c1.darkened(0.1), Vector3(sx * 0.38, 0.38, 0.0))
		_sph(head, 0.075, Color(0.1, 0.07, 0.05), Vector3(sx * 0.2, 0.1, -0.44))
		_sph(head, 0.03, Color(1, 1, 1), Vector3(sx * 0.18, 0.13, -0.5))
	for sx in [-1.0, 1.0]:
		_box(head, Vector3(0.14, 0.2, 0.06), Color(1, 0.98, 0.9), Vector3(sx * 0.07, -0.34, -0.5), 0.02)
	arm_l = _arm(Vector3(-0.7, 1.15, 0), c1, c2, 0.2, 0.5, 0.17)
	arm_r = _arm(Vector3(0.7, 1.15, 0), c1, c2, 0.2, 0.5, 0.17)
	_feet(c1.darkened(0.25), Vector3(0.38, 0.2, 0.55), 0.3)


func _build_kosmo(c1: Color, c2: Color) -> void:
	_sph(rig, 0.85, c1, Vector3(0, 0.95, 0), 0.9)
	_glow(rig, _sph(rig, 0.3, c2, Vector3(0, 0.95, -0.7)), 0.9)
	for i in 4:
		var an = TAU * float(i) / 4.0 + 0.4
		var rk = _sph(rig, 0.2 + 0.05 * float(i % 2), c1.darkened(0.2), Vector3(cos(an) * 1.05, 1.0 + 0.25 * sin(an * 2.0), sin(an) * 1.05))
	_head(1.95)
	_sph(head, 0.42, c1.lightened(0.1), Vector3.ZERO)
	for sx in [-1.0, 0.0, 1.0]:
		_glow(head, _sph(head, 0.09, c2, Vector3(sx * 0.2, 0.05 + 0.05 * (1.0 - absf(sx)), -0.38)), 1.0)
	arm_l = _arm(Vector3(-0.95, 1.2, 0), c1, c2, 0.3, 0.5, 0.26)
	arm_r = _arm(Vector3(0.95, 1.2, 0), c1, c2, 0.3, 0.5, 0.26)
	_feet(c1.darkened(0.3), Vector3(0.5, 0.26, 0.6), 0.4)


func _shadow():
	var sh = Style.blob_shadow(0.8, 0.28)
	sh.position = Vector3(0, 0.03, 0)
	return sh


func _build_bolt(c1: Color, c2: Color) -> void:
	var dark = Color(0.14, 0.16, 0.26)
	var cyan = Color(0.35, 1.0, 1.0)
	_cap(rig, 0.42, 1.0, c1, Vector3(0, 0.82, 0))
	_box(rig, Vector3(0.6, 0.5, 0.12), dark, Vector3(0, 0.95, -0.38), 0.02)
	_glow(rig, _sph(rig, 0.15, cyan, Vector3(0, 0.95, -0.46), 0.8), 0.9)
	for k in 3:
		_box(rig, Vector3(0.5, 0.05, 0.06), c2, Vector3(0, 0.66 + 0.0 * float(k), -0.4), 0.0)
	_cyl(rig, 0.46, 0.5, 0.14, c2, Vector3(0, 0.5, 0), 0.03)
	var pack = _box(rig, Vector3(0.7, 0.8, 0.3), dark, Vector3(0, 1.0, 0.46), 0.03)
	pack.rotation_degrees = Vector3(8, 0, 0)
	for sx in [-0.2, 0.2]:
		_cyl(rig, 0.07, 0.07, 0.5, c2, Vector3(sx, 1.36, 0.5), 0.02)
		_glow(rig, _sph(rig, 0.08, cyan, Vector3(sx, 1.64, 0.5)), 0.9)
	head = Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	rig.add_child(head)
	_sph(head, 0.56, c1.lightened(0.12), Vector3.ZERO, 0.92)
	_box(head, Vector3(0.92, 0.46, 0.14), Color(0.05, 0.07, 0.15), Vector3(0, 0.02, -0.42), 0.02)
	for sx in [-0.21, 0.21]:
		_glow(head, _sph(head, 0.15, cyan, Vector3(sx, 0.03, -0.5), 0.9), 0.9)
		_sph(head, 0.06, Color(1, 1, 1), Vector3(sx + 0.04, 0.08, -0.62))
	_brow(head, -0.21, 0.3, -0.52, 0.3, -14.0, c2)
	_brow(head, 0.21, 0.3, -0.52, 0.3, 14.0, c2)
	_box(head, Vector3(0.3, 0.07, 0.05), cyan, Vector3(0, -0.28, -0.5), 0.0)
	_sph(head, 0.2, c2, Vector3(-0.58, 0, 0), 0.9)
	_sph(head, 0.2, c2, Vector3(0.58, 0, 0), 0.9)
	_cyl(head, 0.03, 0.03, 0.4, c2.darkened(0.2), Vector3(0.2, 0.7, 0), 0.02)
	_glow(head, _sph(head, 0.11, Color(1, 0.3, 0.3), Vector3(0.2, 0.92, 0)), 0.9)
	arm_l = _arm(Vector3(-0.58, 1.1, 0), c1, c2, 0.18, 0.5, 0.15)
	arm_r = _arm(Vector3(0.58, 1.1, 0), c1, c2, 0.18, 0.5, 0.15)
	_sph(arm_l, 0.24, c2, Vector3(0, 0.04, 0), 0.7)
	_sph(arm_r, 0.24, c2, Vector3(0, 0.04, 0), 0.7)
	var cannon = _cyl(arm_r, 0.1, 0.15, 0.7, Color(0.25, 0.28, 0.36), Vector3(0, -0.5, -0.5), 0.025)
	cannon.rotation_degrees = Vector3(90, 0, 0)
	_glow(arm_r, _cyl(arm_r, 0.11, 0.11, 0.06, cyan, Vector3(0, -0.5, -0.88), 0.0), 0.9).rotation_degrees = Vector3(90, 0, 0)
	_feet(Color(0.2, 0.22, 0.3), Vector3(0.34, 0.26, 0.52))


func _build_rocko(c1: Color, c2: Color) -> void:
	var moss = Color(0.4, 0.78, 0.35)
	_sph(rig, 0.74, c1, Vector3(0, 0.98, 0), 0.95)
	_sph(rig, 0.52, c1.lightened(0.2), Vector3(0, 0.86, -0.44), 0.9)
	for i in 3:
		var cr = _cyl(rig, 0.0, 0.16, 0.7 + 0.2 * float(i % 2), c2, Vector3(-0.3 + 0.3 * float(i), 1.62, 0.5), 0.02)
		cr.rotation_degrees = Vector3(-20.0, 0, (float(i) - 1.0) * 24.0)
		_glow(rig, cr, 0.45)
	_sph(rig, 0.3, moss, Vector3(-0.42, 1.55, 0.2), 0.5)
	_sph(rig, 0.22, moss, Vector3(0.5, 1.3, 0.3), 0.5)
	head = Node3D.new()
	head.position = Vector3(0, 1.85, -0.08)
	rig.add_child(head)
	_sph(head, 0.5, c1.darkened(0.04), Vector3.ZERO)
	_sph(head, 0.2, c1.lightened(0.1), Vector3(-0.3, 0.2, -0.3), 0.7)
	_sph(head, 0.2, c1.lightened(0.1), Vector3(0.3, 0.2, -0.3), 0.7)
	_eyes(head, 0.02, -0.42, 0.2, 0.12)
	_brow(head, -0.2, 0.22, -0.5, 0.3, -22.0, Color(0.2, 0.14, 0.1))
	_brow(head, 0.2, 0.22, -0.5, 0.3, 22.0, Color(0.2, 0.14, 0.1))
	_smile(head, -0.24, -0.44, 0.26, Color(0.2, 0.14, 0.1), true)
	_sph(head, 0.26, moss, Vector3(0.14, 0.44, 0.0), 0.55)
	arm_l = _arm(Vector3(-0.9, 1.25, 0), c1, c1.lightened(0.15), 0.36, 0.7, 0.22)
	arm_r = _arm(Vector3(0.9, 1.25, 0), c1, c1.lightened(0.15), 0.36, 0.7, 0.22)
	for a in [arm_l, arm_r]:
		for k in 3:
			_sph(a, 0.07, c1.darkened(0.35), Vector3((float(k) - 1.0) * 0.16, -0.7, -0.32), 1.0)
		_cyl(a, 0.26, 0.26, 0.12, c2, Vector3(0, -0.3, 0), 0.02)
	_feet(c1.darkened(0.3), Vector3(0.52, 0.3, 0.64), 0.34)


func _build_mira(c1: Color, c2: Color) -> void:
	var hat_col = c1.darkened(0.2)
	var skin = Color(1.0, 0.84, 0.72)
	var hair = Color(1.0, 0.55, 0.2)
	_cyl(rig, 0.3, 0.66, 1.25, c1, Vector3(0, 0.68, 0), 0.045)
	_cyl(rig, 0.67, 0.68, 0.16, c2, Vector3(0, 0.12, 0), 0.03)
	_cyl(rig, 0.34, 0.34, 0.1, c2, Vector3(0, 1.12, 0), 0.025)
	for k in 4:
		_glow(rig, _sph(rig, 0.06, Color(1.0, 0.9, 0.4), Vector3(-0.3 + 0.2 * float(k), 0.55 + 0.1 * float(k % 2), -0.5), 0.9), 0.8)
	var cape = _box(rig, Vector3(0.9, 1.1, 0.08), c1.darkened(0.3), Vector3(0, 0.85, 0.36), 0.03)
	cape.rotation_degrees = Vector3(10, 0, 0)
	head = Node3D.new()
	head.position = Vector3(0, 1.72, 0)
	rig.add_child(head)
	_sph(head, 0.5, skin, Vector3.ZERO)
	_sph(head, 0.2, hair, Vector3(-0.42, -0.2, 0.1))
	_sph(head, 0.2, hair, Vector3(0.42, -0.2, 0.1))
	_sph(head, 0.26, hair, Vector3(-0.22, 0.3, -0.34), 0.6)
	_sph(head, 0.26, hair, Vector3(0.22, 0.3, -0.34), 0.6)
	_eyes(head, 0.0, -0.4, 0.2, 0.14)
	_brow(head, -0.2, 0.2, -0.47, 0.22, 10.0, Color(0.5, 0.25, 0.1))
	_brow(head, 0.2, 0.2, -0.47, 0.22, -10.0, Color(0.5, 0.25, 0.1))
	_sph(head, 0.07, Color(1.0, 0.55, 0.55), Vector3(-0.3, -0.16, -0.4), 0.6)
	_sph(head, 0.07, Color(1.0, 0.55, 0.55), Vector3(0.3, -0.16, -0.4), 0.6)
	_smile(head, -0.22, -0.46, 0.18, Color(0.55, 0.2, 0.2), false)
	_cyl(head, 0.95, 0.95, 0.07, hat_col, Vector3(0, 0.38, 0), 0.03)
	var cone = _cyl(head, 0.0, 0.56, 0.95, hat_col, Vector3(0, 0.9, 0), 0.04)
	cone.rotation_degrees = Vector3(-8, 0, 0)
	_cyl(head, 0.58, 0.58, 0.14, c2, Vector3(0, 0.5, 0), 0.03)
	_box(head, Vector3(0.18, 0.18, 0.05), Color(1.0, 0.85, 0.3), Vector3(0, 0.5, -0.57), 0.01)
	_glow(head, _sph(head, 0.12, c2.lightened(0.2), Vector3(0, 1.44, 0.1)), 0.8)
	arm_l = _arm(Vector3(-0.42, 1.12, 0), c1, skin, 0.14, 0.5, 0.1)
	arm_r = _arm(Vector3(0.42, 1.12, 0), c1, skin, 0.14, 0.5, 0.1)
	_cyl(arm_r, 0.05, 0.05, 1.9, Color(0.55, 0.35, 0.2), Vector3(0, -0.45, -0.1), 0.02)
	var orb = _sph(arm_r, 0.24, Color(0.85, 0.55, 1.0), Vector3(0, 0.55, -0.1))
	orb.material_override.set_shader_parameter("flash", 0.55)
	mats.erase(orb.material_override)
	for k in 3:
		var an = TAU * float(k) / 3.0
		_cyl(arm_r, 0.0, 0.05, 0.22, c2, Vector3(cos(an) * 0.24, 0.55, -0.1 + sin(an) * 0.24), 0.01)
	_feet(Color(0.25, 0.15, 0.4), Vector3(0.3, 0.2, 0.42), 0.2)


func _build_dorn(c1: Color, c2: Color) -> void:
	var cream = Color(1, 0.97, 0.85)
	_cap(rig, 0.6, 1.9, c1, Vector3(0, 1.05, 0))
	for k in 3:
		var bar = _box(rig, Vector3(0.05, 1.5, 0.05), c1.darkened(0.2), Vector3(-0.3 + 0.3 * float(k), 1.05, -0.6), 0.0)
		bar.rotation_degrees = Vector3(0, (float(k) - 1.0) * -30.0, 0)
	var angles = [50.0, 90.0, 130.0, 180.0, 230.0, 270.0, 310.0]
	var idx = 0
	for a in angles:
		var rad = deg_to_rad(a)
		var dir = Vector3(sin(rad), 0, -cos(rad))
		var y = 0.8 if idx % 2 == 0 else 1.3
		var spike = _cyl(rig, 0.0, 0.08, 0.4, cream, dir * 0.62 + Vector3(0, y, 0), 0.015)
		spike.basis = Basis(Quaternion(Vector3.UP, dir))
		idx += 1
	for i in 5:
		var a2 = TAU * float(i) / 5.0
		_sph(rig, 0.15, c2, Vector3(cos(a2) * 0.22, 2.06, sin(a2) * 0.22), 0.8)
	_sph(rig, 0.16, c2, Vector3(0, 2.12, 0), 0.8)
	_glow(rig, _sph(rig, 0.12, Color(1.0, 0.9, 0.3), Vector3(0, 2.2, 0)), 0.7)
	_cyl(rig, 0.58, 0.62, 0.3, Color(0.7, 0.4, 0.25), Vector3(0, 0.3, 0), 0.03)
	_cyl(rig, 0.64, 0.64, 0.1, Color(0.85, 0.55, 0.35), Vector3(0, 0.5, 0), 0.025)
	head = Node3D.new()
	head.position = Vector3(0, 1.3, -0.52)
	rig.add_child(head)
	_eyes(head, 0.1, 0.0, 0.2, 0.17)
	_brow(head, -0.2, 0.36, -0.04, 0.3, -24.0, Color(0.1, 0.25, 0.1))
	_brow(head, 0.2, 0.36, -0.04, 0.3, 24.0, Color(0.1, 0.25, 0.1))
	_smile(head, -0.18, -0.04, 0.3, Color(0.1, 0.25, 0.1), true)
	_sph(head, 0.08, Color(1.0, 0.55, 0.6), Vector3(-0.34, -0.06, -0.02), 0.6)
	_sph(head, 0.08, Color(1.0, 0.55, 0.6), Vector3(0.34, -0.06, -0.02), 0.6)
	arm_l = _arm(Vector3(-0.66, 1.05, 0), c1, c1, 0.22, 0.55, 0.18)
	arm_r = _arm(Vector3(0.66, 1.05, 0), c1, c1, 0.22, 0.55, 0.18)
	for a in [arm_l, arm_r]:
		for k in 3:
			var sp = _cyl(a, 0.0, 0.05, 0.22, cream, Vector3((float(k) - 1.0) * 0.14, -0.74, -0.14), 0.01)
			sp.rotation_degrees = Vector3(-70, 0, 0)
	_feet(Color(0.65, 0.4, 0.25), Vector3(0.38, 0.28, 0.44), 0.28)


func _brow(parent: Node3D, x: float, y: float, z: float, w: float, deg: float, col: Color) -> void:
	var b = _box(parent, Vector3(w, 0.06, 0.05), col, Vector3(x, y, z), 0.0)
	b.rotation_degrees = Vector3(0, 0, deg)


func _smile(parent: Node3D, y: float, z: float, w: float, col: Color, teeth: bool) -> void:
	var m = _sph(parent, w * 0.5, Color(0.42, 0.1, 0.14), Vector3(0, y, z), 0.45)
	m.scale.z = 0.5
	if teeth:
		_box(parent, Vector3(w * 0.7, 0.05, 0.04), Color(1, 1, 0.95), Vector3(0, y + w * 0.13, z - 0.03), 0.0)
	var l = _box(parent, Vector3(w * 0.5, 0.04, 0.04), col, Vector3(-w * 0.55, y + 0.05, z + 0.01), 0.0)
	l.rotation_degrees = Vector3(0, 0, -28)
	var r = _box(parent, Vector3(w * 0.5, 0.04, 0.04), col, Vector3(w * 0.55, y + 0.05, z + 0.01), 0.0)
	r.rotation_degrees = Vector3(0, 0, 28)



func set_skin(sk: Dictionary) -> void:
	Skins.apply(self, sk)


func spawn_pop() -> void:
	pop = 0.45
	greet = 0.8
	# Episch/Legendär: eigener Auftritt (nur Optik)
	var rar = String(skin.get("rarity", ""))
	if rar == "Episch" or rar == "Legendär":
		var col = Color(1.0, 0.85, 0.3) if rar == "Legendär" else Color(0.75, 0.5, 1.0)
		for i in (10 if rar == "Legendär" else 6):
			var sp = Style.sphere(0.12, col, 1.0, 0.0)
			sp.material_override.set_shader_parameter("flash", 0.8)
			add_child(sp)
			var a = TAU * float(i) / 10.0
			sp.position = Vector3(0, 0.2, 0)
			var tw = create_tween()
			tw.tween_property(sp, "position", Vector3(cos(a) * 1.4, 1.2 + 0.3 * sin(a * 3.0), sin(a) * 1.4), 0.5)
			tw.tween_property(sp, "scale", Vector3.ZERO, 0.2)
			tw.tween_callback(sp.queue_free)


func hit_flash() -> void:
	flash = 0.0 if Game.reduce_flash else 1.0
	react = 1.0


func play_greet() -> void:
	greet = 1.0


func play_swing() -> void:
	swing = 1.0


func play_cast() -> void:
	cast = 1.0


func _process(delta: float) -> void:
	if rig == null:
		return
	if aura != null:
		var tt = Time.get_ticks_msec() * 0.001
		aura.scale = Vector3.ONE * (1.0 + 0.08 * sin(tt * 3.0))
		for i in aura_sparks.size():
			var an = tt * 1.6 + TAU * float(i) / 4.0
			aura_sparks[i].position = Vector3(cos(an) * 0.95, 0.3 + 0.5 * (0.5 + 0.5 * sin(tt * 2.0 + float(i))), sin(an) * 0.95)
	if win_pose and String(skin.get("rarity", "")) == "Legendär":
		rig.rotation.y += delta * 3.0
	var sf = speed_factor
	t += delta * (4.0 + 8.0 * sf)
	var idle = sin(Time.get_ticks_msec() * 0.0035) * 0.025
	rig.position.y = absf(sin(t)) * 0.16 * sf * float(anim_style["bob"]) + idle + hover + (sin(Time.get_ticks_msec() * 0.003) * 0.06 if hover > 0.0 else 0.0)
	rig.rotation.z = sin(t) * 0.07 * sf * float(anim_style["sway"])
	kick = maxf(0.0, kick - delta * 4.5)
	var pk = 1.0
	if pop > 0.0:
		pop = maxf(0.0, pop - delta)
		var u = 1.0 - pop / 0.45
		pk = maxf(0.05, 1.0 + 2.70158 * pow(u - 1.0, 3.0) + 1.70158 * pow(u - 1.0, 2.0))
	rig.scale = Vector3(1.0 + kick * 0.1, 1.0 - kick * 0.14, 1.0 + kick * 0.1) * pk
	if foot_l != null:
		foot_l.position.z = sin(t) * 0.28 * sf * float(anim_style["step"])
		foot_r.position.z = -sin(t) * 0.28 * sf * float(anim_style["step"])
		foot_l.position.y = foot_by + maxf(0.0, cos(t)) * 0.12 * sf
		foot_r.position.y = foot_by + maxf(0.0, -cos(t)) * 0.12 * sf
	if arm_l != null:
		arm_l.rotation.x = -sin(t) * 0.8 * sf * float(anim_style["arm"])
	if arm_r != null:
		arm_r.rotation.x = sin(t) * 0.8 * sf * float(anim_style["arm"]) + kick * 1.3
	if head != null:
		head.rotation.z = sin(t * 0.5) * 0.04
	_extra_anim(delta, sf)
	if win_pose:
		var w = Time.get_ticks_msec() * 0.006
		rig.position.y = absf(sin(w)) * 0.45
		if arm_l != null:
			arm_l.rotation.x = -2.7 + sin(w * 2.0) * 0.35
		if arm_r != null:
			arm_r.rotation.x = -2.7 - sin(w * 2.0) * 0.35
		if head != null:
			head.rotation.z = sin(w) * 0.12
	elif sad_pose:
		rig.rotation.x = 0.16
		rig.position.y = 0.0
		if head != null:
			head.rotation.x = 0.3
		if arm_l != null:
			arm_l.rotation.x = 0.1
		if arm_r != null:
			arm_r.rotation.x = 0.1
	flash = maxf(0.0, flash - delta * 5.0)
	if flash > 0.0 or _last_flash > 0.0:
		for m in mats:
			m.set_shader_parameter("flash", flash)
	_last_flash = flash


func _extra_anim(delta: float, sf: float) -> void:
	var now = Time.get_ticks_msec() * 0.001
	swing = maxf(0.0, swing - delta * 3.2)
	cast = maxf(0.0, cast - delta * 1.6)
	react = maxf(0.0, react - delta * 4.0)
	var lean = float(anim_style["lean"]) * clampf(sf, 0.0, 1.0)
	# Atmen und Umschauen im Stand
	if sf < 0.15 and not win_pose and not sad_pose:
		rig.scale.y *= 1.0 + sin(now * 2.2) * 0.015
		if head != null:
			head.rotation.y = sin(now * 0.7) * 0.28 * (1.0 - sf / 0.15)
	elif head != null:
		head.rotation.y = lerpf(head.rotation.y, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	# Nahkampf-Schwung: Arm holt aus und schlaegt durch, Koerper lehnt vor
	if swing > 0.0 and arm_r != null:
		var u = 1.0 - swing
		arm_r.rotation.x = lerpf(-2.4, 1.4, smoothstep(0.15, 0.6, u))
		lean += sin(u * PI) * 0.35
		rig.rotation.y = sin(u * PI) * -0.25
	else:
		rig.rotation.y = lerpf(rig.rotation.y, 0.0, clampf(10.0 * delta, 0.0, 1.0)) if not (win_pose and String(skin.get("rarity", "")) == "Legendär") else rig.rotation.y
	# Begruessung bei der Auswahl: rechter Arm winkt kurz
	greet = maxf(0.0, greet - delta * 0.9)
	if greet > 0.0 and cast <= 0.0 and swing <= 0.0 and sf < 0.15 and arm_r != null and not dead:
		var gu = sin(clampf(greet * 3.0, 0.0, 1.0) * PI * 0.5)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, -2.5 + sin(now * 14.0) * 0.25, gu)
		if head != null:
			head.rotation.z = sin(now * 7.0) * 0.08 * gu
	# Mike: selbstbewusste Pose im Stand (Daumen hoch, Hand an der Huefte), Schwanz und Ohren wippen
	if bid == "mike" and arm_l != null and arm_r != null:
		var idle_pose = sf < 0.15 and greet <= 0.0 and cast <= 0.0 and swing <= 0.0 and not win_pose and not sad_pose and not dead and react <= 0.0
		var kz = clampf(8.0 * delta, 0.0, 1.0)
		arm_l.rotation.z = lerpf(arm_l.rotation.z, -0.3 if idle_pose else 0.0, kz)
		if idle_pose:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, 1.6, kz)
		for i in tail_nodes.size():
			var tn = tail_nodes[i]
			var k = float(i + 1) / float(tail_nodes.size())
			tn.position.x = sin(now * (2.0 + 3.0 * sf) + float(i) * 0.55) * 0.09 * k
		for i in ear_nodes.size():
			var sg = -1.0 if i == 0 else 1.0
			ear_nodes[i].rotation.z = sg * (-0.28) + sin(now * 1.7 + float(i) * 2.0) * 0.05 + (sin(now * 9.0) * 0.08 if (int(now * 0.4) % 5 == 0 and i == 1) else 0.0)
	# Super: beide Arme hoch, Koerper streckt sich und pulsiert
	if cast > 0.0:
		var u2 = 1.0 - cast
		var up = sin(clampf(u2 * 1.6, 0.0, 1.0) * PI * 0.5)
		if arm_l != null:
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -2.6, up)
		if arm_r != null and swing <= 0.0:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -2.6, up)
		rig.scale *= Vector3(1.0 - 0.05 * sin(u2 * PI), 1.0 + 0.12 * sin(u2 * PI), 1.0 - 0.05 * sin(u2 * PI))
		rig.position.y += 0.18 * sin(u2 * PI)
	# Treffer: Ruck nach hinten, Kopf nickt, Koerper wackelt
	if react > 0.0:
		lean -= react * 0.25
		rig.rotation.z += sin(react * 18.0) * 0.12 * react
		if head != null:
			head.rotation.x = -react * 0.25
	elif head != null and not sad_pose:
		head.rotation.x = lerpf(head.rotation.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	# Betaeubt: Kopf kreist, Koerper schwankt
	if stunned:
		rig.rotation.z += sin(now * 9.0) * 0.14
		if head != null:
			head.rotation.y = sin(now * 14.0) * 0.5
	# Tod: nach hinten kippen
	if dead:
		tilt = lerpf(tilt, -1.45, clampf(9.0 * delta, 0.0, 1.0))
		if arm_l != null:
			arm_l.rotation.x = -1.2
		if arm_r != null:
			arm_r.rotation.x = -1.2
	else:
		tilt = lerpf(tilt, 0.0, clampf(14.0 * delta, 0.0, 1.0))
	rig.rotation.x = lean + tilt + (0.16 if sad_pose else 0.0)


# ---------------- Eigene Brawler (Creator) ----------------

const CB_TOP = [1.55, 1.45, 1.42, 1.4, 1.4, 1.42, 1.42]
const CB_SHX = [0.58, 0.55, 0.55, 0.8, 0.5, 0.55, 0.62]
const CB_SHY = [1.15, 1.2, 1.1, 1.1, 1.15, 1.15, 1.15]
const CB_FRONT = [0.48, 0.32, 0.4, 0.42, 0.45, 0.32, 0.5]


func _build_custom(c1: Color, c2: Color, lk: Dictionary) -> void:
	var dark = Color(0.12, 0.1, 0.16)
	var gold = Color(1.0, 0.8, 0.2)
	var skin_c: Color = lk.get("head_col", Color(1.0, 0.82, 0.7))
	var sz = float(lk.get("size", 1.0))
	var bw = float(lk.get("bodyw", 1.0))
	var hs = float(lk.get("headsz", 1.0))
	var body = clampi(int(lk.get("body", 0)), 0, 6)
	var top = float(CB_TOP[body])
	var front = float(CB_FRONT[body]) * bw
	var bn = null
	match body:
		0:
			bn = _sph(rig, 0.5, c1, Vector3(0, 0.95, 0), 1.2)
		1:
			bn = _box(rig, Vector3(0.8, 1.0, 0.6), c1, Vector3(0, 0.95, 0))
		2:
			bn = _cap(rig, 0.42, 1.1, c1, Vector3(0, 0.85, 0))
		3:
			bn = _box(rig, Vector3(1.2, 0.9, 0.8), c1, Vector3(0, 0.9, 0))
		4:
			bn = _cyl(rig, 0.32, 0.55, 1.1, c1, Vector3(0, 0.85, 0))
		5:
			bn = _box(rig, Vector3(0.8, 0.9, 0.6), c1, Vector3(0, 0.92, 0))
			_box(rig, Vector3(0.5, 0.4, 0.06), c2, Vector3(0, 1.0, -0.31), 0.02)
		6:
			bn = _cyl(rig, 0.5, 0.5, 1.0, c1, Vector3(0, 0.92, 0))
			for by in [0.6, 1.25]:
				_cyl(rig, 0.53, 0.53, 0.1, c2, Vector3(0, by, 0), 0.02)
	bn.scale = Vector3(bw, 1.0, bw)
	# Muster
	match int(lk.get("mark", 0)):
		1:
			var pt = _sph(rig, 0.3, c2, Vector3(0, 0.9, -front), 1.0)
			pt.scale = Vector3(bw, 1.0, 0.35)
		2:
			for i in 3:
				_box(rig, Vector3(0.7 * bw, 0.07, 0.05), c2, Vector3(0, 0.7 + 0.2 * float(i), -front), 0.01)
		3:
			_box(rig, Vector3(0.95 * bw, 0.14, 0.75), c2, Vector3(0, 0.62, 0), 0.02)
			_glow(rig, _box(rig, Vector3(0.16, 0.14, 0.06), gold, Vector3(0, 0.62, -0.4), 0.01), 0.7)
		4:
			_glow(rig, _sph(rig, 0.11, c2.lightened(0.3), Vector3(0, 1.1, -front - 0.02), 1.0), 0.9)
		5:
			for hx in [-0.09, 0.09]:
				var hb = _sph(rig, 0.1, Color(1.0, 0.3, 0.4), Vector3(hx * bw, 1.12, -front - 0.01), 0.5)
				hb.scale = Vector3(1.0, 1.0, 0.4)
			var hp = _box(rig, Vector3(0.16, 0.16, 0.04), Color(1.0, 0.3, 0.4), Vector3(0, 1.02, -front - 0.01), 0.0)
			hp.rotation_degrees = Vector3(0, 0, 45)
		6:
			var bl = _box(rig, Vector3(0.1, 0.5, 0.04), gold, Vector3(0, 1.0, -front - 0.01), 0.0)
			bl.rotation_degrees = Vector3(0, 0, 25)
			_glow(rig, bl, 0.8)
	# Rücken
	match int(lk.get("back", 0)):
		1:
			var cape = _box(rig, Vector3(0.9 * bw, 1.0, 0.08), c2, Vector3(0, 1.0, 0.4), 0.03)
			cape.rotation_degrees = Vector3(12, 0, 0)
		2:
			_box(rig, Vector3(0.6 * bw, 0.7, 0.3), c2.darkened(0.2), Vector3(0, 1.0, 0.42), 0.03)
		3:
			for sx in [-1.0, 1.0]:
				var wing = _sph(rig, 0.5, c2, Vector3(sx * 0.5 * bw, 1.3, 0.4), 0.25)
				wing.scale = Vector3(1.5, 1.0, 0.6)
				wing.rotation_degrees = Vector3(0, 0, sx * -30.0)
		4:
			var tail = _cap(rig, 0.1, 0.8, c2, Vector3(0, 0.55, 0.55))
			tail.rotation_degrees = Vector3(50, 0, 0)
		5:
			for sx in [-1.0, 1.0]:
				_cyl(rig, 0.12, 0.14, 0.5, dark, Vector3(sx * 0.25, 1.0, 0.42), 0.02)
				_glow(rig, _sph(rig, 0.1, c2, Vector3(sx * 0.25, 0.7, 0.42)), 1.0)
		6:
			var shell = _sph(rig, 0.55, c2.darkened(0.1), Vector3(0, 1.0, 0.45), 0.6)
			shell.scale = Vector3(1.0 * bw, 1.0, 0.55)
			_sph(rig, 0.3, c2.lightened(0.2), Vector3(0, 1.0, 0.62), 0.6)
	# Schal (gehört zu Schultern)
	if int(lk.get("shoulder", 0)) == 3:
		_cyl(rig, 0.36 * bw, 0.4 * bw, 0.16, c2, Vector3(0, top - 0.15, 0), 0.02)
		_box(rig, Vector3(0.14, 0.5, 0.06), c2, Vector3(0.2, top - 0.45, -front * 0.8), 0.02)
	# Kopf
	head = Node3D.new()
	head.position = Vector3(0, top + 0.22 * hs, 0)
	rig.add_child(head)
	match int(lk.get("head", 0)):
		0:
			_sph(head, 0.45 * hs, skin_c, Vector3.ZERO)
		1:
			_box(head, Vector3(0.8, 0.8, 0.8) * hs, skin_c, Vector3.ZERO)
		2:
			_cyl(head, 0.4 * hs, 0.4 * hs, 0.8 * hs, skin_c, Vector3.ZERO)
		3:
			_sph(head, 0.42 * hs, skin_c, Vector3.ZERO, 1.25)
		4:
			_cyl(head, 0.2 * hs, 0.48 * hs, 0.9 * hs, skin_c, Vector3.ZERO)
	var zf = -0.43 * hs
	var ey = 0.05 * hs
	match int(lk.get("eyes", 0)):
		0:
			_eyes(head, ey, zf, 0.17 * hs, 0.1 * hs)
		1:
			_eyes(head, ey, zf, 0.2 * hs, 0.15 * hs)
		2:
			for sx in [-1.0, 1.0]:
				_sph(head, 0.06 * hs, dark, Vector3(sx * 0.17 * hs, ey, zf))
		3:
			_glow_eyes(head, ey, zf - 0.02, 0.17 * hs, c2.lightened(0.3), 0.12 * hs)
		4:
			_box(head, Vector3(0.8 * hs, 0.2 * hs, 0.12), dark, Vector3(0, ey, zf), 0.01)
			_glow(head, _box(head, Vector3(0.5 * hs, 0.08 * hs, 0.06), c2, Vector3(0, ey, zf - 0.05), 0.0), 0.9)
		5:
			_sph(head, 0.16 * hs, Color(1, 1, 1), Vector3(0, ey + 0.02, zf))
			_sph(head, 0.09 * hs, dark, Vector3(0, ey + 0.01, zf - 0.1))
		6:
			_eyes(head, ey, zf, 0.17 * hs, 0.1 * hs)
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.24 * hs, 0.09 * hs, 0.06), skin_c, Vector3(sx * 0.17 * hs, ey + 0.06 * hs, zf - 0.07 * hs), 0.0)
		7:
			_glow_eyes(head, ey, zf - 0.02, 0.17 * hs, Color(1.0, 0.2, 0.2), 0.12 * hs)
	# Augenbrauen und Gesicht
	var by2 = ey + 0.18 * hs
	match int(lk.get("brow", 0)):
		1:
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.26 * hs, 0.08 * hs, 0.05), dark, Vector3(sx * 0.17 * hs, by2, zf - 0.02), 0.0)
		2:
			for sx in [-1.0, 1.0]:
				var brw = _box(head, Vector3(0.26 * hs, 0.07 * hs, 0.05), dark, Vector3(sx * 0.17 * hs, by2, zf - 0.02), 0.0)
				brw.rotation_degrees = Vector3(0, 0, sx * 22.0)
		3:
			_box(head, Vector3(0.7 * hs, 0.05 * hs, 0.05), dark, Vector3(0, by2, zf - 0.02), 0.0)
	match int(lk.get("cheek", 0)):
		1:
			for sx in [-1.0, 1.0]:
				var ck = _sph(head, 0.07 * hs, Color(1.0, 0.5, 0.55), Vector3(sx * 0.27 * hs, -0.1 * hs, zf + 0.03), 0.5)
				ck.scale = Vector3(1.0, 0.7, 0.4)
		2:
			for sx in [-1.0, 1.0]:
				for fy in [-0.08, -0.14]:
					for fo in [0.2, 0.28]:
						_sph(head, 0.02 * hs, Color(0.55, 0.3, 0.2), Vector3(sx * fo * hs, fy * hs, zf + 0.02))
		3:
			var sc = _box(head, Vector3(0.04 * hs, 0.3 * hs, 0.04), Color(0.7, 0.25, 0.3), Vector3(0.2 * hs, 0.0, zf), 0.0)
			sc.rotation_degrees = Vector3(0, 0, 20)
	match int(lk.get("mouth", 0)):
		1:
			_box(head, Vector3(0.22 * hs, 0.05 * hs, 0.05), dark, Vector3(0, -0.2 * hs, zf), 0.0)
		2:
			_box(head, Vector3(0.3 * hs, 0.1 * hs, 0.06), Color(1, 1, 1), Vector3(0, -0.2 * hs, zf), 0.01)
			_box(head, Vector3(0.3 * hs, 0.02 * hs, 0.07), dark, Vector3(0, -0.2 * hs, zf - 0.01), 0.0)
		3:
			var beak = _cyl(head, 0.0, 0.14 * hs, 0.3 * hs, c2, Vector3(0, -0.08 * hs, zf - 0.1), 0.02)
			beak.rotation_degrees = Vector3(-90, 0, 0)
		4:
			_box(head, Vector3(0.34 * hs, 0.05 * hs, 0.05), dark, Vector3(0, -0.2 * hs, zf), 0.0)
			for sx in [-1.0, 1.0]:
				_box(head, Vector3(0.05 * hs, 0.09 * hs, 0.05), dark, Vector3(sx * 0.19 * hs, -0.17 * hs, zf), 0.0)
		5:
			_box(head, Vector3(0.26 * hs, 0.05 * hs, 0.05), dark, Vector3(0, -0.2 * hs, zf), 0.0)
			for sx in [-1.0, 1.0]:
				_cyl(head, 0.04 * hs, 0.0, 0.12 * hs, Color(1, 1, 1), Vector3(sx * 0.09 * hs, -0.26 * hs, zf), 0.0)
	# Kopfschmuck
	match int(lk.get("hat", 0)):
		1:
			_sph(head, 0.5 * hs, c2, Vector3(0, 0.2 * hs, 0.0), 0.7)
			_box(head, Vector3(0.7 * hs, 0.06 * hs, 0.4 * hs), c2.darkened(0.2), Vector3(0, 0.2 * hs, -0.4 * hs), 0.02)
		2:
			for sx in [-1.0, 1.0]:
				var horn = _cyl(head, 0.0, 0.1 * hs, 0.45 * hs, c2.lightened(0.5), Vector3(sx * 0.3 * hs, 0.5 * hs, 0), 0.02)
				horn.rotation_degrees = Vector3(0, 0, -sx * 25.0)
		3:
			_cyl(head, 0.34 * hs, 0.34 * hs, 0.14 * hs, gold, Vector3(0, 0.48 * hs, 0), 0.02)
			for i in 5:
				var an = TAU * float(i) / 5.0
				_cyl(head, 0.0, 0.06 * hs, 0.2 * hs, gold, Vector3(cos(an) * 0.3 * hs, 0.62 * hs, sin(an) * 0.3 * hs), 0.01)
		4:
			for sx in [-1.0, 1.0]:
				var ear = _cyl(head, 0.0, 0.14 * hs, 0.3 * hs, c1, Vector3(sx * 0.28 * hs, 0.5 * hs, 0), 0.02)
				ear.rotation_degrees = Vector3(0, 0, -sx * 15.0)
		5:
			for sx in [-1.0, 1.0]:
				_cap(head, 0.09 * hs, 0.5 * hs, c1, Vector3(sx * 0.18 * hs, 0.75 * hs, 0))
				_cap(head, 0.04 * hs, 0.35 * hs, Color(1.0, 0.6, 0.75), Vector3(sx * 0.18 * hs, 0.75 * hs, -0.05 * hs))
		6:
			_cyl(head, 0.02, 0.02, 0.4 * hs, dark, Vector3(0, 0.62 * hs, 0), 0.01)
			_glow(head, _sph(head, 0.09 * hs, c2, Vector3(0, 0.86 * hs, 0)), 0.9)
		7:
			_sph(head, 0.5 * hs, c2.darkened(0.2), Vector3(0, 0.22 * hs, 0.04 * hs), 0.7)
			_box(head, Vector3(0.1 * hs, 0.3 * hs, 0.5 * hs), c2, Vector3(0, 0.5 * hs, 0.04 * hs), 0.02)
		8:
			for i in 5:
				_box(head, Vector3(0.06 * hs, (0.3 + 0.1 * float(i % 2)) * hs, 0.14 * hs), c2, Vector3(0, 0.5 * hs, (float(i) - 2.0) * 0.15 * hs), 0.01)
		9:
			_cyl(head, 0.0, 0.42 * hs, 0.7 * hs, c2.darkened(0.3), Vector3(0, 0.7 * hs, 0), 0.02)
			_cyl(head, 0.6 * hs, 0.6 * hs, 0.06 * hs, c2.darkened(0.3), Vector3(0, 0.38 * hs, 0), 0.02)
		10:
			_glow(head, _cyl(head, 0.3 * hs, 0.3 * hs, 0.05 * hs, gold, Vector3(0, 0.8 * hs, 0), 0.0), 0.9)
		11:
			_sph(head, 0.55 * hs, dark, Vector3(0, 0.25 * hs, 0.0), 0.6)
			_box(head, Vector3(0.9 * hs, 0.08 * hs, 0.5 * hs), dark, Vector3(0, 0.3 * hs, 0.0), 0.02)
			_box(head, Vector3(0.14 * hs, 0.14 * hs, 0.04), Color(1, 1, 1), Vector3(0, 0.34 * hs, -0.27 * hs), 0.0)
		12:
			_cyl(head, 0.28 * hs, 0.28 * hs, 0.5 * hs, dark, Vector3(0, 0.66 * hs, 0), 0.02)
			_cyl(head, 0.42 * hs, 0.42 * hs, 0.05 * hs, dark, Vector3(0, 0.42 * hs, 0), 0.02)
			_cyl(head, 0.29 * hs, 0.29 * hs, 0.1 * hs, c2, Vector3(0, 0.5 * hs, 0), 0.0)
		13:
			_sph(head, 0.48 * hs, c2, Vector3(0, 0.2 * hs, 0.0), 0.65)
			_cyl(head, 0.03, 0.03, 0.12 * hs, dark, Vector3(0, 0.55 * hs, 0), 0.0)
			for pa in [0.0, 90.0]:
				var pr = _box(head, Vector3(0.7 * hs, 0.03, 0.12 * hs), c1, Vector3(0, 0.62 * hs, 0), 0.0)
				pr.rotation_degrees = Vector3(0, pa, 0)
		14:
			_cyl(head, 0.32 * hs, 0.32 * hs, 0.25 * hs, Color(0.98, 0.98, 1.0), Vector3(0, 0.45 * hs, 0), 0.02)
			_sph(head, 0.4 * hs, Color(0.98, 0.98, 1.0), Vector3(0, 0.68 * hs, 0), 1.0)
	# Gürtel
	if int(lk.get("belt", 0)) > 0:
		_cyl(rig, 0.45 * bw, 0.47 * bw, 0.1, dark, Vector3(0, 0.74, 0), 0.02)
		if int(lk.get("belt", 0)) == 2:
			_glow(rig, _box(rig, Vector3(0.18, 0.14, 0.06), gold, Vector3(0, 0.74, -front), 0.01), 0.7)
	# Arme und Hände
	var ax = float(CB_SHX[body]) * bw
	var ay = float(CB_SHY[body])
	var alen = 0.5
	var athick = 0.12
	match int(lk.get("arms", 0)):
		1:
			alen = 0.55
			athick = 0.2
		2:
			alen = 0.6
			athick = 0.08
	var hand_mode = int(lk.get("hands", 0))
	var hcol = skin_c if hand_mode == 0 else dark
	var hr = 0.17 if hand_mode != 1 else 0.24
	arm_l = _arm(Vector3(-ax, ay, 0), c1, hcol, hr, alen, athick)
	arm_r = _arm(Vector3(ax, ay, 0), c1, hcol, hr, alen, athick)
	for a in [arm_l, arm_r]:
		if hand_mode == 2:
			for i in 3:
				var cl = _cyl(a, 0.0, 0.04, 0.22, Color(0.95, 0.95, 0.9), Vector3((float(i) - 1.0) * 0.07, -alen - 0.12, -0.1), 0.01)
				cl.rotation_degrees = Vector3(-90, 0, 0)
		match int(lk.get("shoulder", 0)):
			1:
				for sgn in [-1.0, 1.0]:
					var spk = _cyl(a, 0.0, 0.1, 0.35, c2.lightened(0.3), Vector3(sgn * 0.08, 0.25, 0), 0.01)
					spk.rotation_degrees = Vector3(0, 0, -sgn * 22.0)
			2:
				_sph(a, 0.22, c2, Vector3(0, 0.02, 0), 0.7)
	# Füße
	var fx = 0.22 * bw
	match int(lk.get("feet", 0)):
		0:
			_feet(dark, Vector3(0.3, 0.26, 0.46), fx)
		1:
			_feet(c2, Vector3(0.28, 0.2, 0.5), fx)
		2:
			_feet(dark.lightened(0.1), Vector3(0.42, 0.32, 0.6), fx + 0.05)
	# Leuchtring am Boden
	if int(lk.get("glow", 0)) == 1:
		var ring = Style.cylinder(0.78, 0.78, 0.04, c2, 0.0)
		ring.position = Vector3(0, 0.02, 0)
		ring.material_override.set_shader_parameter("flash", 0.6)
		add_child(ring)
	# Größe: Körper und Füße (die Trefferfläche bleibt gleich)
	rig.scale = Vector3.ONE * sz
	for ft in [foot_l, foot_r]:
		if ft != null:
			ft.scale = Vector3.ONE * sz
			ft.position.x *= sz
