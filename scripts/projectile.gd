class_name Projectile
extends Node3D
# Geschoss: bewegt sich in kleinen Schritten, prueft Hindernisse und Kaempfer.
# Jede Geschossform hat eine eigene Silhouette (shape), Flugbewegung (Drehung) und Spur.
# Die Trefferflaeche bleibt immer der Kreis psize (gleich fuer Vorschau und Wirkung).
# Verhalten: normal, boom (Bumerang mit versetztem Rueckweg), bounce (prallt an Waenden ab)

var arena = null
var owner_f = null
var dir = Vector3(0, 0, -1)
var speed = 20.0
var dmg = 500.0
var max_dist = 10.0
var pierce = false
var col = Color.WHITE
var psize = 0.3
var traveled = 0.0
var hit_list = []
var pull = 0.0
var shape = "orb"
var boom_lat = 0.0
var boom_phase = 0
var boom_shift = 0.0
var bounces = 0
var ally_fx = ""
var trail_zone = false
var trail_acc = 0.0
var spin_node = null
var spin_rate = 0.0
var ts = 1.0
var fx = {}
var finished = false
var wob_prev = 0.0
var base_speed = -1.0
var ball_done = false


func cur_psize() -> float:
	var g = float(fx.get("grow", 1.0))
	if g == 1.0:
		return psize
	return psize * (1.0 + (g - 1.0) * clampf(traveled / maxf(max_dist, 0.1), 0.0, 1.0))


func _finish() -> void:
	if finished:
		return
	finished = true
	if fx.has("split") and arena != null and owner_f != null and is_instance_valid(owner_f):
		var sm = float(fx["split"]["mult"])
		var o3 = Vector3(position.x, 0.0, position.z)
		for k in 3:
			var dd = dir.rotated(Vector3.UP, deg_to_rad((float(k) - 1.0) * 38.0))
			var mp = arena.spawn_projectile(owner_f, o3 + Vector3(0, 1.1, 0), dd, 17.0, dmg * sm, 3.6, false, col, maxf(0.2, psize * 0.6))
			mp.shape = "orb"
		arena.burst(o3 + Vector3(0, 1.0, 0), col, 8, 3.0)
	if fx.has("zone") and arena != null:
		var z = fx["zone"]
		arena.add_zone("burn", owner_f, Vector3(position.x, 0, position.z), float(z["r"]), float(z["life"]), {"col": col, "dps": float(z["dps"])})
	if fx.has("aoe") and arena != null and owner_f != null and is_instance_valid(owner_f):
		var ao = fx["aoe"]
		for f in arena.fighters:
			if not f.alive or not owner_f.is_enemy(f) or hit_list.has(f):
				continue
			var ax = f.global_position.x - position.x
			var az = f.global_position.z - position.z
			if sqrt(ax * ax + az * az) < float(ao["r"]):
				f.take_damage(dmg * float(ao["mult"]), owner_f)
		arena._impact_ring(position, col, float(ao["r"]) * 1.8, 0.3)
		arena.burst(Vector3(position.x, 0.8, position.z), col, 8, 4.0)
	queue_free()


func setup(p_arena, p_owner, pos: Vector3, d: Vector3, spd: float, dm: float, dist: float, prc: bool, c: Color, sz: float) -> void:
	arena = p_arena
	owner_f = p_owner
	position = pos
	dir = d.normalized()
	speed = spd
	dmg = dm
	max_dist = dist
	pierce = prc
	col = c
	psize = sz


func _ready() -> void:
	add_to_group("proj")
	var root = Node3D.new()
	add_child(root)
	root.rotation.y = atan2(-dir.x, -dir.z)
	spin_node = _build_shape(root)
	root.scale = Vector3(1.22, 1.22, 1.22)
	_add_team_mark(root)
	var tl = clampf(speed * 0.045, 0.5, 1.5)
	if shape != "boomerang" and shape != "ball" and shape != "cannon" and shape != "rock":
		var trail = Style.cylinder(0.0, psize * 0.8, tl, col.lightened(0.15), 0.0)
		trail.material_override.set_shader_parameter("flash", 0.3)
		trail.rotation_degrees = Vector3(90, 0, 0)
		trail.position = Vector3(0, 0, tl * 0.5)
		root.add_child(trail)
	var sh = Style.blob_shadow(psize * 1.1, 0.25)
	sh.position = Vector3(0, -position.y + 0.04, 0)
	add_child(sh)


# Feind-Geschosse bekommen einen rotierenden Zackenkranz, eigene Geschosse einen glatten Lichtring
func _add_team_mark(root: Node3D) -> void:
	var enemy = false
	if arena != null and arena.player != null and owner_f != null:
		enemy = owner_f.team != arena.player.team
	var ring = Node3D.new()
	root.add_child(ring)
	if enemy:
		for i in 4:
			var sp = Style.cylinder(0.0, psize * 0.28, psize * 0.9, Color(1.0, 0.35, 0.3), 0.0)
			var ang = TAU * float(i) / 4.0
			sp.position = Vector3(cos(ang), 0, sin(ang)) * psize * 1.25
			sp.rotation = Vector3(0, -ang, -PI * 0.5)
			ring.add_child(sp)
		ring.set_meta("spin", 6.0)
	else:
		var r = Style.cylinder(psize * 1.35, psize * 1.35, 0.03, Color(0.6, 1.0, 0.75), 0.0)
		r.material_override.set_shader_parameter("flash", 0.4)
		ring.add_child(r)
	ring.name = "TeamMark"


func _glow(n: MeshInstance3D, f: float = 0.3) -> MeshInstance3D:
	n.material_override.set_shader_parameter("flash", f)
	return n


func _build_shape(root: Node3D) -> Node3D:
	var s = psize
	var holder = Node3D.new()
	root.add_child(holder)
	var light = col.lightened(0.35)
	var dark = col.darkened(0.3)
	match shape:
		"bolt":
			# Blitz: gezackte Kapsel
			holder.add_child(_glow(Style.capsule(s * 0.7, s * 3.0, col, 0.03)))
			holder.get_child(0).rotation_degrees = Vector3(90, 0, 0)
			var z = Style.box(Vector3(s * 0.5, s * 0.5, s * 1.6), light, 0.0)
			z.rotation_degrees = Vector3(0, 35, 0)
			z.position = Vector3(0, 0, s * 0.3)
			holder.add_child(_glow(z, 0.6))
		"shard":
			# Kristall: doppelte Spitze
			var a = Style.cylinder(0.0, s * 0.85, s * 1.7, col, 0.03)
			a.rotation_degrees = Vector3(-90, 0, 0)
			a.position = Vector3(0, 0, -s * 0.85)
			var b = Style.cylinder(0.0, s * 0.85, s * 1.2, dark, 0.03)
			b.rotation_degrees = Vector3(90, 0, 0)
			b.position = Vector3(0, 0, s * 0.6)
			holder.add_child(_glow(a))
			holder.add_child(_glow(b))
		"gear":
			var g = Style.cylinder(s * 0.9, s * 0.9, s * 0.4, col, 0.03)
			holder.add_child(_glow(g))
			for i in 6:
				var t = Style.box(Vector3(s * 0.4, s * 0.4, s * 0.5), dark, 0.0)
				var an = TAU * float(i) / 6.0
				t.position = Vector3(cos(an), 0, sin(an)) * s * 1.0
				t.rotation.y = -an
				holder.add_child(t)
			spin_rate = 10.0
		"rocket":
			var body = Style.capsule(s * 0.55, s * 2.2, col, 0.03)
			body.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(_glow(body))
			var nose = Style.cylinder(0.0, s * 0.55, s * 0.8, light, 0.03)
			nose.rotation_degrees = Vector3(-90, 0, 0)
			nose.position = Vector3(0, 0, -s * 1.3)
			holder.add_child(nose)
			for sx in [-1.0, 1.0]:
				var fin = Style.box(Vector3(s * 0.9, s * 0.1, s * 0.7), dark, 0.0)
				fin.position = Vector3(sx * s * 0.6, 0, s * 0.7)
				holder.add_child(fin)
		"card":
			var c = Style.box(Vector3(s * 1.5, s * 0.12, s * 2.1), Color(1, 1, 1), 0.02)
			holder.add_child(_glow(c, 0.1))
			var m = Style.box(Vector3(s * 0.7, s * 0.14, s * 0.7), col, 0.0)
			m.position.y = s * 0.02
			holder.add_child(m)
			spin_rate = 14.0
		"arrow":
			var sh = Style.cylinder(s * 0.18, s * 0.18, s * 3.0, Color(0.85, 0.75, 0.55), 0.02)
			sh.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(sh)
			var hd = Style.cylinder(0.0, s * 0.6, s * 1.0, col, 0.03)
			hd.rotation_degrees = Vector3(-90, 0, 0)
			hd.position = Vector3(0, 0, -s * 1.6)
			holder.add_child(_glow(hd))
			for sx in [-1.0, 1.0]:
				var f = Style.box(Vector3(s * 0.7, s * 0.06, s * 0.7), col, 0.0)
				f.position = Vector3(sx * s * 0.3, 0, s * 1.4)
				f.rotation_degrees = Vector3(0, sx * 25.0, 0)
				holder.add_child(f)
		"crescent":
			# Schwertwelle: flacher Sichelbogen aus Stahl mit rotem Kern-Rand
			for k in 5:
				var f = float(k) - 2.0
				var seg = Style.box(Vector3(s * 0.75, s * 0.16, s * 0.55), Color(0.82, 0.86, 0.95) if k != 2 else Color(1.0, 1.0, 1.0), 0.02)
				seg.position = Vector3(f * s * 0.62, 0.0, f * f * s * 0.28)
				seg.rotation_degrees = Vector3(0, -f * 17.0, 0)
				holder.add_child(_glow(seg, 0.25))
			for k2 in 3:
				var f2 = float(k2) - 1.0
				var edge = Style.box(Vector3(s * 0.7, s * 0.1, s * 0.16), Color(0.9, 0.18, 0.22), 0.0)
				edge.position = Vector3(f2 * s * 0.62, 0.0, f2 * f2 * s * 0.28 - s * 0.36)
				edge.rotation_degrees = Vector3(0, -f2 * 17.0, 0)
				holder.add_child(_glow(edge, 0.35))
		"sickle":
			var arc = Style.box(Vector3(s * 0.4, s * 0.1, s * 2.0), col, 0.02)
			arc.rotation_degrees = Vector3(0, 30, 0)
			arc.position = Vector3(-s * 0.3, 0, 0)
			holder.add_child(_glow(arc))
			var tip = Style.box(Vector3(s * 0.4, s * 0.1, s * 1.0), light, 0.02)
			tip.rotation_degrees = Vector3(0, -35, 0)
			tip.position = Vector3(s * 0.3, 0, -s * 0.9)
			holder.add_child(_glow(tip))
			spin_rate = 12.0
		"boomerang":
			for sgn in [-1.0, 1.0]:
				var w = Style.box(Vector3(s * 0.55, s * 0.18, s * 2.2), col, 0.03)
				w.rotation_degrees = Vector3(0, sgn * 32.0, 0)
				w.position = Vector3(sgn * s * 0.75, 0, 0)
				holder.add_child(_glow(w))
			spin_rate = 13.0
		"star":
			for k in 2:
				var b2 = Style.box(Vector3(s * 2.6, s * 0.15, s * 0.5), col, 0.02)
				b2.rotation_degrees = Vector3(0, 45.0 * float(k) * 2.0 + 0.0, 0)
				holder.add_child(_glow(b2))
				if k == 1:
					b2.rotation_degrees.y = 90.0
			var hub = Style.cylinder(s * 0.3, s * 0.3, s * 0.3, dark, 0.0)
			holder.add_child(hub)
			spin_rate = 16.0
		"ball":
			holder.add_child(_glow(Style.sphere(s, col, 1.0, 0.04), 0.1))
			var band = Style.cylinder(s * 1.02, s * 1.02, s * 0.35, dark, 0.0)
			band.rotation_degrees = Vector3(0, 0, 90)
			holder.add_child(band)
			spin_rate = 6.0
		"wrench":
			var hd2 = Style.box(Vector3(s * 0.4, s * 0.25, s * 2.2), Color(0.85, 0.87, 0.95), 0.02)
			holder.add_child(hd2)
			var jaw = Style.cylinder(s * 0.55, s * 0.55, s * 0.3, col, 0.02)
			jaw.position = Vector3(0, 0, -s * 1.1)
			holder.add_child(_glow(jaw))
			spin_rate = 11.0
		"bubble":
			var bb = Style.sphere(s, Color(col.r, col.g, col.b, 1.0), 1.0, 0.02)
			holder.add_child(_glow(bb, 0.5))
			var hi = Style.sphere(s * 0.3, Color(1, 1, 1), 1.0, 0.0)
			hi.position = Vector3(-s * 0.35, s * 0.4, -s * 0.3)
			holder.add_child(hi)
		"ribbon":
			for i in 3:
				var r = Style.box(Vector3(s * 0.5, s * 0.08, s * 1.1), col.lightened(0.1 * float(i)), 0.0)
				r.position = Vector3(sin(float(i) * 1.4) * s * 0.5, 0, float(i) * s * 0.9)
				r.rotation_degrees = Vector3(0, 20.0 * (1.0 if i % 2 == 0 else -1.0), 0)
				holder.add_child(_glow(r, 0.4))
			holder.add_child(_glow(Style.sphere(s * 0.7, col, 1.0, 0.03)))
		"hook":
			var shaft = Style.cylinder(s * 0.2, s * 0.2, s * 2.2, Color(0.8, 0.82, 0.9), 0.02)
			shaft.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(shaft)
			var claw = Style.cylinder(s * 0.6, s * 0.6, s * 0.2, Color(0.9, 0.92, 1.0), 0.03)
			claw.position = Vector3(0, 0, -s * 1.2)
			holder.add_child(claw)
			var tip2 = Style.box(Vector3(s * 0.2, s * 0.2, s * 0.8), Color(0.9, 0.92, 1.0), 0.0)
			tip2.position = Vector3(s * 0.5, 0, -s * 1.5)
			tip2.rotation_degrees = Vector3(0, -25, 0)
			holder.add_child(tip2)
		"wave":
			var w1 = Style.cylinder(s * 1.0, s * 1.0, s * 0.3, col, 0.0)
			w1.rotation_degrees = Vector3(90, 0, 0)
			w1.scale = Vector3(1.6, 1.0, 1.0)
			holder.add_child(_glow(w1, 0.5))
		"spore":
			holder.add_child(_glow(Style.sphere(s * 0.8, col, 1.0, 0.03), 0.1))
			for i in 6:
				var an = TAU * float(i) / 6.0
				var sp = Style.sphere(s * 0.32, light, 1.0, 0.02)
				sp.position = Vector3(cos(an), 0.2 * sin(an * 2.0), sin(an)) * s * 0.95
				holder.add_child(sp)
			spin_rate = 5.0
		"cannon":
			holder.add_child(Style.sphere(s, Color(0.2, 0.22, 0.3), 1.0, 0.04))
			var fuse = Style.cylinder(s * 0.08, s * 0.08, s * 0.7, Color(0.85, 0.7, 0.4), 0.0)
			fuse.position = Vector3(0, s * 1.05, 0)
			holder.add_child(fuse)
			holder.get_child(2).position = Vector3(0, s * 1.5, 0)
			spin_rate = 4.0
		"rock":
			var r1 = Style.box(Vector3(s * 1.5, s * 1.5, s * 1.5), col, 0.04)
			var r2 = Style.box(Vector3(s * 1.5, s * 1.5, s * 1.5), col.darkened(0.15), 0.04)
			r2.rotation_degrees = Vector3(45, 45, 0)
			holder.add_child(r1)
			holder.add_child(r2)
			spin_rate = 7.0
		"kunai":
			var blade = Style.cylinder(0.0, s * 0.55, s * 2.2, Color(0.88, 0.9, 0.98), 0.03)
			blade.rotation_degrees = Vector3(-90, 0, 0)
			blade.position = Vector3(0, 0, -s * 0.5)
			holder.add_child(_glow(blade, 0.2))
			var hnd = Style.cylinder(s * 0.18, s * 0.18, s * 1.1, col, 0.02)
			hnd.rotation_degrees = Vector3(90, 0, 0)
			hnd.position = Vector3(0, 0, s * 1.0)
			holder.add_child(hnd)
			var ring2 = Style.cylinder(s * 0.4, s * 0.4, s * 0.1, col, 0.02)
			ring2.position = Vector3(0, 0, s * 1.7)
			holder.add_child(ring2)
		"lance":
			var ls = Style.cylinder(s * 0.35, s * 0.35, s * 5.0, col, 0.02)
			ls.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(_glow(ls, 0.5))
			var lt = Style.cylinder(0.0, s * 0.9, s * 1.6, Color(1, 1, 1), 0.0)
			lt.rotation_degrees = Vector3(-90, 0, 0)
			lt.position = Vector3(0, 0, -s * 3.0)
			holder.add_child(_glow(lt, 0.8))
		"comet":
			holder.add_child(_glow(Style.sphere(s * 0.9, col, 1.0, 0.03), 0.5))
			for i in 3:
				var tl = Style.cylinder(0.0, s * (0.7 - 0.15 * float(i)), s * 1.8, col.lightened(0.2 * float(i)), 0.0)
				tl.rotation_degrees = Vector3(90, 0, 0)
				tl.position = Vector3((float(i) - 1.0) * s * 0.35, 0, s * 1.5)
				holder.add_child(_glow(tl, 0.6))
		"plasma":
			holder.add_child(_glow(Style.sphere(s * 0.9, col, 1.0, 0.04), 0.5))
			for i in 3:
				var fl = Style.cylinder(0.0, s * 0.35, s * 1.3, col.darkened(0.1), 0.0)
				fl.rotation_degrees = Vector3(90, 0, 0)
				fl.position = Vector3((float(i) - 1.0) * s * 0.35, 0, s * 1.3)
				holder.add_child(_glow(fl, 0.5))
		"pulse":
			for i in 2:
				var pg = Style.cylinder(s * (1.1 - 0.4 * float(i)), s * (1.1 - 0.4 * float(i)), s * 0.14, col, 0.0)
				pg.rotation_degrees = Vector3(90, 0, 0)
				pg.position = Vector3(0, 0, float(i) * s * 0.3)
				holder.add_child(_glow(pg, 0.8))
			spin_rate = 5.0
		"asteroid":
			holder.add_child(_glow(Style.sphere(s * 0.9, col, 1.0, 0.05), 0.1))
			for i in 7:
				var ang = float(i) * 2.399
				var yy = 1.0 - float(i) / 3.5
				var rr = sqrt(maxf(0.0, 1.0 - yy * yy))
				var bump = Style.sphere(s * (0.3 + 0.08 * float(i % 3)), col.darkened(0.15 + 0.05 * float(i % 2)), 1.0, 0.03)
				bump.position = Vector3(cos(ang) * rr, yy, sin(ang) * rr) * s * 0.8
				holder.add_child(bump)
			spin_rate = 2.0
		"claw":
			for i in 3:
				var cb = Style.box(Vector3(s * 0.22, s * 0.22, s * 2.2), col if i != 1 else light, 0.02)
				cb.position = Vector3((float(i) - 1.0) * s * 0.55, 0, 0)
				cb.rotation_degrees = Vector3(0, (float(i) - 1.0) * -14.0, 0)
				holder.add_child(_glow(cb, 0.5))
		"fist":
			holder.add_child(_glow(Style.sphere(s * 0.95, col, 1.0, 0.04), 0.1))
			for i in 4:
				var kn = Style.sphere(s * 0.34, light, 1.0, 0.03)
				kn.position = Vector3((float(i) - 1.5) * s * 0.5, s * 0.25, -s * 0.8)
				holder.add_child(kn)
			holder.add_child(Style.box(Vector3(s * 1.5, s * 0.4, s * 0.5), Color(1, 1, 1), 0.03))
			holder.get_child(holder.get_child_count() - 1).position = Vector3(0, 0, s * 0.8)
		"drum":
			var dr = Style.cylinder(s, s, s * 1.2, col, 0.04)
			dr.rotation_degrees = Vector3(0, 0, 90)
			holder.add_child(_glow(dr, 0.1))
			for sx in [-1.0, 1.0]:
				var rim = Style.cylinder(s * 1.08, s * 1.08, s * 0.14, light, 0.02)
				rim.rotation_degrees = Vector3(0, 0, 90)
				rim.position = Vector3(sx * s * 0.62, 0, 0)
				holder.add_child(rim)
			spin_rate = 6.0
		"thorn":
			var th = Style.cylinder(0.0, s * 0.7, s * 2.4, col, 0.03)
			th.rotation_degrees = Vector3(-90, 0, 0)
			th.position = Vector3(0, 0, -s * 0.4)
			holder.add_child(_glow(th, 0.3))
			for sx in [-1.0, 1.0]:
				var bb = Style.cylinder(0.0, s * 0.3, s * 1.0, light, 0.02)
				bb.rotation_degrees = Vector3(-90, sx * 35.0, 0)
				bb.position = Vector3(sx * s * 0.5, 0, s * 0.3)
				holder.add_child(bb)
		"firefly":
			holder.add_child(_glow(Style.sphere(s * 0.6, Color(1.0, 0.95, 0.5), 1.0, 0.0), 1.0))
			for sx in [-1.0, 1.0]:
				var wg = Style.sphere(s * 0.7, Color(0.8, 1.0, 1.0, 0.8), 0.25, 0.0)
				wg.position = Vector3(sx * s * 0.7, s * 0.2, s * 0.1)
				wg.scale = Vector3(1.0, 0.3, 1.5)
				holder.add_child(_glow(wg, 0.8))
			spin_rate = 3.0
		"coil":
			for i in 5:
				var cr = Style.cylinder(s * 0.8, s * 0.8, s * 0.16, col if i % 2 == 0 else light, 0.02)
				cr.rotation_degrees = Vector3(90, 0, 0)
				cr.position = Vector3(sin(float(i) * 1.6) * s * 0.12, 0, (float(i) - 2.0) * s * 0.5)
				holder.add_child(_glow(cr, 0.3))
		"urchin":
			holder.add_child(_glow(Style.sphere(s * 0.75, col, 1.0, 0.03), 0.1))
			for i in 10:
				var ang = float(i) * 2.399
				var yy = 1.0 - float(i) / 4.5
				var rr = sqrt(maxf(0.0, 1.0 - yy * yy))
				var dir3 = Vector3(cos(ang) * rr, yy, sin(ang) * rr)
				var sp2 = Style.cylinder(0.0, s * 0.16, s * 0.8, light, 0.0)
				sp2.position = dir3 * s * 0.95
				holder.add_child(sp2)
			spin_rate = 4.0
		"hexnut":
			var hx = Style.cylinder(s, s, s * 0.7, col, 0.04)
			hx.mesh.radial_segments = 6
			hx.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(_glow(hx, 0.1))
			var hole = Style.cylinder(s * 0.4, s * 0.4, s * 0.8, Color(0.1, 0.1, 0.15), 0.0)
			hole.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(hole)
			spin_rate = 8.0
		"blade":
			for i in 2:
				var bl = Style.box(Vector3(s * 2.6, s * 0.14, s * 0.5), Color(0.9, 0.92, 1.0) if i == 0 else col, 0.02)
				bl.rotation_degrees = Vector3(0, 90.0 * float(i), 0)
				holder.add_child(_glow(bl, 0.25))
			holder.add_child(_glow(Style.sphere(s * 0.4, col, 1.0, 0.02), 0.6))
			spin_rate = 14.0
		"sand":
			for sy in [-1.0, 1.0]:
				var cn = Style.cylinder(s * 0.8, 0.0, s * 1.1, col, 0.03)
				cn.position = Vector3(0, sy * s * 0.55, 0)
				cn.rotation_degrees = Vector3(0, 0, 0 if sy > 0.0 else 180)
				holder.add_child(_glow(cn, 0.35))
			holder.add_child(_glow(Style.sphere(s * 0.22, Color(1.0, 0.95, 0.6), 1.0, 0.0), 1.0))
			spin_rate = 3.0
		"cheese":
			var wedge = Style.cylinder(s * 1.0, s * 1.0, s * 0.8, Color(1.0, 0.85, 0.25), 0.03)
			wedge.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(_glow(wedge, 0.3))
			for hk in 3:
				var hol = Style.sphere(s * 0.22, Color(0.9, 0.65, 0.1), 1.0, 0.0)
				hol.position = Vector3(cos(float(hk) * 2.1) * s * 0.55, sin(float(hk) * 2.1) * s * 0.55, -s * 0.4)
				holder.add_child(hol)
			spin_rate = 4.0
		"acorn":
			holder.add_child(_glow(Style.sphere(s * 0.8, Color(0.7, 0.45, 0.2), 1.0, 0.03), 0.2))
			var cap = Style.sphere(s * 0.82, Color(0.45, 0.3, 0.15), 1.0, 0.03)
			cap.position = Vector3(0, s * 0.35, 0)
			cap.scale = Vector3(1.0, 0.6, 1.0)
			holder.add_child(cap)
			spin_rate = 9.0
		"log":
			var lg = Style.cylinder(s * 0.55, s * 0.55, s * 2.4, Color(0.6, 0.4, 0.22), 0.03)
			lg.rotation_degrees = Vector3(0, 0, 90)
			holder.add_child(_glow(lg, 0.15))
			var endc = Style.cylinder(s * 0.45, s * 0.45, s * 2.5, Color(0.85, 0.7, 0.45), 0.0)
			endc.rotation_degrees = Vector3(0, 0, 90)
			holder.add_child(endc)
			spin_rate = 7.0
		"echo":
			for i in 3:
				var er = Style.cylinder(s * (1.2 - 0.3 * float(i)), s * (1.2 - 0.3 * float(i)), s * 0.1, col.lightened(0.15 * float(i)), 0.0)
				er.rotation_degrees = Vector3(90, 0, 0)
				er.position = Vector3(0, 0, float(i) * s * 0.7)
				holder.add_child(_glow(er, 0.8 - 0.2 * float(i)))
		"clockhand":
			holder.add_child(_glow(Style.box(Vector3(s * 0.35, s * 0.18, s * 4.2), col, 0.03), 0.3))
			var tip3 = Style.cylinder(0.0, s * 0.5, s * 1.0, Color(1, 1, 1), 0.0)
			tip3.rotation_degrees = Vector3(-90, 0, 0)
			tip3.position = Vector3(0, 0, -s * 2.6)
			holder.add_child(_glow(tip3, 0.7))
			var hub = Style.cylinder(s * 0.55, s * 0.55, s * 0.2, light, 0.03)
			hub.position = Vector3(0, 0, s * 1.8)
			holder.add_child(hub)
		"icicle":
			var ic = Style.cylinder(0.0, s * 0.6, s * 3.0, Color(0.75, 0.95, 1.0), 0.03)
			ic.rotation_degrees = Vector3(-90, 0, 0)
			holder.add_child(_glow(ic, 0.5))
			var ic2 = Style.cylinder(0.0, s * 0.3, s * 1.6, col, 0.02)
			ic2.rotation_degrees = Vector3(-90, 0, 0)
			ic2.position = Vector3(s * 0.5, -s * 0.2, s * 0.4)
			holder.add_child(_glow(ic2, 0.5))
		"prism":
			var pr3 = Style.cylinder(s * 0.9, s * 0.9, s * 1.6, col, 0.03)
			pr3.mesh.radial_segments = 3
			pr3.rotation_degrees = Vector3(90, 0, 0)
			holder.add_child(_glow(pr3, 0.7))
			holder.add_child(_glow(Style.sphere(s * 0.35, Color(1, 1, 1), 1.0, 0.0), 1.0))
			spin_rate = 2.5
		"bat":
			holder.add_child(_glow(Style.sphere(s * 0.5, col, 1.0, 0.03), 0.2))
			for sx in [-1.0, 1.0]:
				var wing = Style.box(Vector3(s * 1.5, s * 0.1, s * 0.9), col.darkened(0.2), 0.02)
				wing.position = Vector3(sx * s * 1.0, s * 0.2, s * 0.1)
				wing.rotation_degrees = Vector3(0, sx * -18.0, sx * 15.0)
				holder.add_child(wing)
				var ear = Style.cylinder(0.0, s * 0.14, s * 0.4, col, 0.0)
				ear.position = Vector3(sx * s * 0.22, s * 0.55, -s * 0.15)
				holder.add_child(ear)
		"die":
			holder.add_child(_glow(Style.box(Vector3(s * 1.4, s * 1.4, s * 1.4), Color(0.97, 0.95, 0.9), 0.04), 0.1))
			for p3 in [Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)]:
				var pip = Style.sphere(s * 0.18, col, 1.0, 0.0)
				pip.position = p3 * s * 0.71
				holder.add_child(pip)
			spin_rate = 9.0
		"drill":
			var dc = Style.cylinder(0.0, s * 0.7, s * 2.2, Color(0.75, 0.78, 0.85), 0.03)
			dc.rotation_degrees = Vector3(-90, 0, 0)
			dc.position = Vector3(0, 0, -s * 0.3)
			holder.add_child(_glow(dc, 0.15))
			for i in 3:
				var rg = Style.cylinder(s * (0.62 - 0.17 * float(i)), s * (0.62 - 0.17 * float(i)), s * 0.12, col, 0.0)
				rg.rotation_degrees = Vector3(90, 0, 0)
				rg.position = Vector3(0, 0, s * 0.3 - float(i) * s * 0.55)
				holder.add_child(_glow(rg, 0.4))
			spin_rate = 12.0
		_:
			holder.add_child(_glow(Style.sphere(s, col, 1.0, 0.04), 0.18))
			holder.add_child(Style.sphere(s * 0.55, Color(1, 1, 1), 1.0, 0.0))
	return holder


func _physics_process(delta: float) -> void:
	if spin_node != null and spin_rate != 0.0:
		spin_node.rotation.y += spin_rate * delta
	var tm = get_node_or_null("Node3D/TeamMark")
	if tm != null and tm.has_meta("spin"):
		tm.rotation.y += float(tm.get_meta("spin")) * delta
	if fx.has("homing"):
		_home(delta)
	if fx.has("grow") and spin_node != null:
		var gs = cur_psize() / psize
		spin_node.get_parent().scale = Vector3(gs, gs, gs) * 1.22
	if base_speed < 0.0:
		base_speed = speed
	if fx.has("accel"):
		speed = clampf(speed + float(fx["accel"]) * delta, base_speed * 0.35, base_speed * 2.4)
	if fx.has("wobble"):
		var wb = fx["wobble"]
		var lat = sin(traveled * float(wb[1])) * float(wb[0])
		position += Vector3(-dir.z, 0.0, dir.x) * (lat - wob_prev)
		wob_prev = lat
	var step = dir * speed * delta * ts
	ts = 1.0
	var n = maxi(1, int(ceil(step.length() / 0.4)))
	var sub = step / float(n)
	for i in n:
		var prev = position
		position += sub
		traveled += sub.length()
		if fx.has("cheese"):
			trail_acc += sub.length()
			if trail_acc >= 1.1:
				trail_acc = 0.0
				var ch = fx["cheese"]
				var chp = {"slow": float(ch["slow"]), "col": Color(1.0, 0.85, 0.25)}
				if ch.has("dps"):
					chp["dps"] = float(ch["dps"])
				arena.add_zone("cheese", owner_f, Vector3(position.x, 0, position.z), float(ch["r"]), float(ch["life"]), chp)
		elif trail_zone:
			trail_acc += sub.length()
			if trail_acc >= 1.4:
				trail_acc = 0.0
				arena.add_zone("trail", owner_f, Vector3(position.x, 0, position.z), 1.5, 3.2, {})
		if arena.ball != null and not ball_done and arena.ball_hit_by(position, dir, speed):
			ball_done = true
			if not pierce:
				arena.impact_fx(position, shape, col, dir)
				_finish()
				return
		var b = arena.block_at(position)
		if b != null:
			arena.hit_block(b, dmg, owner_f)
			arena.impact_fx(position, shape, col, dir)
			if bounces > 0:
				bounces -= 1
				position = prev
				var px = arena.block_at(Vector3(position.x + sub.x, 0, position.z))
				if px != null:
					dir.x = -dir.x
				else:
					dir.z = -dir.z
				if arena.block_at(position + dir * 0.3) != null:
					_finish()
					return
				hit_list.clear()
				sub = dir * sub.length()
				if spin_node != null:
					spin_node.get_parent().rotation.y = atan2(-dir.x, -dir.z)
				continue
			if boom_lat != 0.0 and boom_phase == 0:
				position = prev
				_boom_turn()
				return
			_finish()
			return
		for dd in arena.deploys:
			if dd.kind == "decoy" and not dd.done and owner_f != null and dd.owner_f.team != owner_f.team:
				var ox = dd.global_position.x - position.x
				var oz = dd.global_position.z - position.z
				if sqrt(ox * ox + oz * oz) < Fighter.BODY_R + cur_psize() and not hit_list.has(dd):
					dd.hit_decoy(dmg)
					hit_list.append(dd)
					if not pierce:
						_finish()
						return
		for f in arena.fighters:
			if not f.alive or f == owner_f or hit_list.has(f):
				continue
			var dx = f.global_position.x - position.x
			var dz = f.global_position.z - position.z
			if sqrt(dx * dx + dz * dz) >= Fighter.BODY_R + cur_psize():
				continue
			if owner_f != null and f.team == owner_f.team:
				if ally_fx != "":
					f.apply_ally_fx(ally_fx, dmg, owner_f)
					hit_list.append(f)
					arena.burst(position, Color(0.6, 1.0, 0.7), 6, 3.0)
				continue
			var dm_now = dmg * (1.0 + float(fx.get("far", 0.0)) * clampf(traveled / maxf(max_dist, 0.1), 0.0, 1.0))
			f.take_damage(dm_now, owner_f)
			_apply_fx(f)
			if pull > 0.0 and f.alive and owner_f != null and is_instance_valid(owner_f):
				var to_o = owner_f.global_position - f.global_position
				to_o.y = 0.0
				var pd = minf(pull, maxf(0.0, to_o.length() - 1.8))
				f.knock = to_o.normalized() * sqrt(72.0 * pd)
			hit_list.append(f)
			arena.impact_fx(position, shape, col, dir)
			arena.sfx_at(position, "hit")
			if not pierce:
				_finish()
				return
		if boom_lat != 0.0:
			if boom_phase == 0 and traveled >= max_dist:
				_boom_turn()
				return
			if boom_phase == 1:
				boom_shift -= sub.length()
				if boom_shift <= 0.0:
					boom_phase = 2
					traveled = 0.0
					dir = -boom_dir
					hit_list.clear()
					spin_node.get_parent().rotation.y = atan2(-dir.x, -dir.z)
				continue
		if traveled >= max_dist:
			_finish()
			return


var boom_dir = Vector3.ZERO


func _boom_turn() -> void:
	boom_phase = 1
	boom_dir = dir
	var side = Vector3(-dir.z, 0, dir.x) * signf(boom_lat)
	boom_shift = absf(boom_lat)
	dir = side
	hit_list.clear()


func _home(delta: float) -> void:
	if owner_f == null or not is_instance_valid(owner_f):
		return
	var best = null
	var bd = 9.0
	for e in arena.fighters:
		if not e.alive or e.team == owner_f.team or hit_list.has(e) or not arena.can_see(owner_f, e):
			continue
		var v = e.global_position - position
		v.y = 0.0
		var dd = v.length()
		if dd < bd and absf(dir.angle_to(v / maxf(dd, 0.01))) < deg_to_rad(70.0):
			bd = dd
			best = v / maxf(dd, 0.01)
	if best == null:
		return
	var ang = dir.signed_angle_to(best, Vector3.UP)
	var turn = clampf(ang, -float(fx["homing"]) * delta, float(fx["homing"]) * delta)
	dir = dir.rotated(Vector3.UP, turn)
	if spin_node != null:
		spin_node.get_parent().rotation.y = atan2(-dir.x, -dir.z)


# Treffereffekte der Geschossart (Verlangsamen, Betaeuben, Gift, Markieren, Kette ...)
func _apply_fx(f) -> void:
	if fx.is_empty() or not f.alive:
		return
	if fx.has("slow"):
		f.apply_slow(float(fx["slow"][1]), float(fx["slow"][0]))
	if fx.has("stun"):
		f.stun = maxf(f.stun, float(fx["stun"]))
	if fx.has("knock"):
		f.knock = Vector3(dir.x, 0, dir.z).normalized() * sqrt(72.0 * float(fx["knock"]))
	if fx.has("pullin") and owner_f != null and is_instance_valid(owner_f):
		var pv = owner_f.global_position - f.global_position
		pv.y = 0.0
		if pv.length() > 0.1:
			f.knock = pv.normalized() * sqrt(72.0 * minf(float(fx["pullin"]), pv.length()))
	if fx.has("siphon") and owner_f != null and is_instance_valid(owner_f):
		var best = null
		var bl = 1.0e9
		for e in arena.fighters:
			if e.alive and e.team == owner_f.team and e.global_position.distance_to(f.global_position) < 8.0 and e.hp < e.max_hp and e.hp < bl:
				best = e
				bl = e.hp
		if best != null:
			best.heal(dmg * float(fx["siphon"]), true)
			arena.burst(best.global_position + Vector3(0, 1.3, 0), Color(0.5, 1.0, 0.8), 6, 3.0)
	if fx.has("chill"):
		f.add_chill(int(fx["chill"]), owner_f)
	if fx.has("stick") and owner_f != null:
		var o = owner_f
		var st = fx["stick"]
		var sd = dmg * float(st["mult"])
		var sr = float(st["r"])
		var ar = arena
		ar.floating_text(f.global_position + Vector3(0, 3.0, 0), "Haftladung!", Color(1.0, 0.7, 0.3))
		ar.get_tree().create_timer(float(st["delay"])).timeout.connect(func():
			if ar == null or not is_instance_valid(ar) or ar.ended or not is_instance_valid(f):
				return
			var c = f.global_position
			ar.burst(c + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.2), 14, 6.0)
			ar._flat_ring(c, sr, Color(1.0, 0.6, 0.2), 0.25)
			if not is_instance_valid(o):
				return
			for e in ar.fighters:
				if e.alive and e.team != o.team and e.global_position.distance_to(c) < sr + 0.5:
					e.take_damage(sd, o))
	if fx.has("mark"):
		f.mark_t = maxf(f.mark_t, float(fx["mark"]))
	if fx.has("reveal"):
		f.reveal_t = maxf(f.reveal_t, float(fx["reveal"]))
	if fx.has("dot"):
		f.dot_t = float(fx["dot"][1])
		f.dot_dps = float(fx["dot"][0])
		f.dot_src = owner_f
		f.dot_acc = 0.0
	if fx.has("chain") and not fx.has("chained"):
		var ch = fx["chain"]
		var best = null
		var bd = float(ch["r"])
		for e in arena.fighters:
			if e == f or not e.alive or e.team == owner_f.team or hit_list.has(e):
				continue
			var dd = Vector2(e.global_position.x - f.global_position.x, e.global_position.z - f.global_position.z).length()
			if dd < bd and arena.line_clear(f.global_position, e.global_position):
				bd = dd
				best = e
		if best != null:
			var cd = best.global_position - f.global_position
			cd.y = 0.0
			cd = cd.normalized()
			var np = arena.spawn_projectile(owner_f, Vector3(f.global_position.x, position.y, f.global_position.z) + cd * 0.8, cd, speed, dmg * float(ch["mult"]), float(ch["r"]) + 1.0, false, col, psize)
			np.shape = shape
			np.fx = {"chained": true}
			np.hit_list.append(f)
