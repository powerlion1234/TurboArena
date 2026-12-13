class_name MapArt
extends RefCounted
# Optik der fünf Welten: Boden, Wand-Verkleidung, Büsche, Kulissen außerhalb, kleine Bodendetails.
# Nur Darstellung, keine Spiellogik.


static func _glow(n: MeshInstance3D, s: float = 0.7) -> MeshInstance3D:
	n.material_override.set_shader_parameter("flash", s)
	return n


static func _at(parent: Node, n: Node3D, p: Vector3) -> Node3D:
	n.position = p
	parent.add_child(n)
	return n


static func make_ground(t: Dictionary, half: float) -> MeshInstance3D:
	var g = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(half * 2.0 + 6.0, half * 2.0 + 6.0)
	g.mesh = pm
	var gm = ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.set_shader_parameter("col_a", t["ground_a"])
	gm.set_shader_parameter("col_b", t["ground_b"])
	gm.set_shader_parameter("col_c", t["ground_c"])
	gm.set_shader_parameter("pattern", int(t["pattern"]))
	gm.set_shader_parameter("half_size", half)
	g.material_override = gm
	return g


# Weicher Schatten neben einem Block (Licht von links oben vorne)
static func block_shadow(parent: Node3D, size: Vector3) -> void:
	var sm = StandardMaterial3D.new()
	sm.albedo_color = Color(0.05, 0.02, 0.15, 0.26)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pm = PlaneMesh.new()
	pm.size = Vector2(size.x + size.y * 0.5 + 0.3, size.z + size.y * 0.5 + 0.3)
	var mi = MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = sm
	mi.position = Vector3(size.y * 0.3, -size.y * 0.5 + 0.03, size.y * 0.25)
	parent.add_child(mi)


# Verkleidet einen Block je nach Welt und Art (rock, border, crate, safe)
static func dress_block(body: Node3D, size: Vector3, kind: String, id: String, color: Color, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var ol = Style.env_outline()
	var top = size.y * 0.5
	if kind == "safe":
		return
	if kind == "crate":
		var band = Color(t["crate_band"])
		body.add_child(Style.box(Vector3(size.x + 0.06, size.y * 0.18, size.z + 0.06), band, 0.0))
		var v = Style.box(Vector3(size.x * 0.2, size.y + 0.06, size.z + 0.06), band, 0.0)
		body.add_child(v)
		if id == "candy":
			var bow = Style.sphere(0.22, band, 0.7, 0.0)
			_at(body, bow, Vector3(0, top + 0.05, 0))
		elif id == "neon":
			var st = _glow(Style.box(Vector3(size.x + 0.08, 0.08, size.z + 0.08), Color(1.0, 0.9, 0.3), 0.0), 0.6)
			_at(body, st, Vector3(0, top - 0.04, 0))
		return
	var long_x = size.x >= size.z
	match id:
		"dust":
			var cap = Style.box(Vector3(size.x * 0.96, 0.26, size.z * 0.96), color.lightened(0.2), ol)
			_at(body, cap, Vector3(0, top, 0))
			var strata = Style.box(Vector3(size.x + 0.05, 0.16, size.z + 0.05), color.darkened(0.18), 0.0)
			_at(body, strata, Vector3(0, -size.y * 0.15, 0))
			var n = clampi(int(maxf(size.x, size.z) / 2.0), 1, 4)
			for i in n:
				var s = Style.sphere(rng.randf_range(0.14, 0.24), color.lightened(0.3), 0.7, 0.0)
				var off = (float(i) - float(n - 1) * 0.5) * 1.6 + rng.randf_range(-0.3, 0.3)
				_at(body, s, Vector3(off if long_x else 0.0, top + 0.2, 0.0 if long_x else off))
		"moss":
			var cap2 = Style.box(Vector3(size.x * 0.98, 0.3, size.z * 0.98), Color(0.38, 0.7, 0.34), ol)
			_at(body, cap2, Vector3(0, top, 0))
			var n2 = clampi(int(maxf(size.x, size.z) / 1.4), 2, 5)
			for i in n2:
				var tuft = Style.sphere(rng.randf_range(0.2, 0.34), Color(0.3, 0.64, 0.3).lightened(rng.randf() * 0.15), 0.7, 0.0)
				var off2 = (float(i) - float(n2 - 1) * 0.5) * 1.2
				_at(body, tuft, Vector3(off2 if long_x else rng.randf_range(-0.2, 0.2), top + 0.22, rng.randf_range(-0.2, 0.2) if long_x else off2))
			var vine = Style.box(Vector3(0.14, size.y * 0.6, 0.06) if long_x else Vector3(0.06, size.y * 0.6, 0.14), Color(0.25, 0.55, 0.28), 0.0)
			_at(body, vine, Vector3(size.x * 0.2 if long_x else size.x * 0.5 + 0.02, -0.1, size.z * 0.5 + 0.02 if long_x else 0.0))
		"frost":
			var snow = Style.box(Vector3(maxf(size.x - 0.5, 0.4), 0.3, maxf(size.z - 0.5, 0.4)), Color(0.96, 0.99, 1.0), ol)
			_at(body, snow, Vector3(0, top + 0.02, 0))
			var band = Style.box(Vector3(size.x + 0.05, 0.12, size.z + 0.05), color.darkened(0.3), 0.0)
			_at(body, band, Vector3(0, -size.y * 0.1, 0))
			var rv = Style.cylinder(0.08, 0.08, 0.06, Color(0.85, 0.9, 1.0), 0.0)
			rv.rotation_degrees = Vector3(90, 0, 0)
			_at(body, rv, Vector3(size.x * 0.25, 0.05, size.z * 0.5 + 0.03))
		"neon":
			var cap3 = Style.box(Vector3(size.x * 0.98, 0.14, size.z * 0.98), color.darkened(0.25), ol)
			_at(body, cap3, Vector3(0, top, 0))
			var ribs = clampi(int(maxf(size.x, size.z) / 0.8), 2, 11)
			for i in ribs:
				var off3 = (float(i) - float(ribs - 1) * 0.5) * (maxf(size.x, size.z) / float(ribs))
				var rib = Style.box(Vector3(0.1, size.y * 0.86, size.z + 0.08) if long_x else Vector3(size.x + 0.08, size.y * 0.86, 0.1), color.darkened(0.22), 0.0)
				_at(body, rib, Vector3(off3 if long_x else 0.0, 0.0, 0.0 if long_x else off3))
			var strip = _glow(Style.box(Vector3(size.x * 0.9, 0.07, 0.07) if long_x else Vector3(0.07, 0.07, size.z * 0.9), Color(0.3, 1.0, 1.0), 0.0), 0.55)
			_at(body, strip, Vector3(0, top + 0.09, size.z * 0.5 - 0.1 if long_x else 0.0).rotated(Vector3.UP, 0.0))
		"candy":
			var fr = Style.box(Vector3(size.x + 0.12, 0.32, size.z + 0.12), Color(1.0, 0.97, 0.98), ol)
			_at(body, fr, Vector3(0, top + 0.02, 0))
			var n3 = clampi(int(maxf(size.x, size.z) / 1.3), 1, 4)
			for i in n3:
				var gd = Style.sphere(0.2, color.lightened(0.15), 1.0, 0.0)
				var off4 = (float(i) - float(n3 - 1) * 0.5) * 1.2
				_at(body, gd, Vector3(off4 if long_x else 0.0, top + 0.3, 0.0 if long_x else off4))
			var tr = Style.box(Vector3(size.x + 0.04, 0.12, size.z + 0.04), color.darkened(0.2), 0.0)
			_at(body, tr, Vector3(0, -size.y * 0.3, 0))


static func make_bush(p: Vector3, id: String, t: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var root = Node3D.new()
	root.position = p
	var ol = Style.env_outline()
	var c1 = Color(t["bush"])
	var c2 = Color(t["bush2"])
	var ring = Style.cylinder(2.3, 2.3, 0.02, c1.darkened(0.15), 0.0)
	ring.position = Vector3(0, 0.03, 0)
	(ring.material_override as ShaderMaterial).set_shader_parameter("albedo", Color(c1.r, c1.g, c1.b, 1.0).darkened(0.1))
	root.add_child(ring)
	match id:
		"frost":
			for i in 9:
				var a = rng.randf() * TAU
				var r = rng.randf() * 1.6
				var h = rng.randf_range(1.1, 1.9)
				var cone = Style.cylinder(0.0, rng.randf_range(0.28, 0.42), h, c1.lerp(c2, rng.randf() * 0.7), ol)
				cone.position = Vector3(cos(a) * r, h * 0.5, sin(a) * r)
				cone.rotation_degrees = Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12))
				root.add_child(cone)
		"neon":
			for i in 11:
				var a2 = rng.randf() * TAU
				var r2 = rng.randf() * 1.7
				var h2 = rng.randf_range(0.9, 1.7)
				var col = c1 if i % 3 != 0 else c2
				var bar = _glow(Style.capsule(0.13, h2, col, 0.0), 0.35)
				bar.position = Vector3(cos(a2) * r2, h2 * 0.5, sin(a2) * r2)
				root.add_child(bar)
			var base = _glow(Style.sphere(1.5, c1.darkened(0.3), 0.3, ol), 0.1)
			base.position = Vector3(0, 0.2, 0)
			root.add_child(base)
		"candy":
			for i in 7:
				var a3 = rng.randf() * TAU
				var r3 = rng.randf() * 1.4
				var gd = Style.sphere(rng.randf_range(0.65, 0.95), c1.lerp(c2, rng.randf()), 0.8, ol)
				gd.position = Vector3(cos(a3) * r3, 0.45, sin(a3) * r3)
				root.add_child(gd)
				var dotm = Style.sphere(0.1, Color(1, 1, 1), 1.0, 0.0)
				dotm.position = gd.position + Vector3(0.2, 0.55, -0.2)
				root.add_child(dotm)
		"moss":
			for i in 7:
				var a4 = rng.randf() * TAU
				var r4 = rng.randf() * 1.5
				var f = Style.sphere(rng.randf_range(0.7, 0.95), c1.lerp(c2, rng.randf() * 0.5), 0.7, ol)
				f.position = Vector3(cos(a4) * r4, 0.4, sin(a4) * r4)
				root.add_child(f)
			for i in 3:
				var fl = Style.sphere(0.12, Color(1.0, 0.95, 0.5) if i % 2 == 0 else Color(1, 1, 1), 1.0, 0.0)
				fl.position = Vector3(rng.randf_range(-1.2, 1.2), 0.95, rng.randf_range(-1.2, 1.2))
				root.add_child(fl)
		_:
			for i in 6:
				var a5 = rng.randf() * TAU
				var r5 = rng.randf() * 1.5
				var s = Style.sphere(rng.randf_range(0.75, 1.0), c1.lerp(c2, rng.randf() * 0.6), 0.85, ol)
				s.position = Vector3(cos(a5) * r5, 0.5, sin(a5) * r5)
				root.add_child(s)
	return root


# Kleine Bodendetails ohne Kollision (nur Optik)
static func ground_details(parent: Node3D, id: String, t: Dictionary, lay: Dictionary, half: float, rng: RandomNumberGenerator, taken: Callable) -> void:
	for w in lay["w"]:
		var wc = Color(0.3, 0.65, 0.85) if id != "frost" else Color(0.2, 0.45, 0.7)
		var rim = Style.cylinder(1.0, 1.0, 0.04, Color(0.85, 0.92, 0.8) if id == "moss" else Color(0.6, 0.8, 0.95), 0.0)
		rim.scale = Vector3(float(w[2]) + 0.35, 1.0, float(w[3]) + 0.35)
		rim.position = Vector3(float(w[0]), 0.03, float(w[1]))
		parent.add_child(rim)
		var water = Style.cylinder(1.0, 1.0, 0.05, wc, 0.0)
		water.scale = Vector3(float(w[2]), 1.0, float(w[3]))
		water.position = Vector3(float(w[0]), 0.05, float(w[1]))
		parent.add_child(water)
		var shine = Style.cylinder(1.0, 1.0, 0.05, wc.lightened(0.35), 0.0)
		shine.scale = Vector3(float(w[2]) * 0.4, 1.0, float(w[3]) * 0.25)
		shine.position = Vector3(float(w[0]) - float(w[2]) * 0.25, 0.07, float(w[1]) - float(w[3]) * 0.3)
		parent.add_child(shine)
	var count = 26
	var tries = 0
	var made = 0
	while made < count and tries < 200:
		tries += 1
		var p = Vector3(rng.randf_range(-half + 2.0, half - 2.0), 0, rng.randf_range(-half + 2.0, half - 2.0))
		if bool(taken.call(p)):
			continue
		var n: Node3D = null
		match id:
			"dust":
				n = Style.sphere(rng.randf_range(0.12, 0.22), Color(t["ground_c"]).lightened(0.1), 0.6, 0.0)
				n.position = p + Vector3(0, 0.05, 0)
			"moss":
				var col = Color(1.0, 0.9, 0.4) if made % 3 == 0 else (Color(1, 1, 1) if made % 3 == 1 else Color(0.95, 0.5, 0.7))
				n = Style.sphere(0.12, col, 1.0, 0.0)
				n.position = p + Vector3(0, 0.12, 0)
			"frost":
				n = Style.cylinder(0.0, 0.2, 0.5, Color(0.8, 0.95, 1.0), 0.0)
				n.position = p + Vector3(0, 0.25, 0)
			"neon":
				n = _glow(Style.cylinder(0.22, 0.22, 0.04, Color(0.3, 1.0, 1.0) if made % 2 == 0 else Color(1.0, 0.4, 0.9), 0.0), 0.5)
				n.position = p + Vector3(0, 0.04, 0)
			"candy":
				n = Style.box(Vector3(0.34, 0.06, 0.1), [Color(1, 1, 1), Color(0.4, 0.8, 1.0), Color(1.0, 0.9, 0.3), Color(0.5, 0.9, 0.5)][made % 4], 0.0)
				n.position = p + Vector3(0, 0.05, 0)
				n.rotation.y = rng.randf() * TAU
		if n != null:
			parent.add_child(n)
			made += 1


# Kulissen außerhalb der Arena. Hohe Dinge nur nördlich, links und rechts (Kamera schaut von Süden).
static func scenery(parent: Node3D, id: String, t: Dictionary, half: float, rng: RandomNumberGenerator) -> void:
	var ol = Style.env_outline()
	var d0 = half + 4.0
	for side in 4:
		var south = (side == 1)
		var spacing = 4.4
		var n = int((half * 2.0 + 12.0) / spacing)
		for i in n:
			var u = -half - 4.0 + float(i) * spacing + rng.randf_range(-0.8, 0.8)
			var out = d0 + rng.randf_range(0.0, 7.0)
			var p = Vector3.ZERO
			match side:
				0: p = Vector3(u, 0, -out)
				1: p = Vector3(u, 0, out)
				2: p = Vector3(-out, 0, u)
				3: p = Vector3(out, 0, u)
			var hmul = 0.45 if south else 1.0
			var prop: Node3D = Node3D.new()
			match id:
				"dust":
					var h = rng.randf_range(2.5, 7.0) * hmul
					var col = Color(t["rocks"][0]).darkened(rng.randf_range(0.0, 0.3))
					var body = Style.cylinder(rng.randf_range(0.8, 1.3), rng.randf_range(1.6, 2.4), h, col, ol)
					body.position = Vector3(0, h * 0.5, 0)
					prop.add_child(body)
					var top = Style.cylinder(rng.randf_range(0.9, 1.5), 1.0, 0.7 * hmul + 0.2, col.lightened(0.2), ol)
					top.position = Vector3(0, h + 0.2, 0)
					prop.add_child(top)
				"moss":
					var h2 = rng.randf_range(2.0, 4.0) * hmul + 0.8
					var trunk = Style.cylinder(0.35, 0.5, h2, Color(0.45, 0.3, 0.2), ol)
					trunk.position = Vector3(0, h2 * 0.5, 0)
					prop.add_child(trunk)
					for k in 3:
						var cn = Style.sphere(rng.randf_range(1.2, 1.9) * (0.7 + hmul * 0.3), Color(0.2, 0.55, 0.3).lerp(Color(0.4, 0.75, 0.35), rng.randf()), 0.85, ol)
						cn.position = Vector3(rng.randf_range(-0.8, 0.8), h2 + 0.3 + k * 0.4, rng.randf_range(-0.8, 0.8))
						prop.add_child(cn)
				"frost":
					var h3 = rng.randf_range(2.5, 5.0) * hmul + 0.8
					for k in 3:
						var cone = Style.cylinder(0.0, 1.9 - k * 0.45, h3 * 0.45, Color(0.88, 0.96, 1.0) if k > 0 else Color(0.35, 0.62, 0.68), ol)
						cone.position = Vector3(0, h3 * 0.3 + k * h3 * 0.28, 0)
						prop.add_child(cone)
					var tr2 = Style.cylinder(0.25, 0.25, 0.8, Color(0.4, 0.3, 0.3), 0.0)
					tr2.position = Vector3(0, 0.4, 0)
					prop.add_child(tr2)
				"neon":
					if i % 4 == 0:
						var h4 = 4.2 * hmul + 1.0
						var post = Style.cylinder(0.12, 0.16, h4, Color(0.25, 0.28, 0.45), 0.0)
						post.position = Vector3(0, h4 * 0.5, 0)
						prop.add_child(post)
						var lamp = _glow(Style.sphere(0.4, Color(0.4, 1.0, 1.0) if i % 8 == 0 else Color(1.0, 0.45, 0.9), 1.0, 0.0), 0.7)
						lamp.position = Vector3(0, h4 + 0.2, 0)
						prop.add_child(lamp)
					else:
						var levels = 1 if south else rng.randi_range(1, 3)
						for k in levels:
							var cc = Color(t["rocks"][rng.randi() % t["rocks"].size()])
							var box = Style.box(Vector3(5.0, 1.5, 2.2), cc, ol)
							box.position = Vector3(0, 0.75 + k * 1.5, 0)
							prop.add_child(box)
				"candy":
					if i % 2 == 0:
						var h5 = rng.randf_range(2.5, 4.5) * hmul + 0.6
						var stick = Style.cylinder(0.14, 0.14, h5, Color(1.0, 0.97, 0.95), ol)
						stick.position = Vector3(0, h5 * 0.5, 0)
						prop.add_child(stick)
						var disc = Style.cylinder(1.1, 1.1, 0.3, Color(t["rocks"][rng.randi() % t["rocks"].size()]), ol)
						disc.rotation_degrees = Vector3(90, 0, 0)
						disc.position = Vector3(0, h5 + 0.9, 0)
						prop.add_child(disc)
						var swirl = Style.cylinder(0.55, 0.55, 0.34, Color(1, 1, 1), 0.0)
						swirl.rotation_degrees = Vector3(90, 0, 0)
						swirl.position = Vector3(0, h5 + 0.9, 0)
						prop.add_child(swirl)
					else:
						var gd2 = Style.sphere(rng.randf_range(1.2, 2.0) * (0.6 + hmul * 0.4), Color(t["rocks"][rng.randi() % t["rocks"].size()]), 0.8, ol)
						gd2.position = Vector3(0, 0.8, 0)
						prop.add_child(gd2)
			prop.position = p
			prop.rotation.y = rng.randf() * TAU if id != "neon" else 0.0
			parent.add_child(prop)
