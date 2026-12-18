class_name Deployable
extends Node3D
# Aufgestellte Dinge und Zonen: Fallen, Sprengladung, Köder, Sprungfeld, Windkanal, Beobachtungspunkt,
# Gefahrenlinie, Spur. Ein Besitzer (Kämpfer) und eine Lebensdauer; Gegner lösen sie aus, wenn nicht anders vermerkt.

var arena = null
var kind = "trap"
var owner_f = null
var radius = 1.5
var life = 8.0
var p = {}
var age = 0.0
var armed = 0.0
var hp = 0.0
var tick = 0.0
var used = {}
var vis = null
var done = false


func setup(a, k: String, o, pos: Vector3, r: float, l: float, params: Dictionary) -> void:
	arena = a
	kind = k
	owner_f = o
	position = pos
	radius = r
	life = l
	p = params
	hp = float(p.get("hp", 0.0))
	armed = float(p.get("arm", 0.0))


func is_enemy_of(f) -> bool:
	return owner_f != null and is_instance_valid(owner_f) and f.team != owner_f.team


func _ready() -> void:
	var col: Color = p.get("col", Color(1, 1, 1))
	match kind:
		"trap", "shell", "charge", "pad", "watch", "trail", "wind", "line", "burn", "timebubble", "portal", "cheese":
			vis = Node3D.new()
			add_child(vis)
			var ring = Style.cylinder(radius, radius, 0.05, Color(col.r, col.g, col.b), 0.0)
			ring.material_override.set_shader_parameter("flash", 0.3)
			ring.position.y = 0.08
			if kind == "wind":
				ring.visible = false
			if kind == "line":
				ring.visible = false
			vis.add_child(ring)
			match kind:
				"trap":
					var sp = Style.cylinder(0.18, 0.5, 0.45, Color(0.85, 0.85, 0.9), 0.03)
					sp.position.y = 0.3
					vis.add_child(sp)
					vis.add_child(_top(Style.sphere(0.3, col, 0.5, 0.03), 0.62))
				"shell":
					var sh = Style.sphere(0.6, Color(0.95, 0.8, 0.85), 0.55, 0.035)
					sh.position.y = 0.3
					vis.add_child(sh)
					var lid = Style.sphere(0.55, col, 0.4, 0.03)
					lid.position.y = 0.5
					vis.add_child(lid)
				"cheese":
					ring.scale = Vector3(1.0, 1.4, 1.0)
					var hr = RandomNumberGenerator.new()
					hr.seed = int(position.x * 100.0) + int(position.z * 77.0)
					for i in 5:
						var ha = hr.randf() * TAU
						var hd = hr.randf_range(0.15, 0.7) * radius
						var hole = Style.cylinder(0.14, 0.14, 0.04, Color(0.85, 0.6, 0.1), 0.0)
						hole.position = Vector3(cos(ha) * hd, 0.12, sin(ha) * hd)
						vis.add_child(hole)
				"burn":
					for i in 6:
						var fl = Style.cylinder(0.0, 0.3, 0.9, Color(1.0, 0.55 + 0.08 * float(i % 3), 0.15), 0.0)
						fl.material_override.set_shader_parameter("flash", 0.5)
						var ang = TAU * float(i) / 6.0
						fl.position = Vector3(cos(ang), 0.45, sin(ang)) * radius * 0.55
						fl.set_meta("burn_i", i)
						vis.add_child(fl)
				"timebubble":
					var dome = Style.sphere(radius, Color(col.r, col.g, col.b, 1.0), 0.8, 0.0)
					dome.material_override.set_shader_parameter("flash", 0.5)
					dome.position.y = 0.2
					dome.scale = Vector3(1, 0.8, 1)
					vis.add_child(dome)
					for i in 4:
						var hd = Style.box(Vector3(0.12, 0.12, radius * 0.7), Color(1, 1, 1), 0.0)
						hd.position = Vector3(0, 0.9 + 0.2 * float(i), 0)
						hd.set_meta("hand", float(i + 1))
						vis.add_child(hd)
				"portal":
					var pr = Style.cylinder(radius, radius, 0.25, col, 0.04)
					pr.rotation_degrees = Vector3(90, 0, 0)
					pr.position.y = radius + 0.2
					pr.material_override.set_shader_parameter("flash", 0.7)
					vis.add_child(pr)
					var core = Style.cylinder(radius * 0.7, radius * 0.7, 0.3, Color(0.08, 0.05, 0.2), 0.0)
					core.rotation_degrees = Vector3(90, 0, 0)
					core.position.y = radius + 0.2
					vis.add_child(core)
				"charge":
					vis.add_child(_top(Style.box(Vector3(0.7, 0.5, 0.7), Color(0.7, 0.2, 0.2), 0.04), 0.3))
					vis.add_child(_top(Style.cylinder(0.08, 0.08, 0.5, Color(1, 0.85, 0.3), 0.0), 0.7))
				"pad":
					var pd = Style.cylinder(radius * 0.85, radius * 0.85, 0.18, col, 0.04)
					pd.position.y = 0.15
					vis.add_child(pd)
					var ar = Style.cylinder(0.0, 0.5, 0.7, Color(1, 1, 1), 0.0)
					ar.rotation_degrees = Vector3(-90, 0, 0)
					ar.position.y = 0.35
					vis.add_child(ar)
					vis.rotation.y = atan2(-p["dir"].x, -p["dir"].z)
				"watch":
					vis.add_child(_top(Style.cylinder(0.12, 0.2, 1.7, Color(0.55, 0.58, 0.7), 0.03), 0.85))
					vis.add_child(_top(Style.sphere(0.4, col, 1.0, 0.03), 1.9))
				"wind":
					var len = float(p["len"])
					var w = float(p["w"])
					vis.rotation.y = atan2(-p["dir"].x, -p["dir"].z)
					for i in 5:
						var st = Style.box(Vector3(w * 0.7, 0.04, 0.35), Color(0.85, 0.95, 1.0), 0.0)
						st.position = Vector3(0, 0.15 + 0.35 * float(i % 2), -len * 0.5 + len * float(i) / 4.0)
						st.set_meta("i", i)
						vis.add_child(st)
				"line":
					for a in [p["a"], p["b"]]:
						var mk = Style.cylinder(0.12, 0.2, 1.2, col, 0.03)
						add_child(mk)
						mk.global_position = a + Vector3(0, 0.6, 0)
					var seg = Vector3(p["b"]) - Vector3(p["a"])
					var bar = Style.box(Vector3(0.25, 0.25, seg.length()), col, 0.0)
					bar.material_override.set_shader_parameter("flash", 0.8)
					add_child(bar)
					bar.global_position = (Vector3(p["a"]) + Vector3(p["b"])) * 0.5 + Vector3(0, 0.7, 0)
					bar.rotation.y = atan2(-seg.x, -seg.z)
					vis.set_meta("bar", bar)
		"decoy":
			vis = BrawlerModel.new()
			add_child(vis)
			vis.build(String(p["id"]))
			vis.rotation.y = float(p.get("yaw", 0.0))


func _top(n, y: float):
	n.position.y = y
	return n


func _physics_process(delta: float) -> void:
	if done:
		return
	if owner_f == null or not is_instance_valid(owner_f):
		_expire()
		return
	age += delta
	armed = maxf(0.0, armed - delta)
	if age >= life:
		_expire()
		return
	if vis != null and kind == "wind":
		for c in vis.get_children():
			if c.has_meta("i"):
				c.position.z += delta * 7.0
				if c.position.z > float(p["len"]) * 0.5:
					c.position.z -= float(p["len"])
	if vis != null and kind == "burn":
		for c in vis.get_children():
			if c.has_meta("burn_i"):
				c.scale = Vector3(1.0, 0.7 + 0.5 * absf(sin(age * 9.0 + float(c.get_meta("burn_i")))), 1.0)
	if vis != null and kind == "watch":
		vis.rotation.y += delta * 1.5
	if vis != null and kind == "timebubble":
		for c in vis.get_children():
			if c.has_meta("hand"):
				c.rotation.y += delta * float(c.get_meta("hand")) * 1.2
	if kind == "timebubble":
		for pj in arena.get_tree().get_nodes_in_group("proj"):
			if pj.owner_f != null and is_instance_valid(pj.owner_f) and pj.owner_f.team != owner_f.team:
				var po = pj.global_position - global_position
				po.y = 0.0
				if po.length() < radius:
					pj.ts = 1.0 - float(p["pslow"])
	for f in arena.fighters:
		if not f.alive:
			continue
		var off = f.global_position - global_position
		off.y = 0.0
		match kind:
			"trail":
				if is_enemy_of(f) and off.length() < radius:
					f.reveal_t = maxf(f.reveal_t, 0.35)
			"cheese":
				if is_enemy_of(f) and off.length() < radius + Fighter.BODY_R * 0.3:
					f.apply_slow(0.3, float(p.get("slow", 0.45)))
					if p.has("dps") and float(used.get(f, -9.0)) < age - 0.5:
						used[f] = age
						f.take_damage(float(p["dps"]) * 0.5, owner_f)
			"burn":
				if is_enemy_of(f) and off.length() < radius + Fighter.BODY_R * 0.5 and float(used.get(f, -9.0)) < age - 0.5:
					used[f] = age
					f.take_damage(float(p["dps"]) * 0.5, owner_f)
			"watch":
				if is_enemy_of(f) and off.length() < radius:
					f.reveal_t = maxf(f.reveal_t, 0.35)
					f.mark_t = maxf(f.mark_t, 0.35)
			"trap", "shell":
				if armed <= 0.0 and is_enemy_of(f) and off.length() < radius * 0.75 + Fighter.BODY_R * 0.3:
					_trigger(f)
					return
			"pad":
				if f.team == owner_f.team and off.length() < radius and float(used.get(f, -9.0)) < age - 1.5 and f.dash == null:
					used[f] = age
					var d = Vector3(p["dir"])
					f.dash = {"dir": d, "left": float(p["dist"]), "total": float(p["dist"]), "speed": 24.0, "w": 0.0, "dmg": 0.0, "stun": 0.0, "hit": [], "hop": true}
					arena.burst(global_position + Vector3(0, 0.5, 0), Color(0.5, 1.0, 0.7), 8, 4.0)
			"wind":
				var d2 = Vector3(p["dir"])
				var along = off.dot(d2)
				var lat = (off - d2 * along).length()
				if absf(along) <= float(p["len"]) * 0.5 and lat <= float(p["w"]) * 0.5:
					if is_enemy_of(f):
						f.knock = d2 * 6.5
					elif f.team == owner_f.team:
						f.boost_t = maxf(f.boost_t, 0.4)
			"timebubble":
				if is_enemy_of(f) and off.length() < radius:
					f.apply_slow(0.3, float(p["slow"]))
			"portal":
				var mate = p.get("mate", null)
				if mate != null and is_instance_valid(mate) and not mate.done and off.length() < radius * 0.8 and float(used.get(f, -9.0)) < age - 1.6 and f.dash == null:
					used[f] = age
					mate.used[f] = mate.age
					f.global_position = arena.free_spot(mate.global_position + off.normalized() * (radius + 0.6) if off.length() > 0.1 else mate.global_position + Vector3(radius + 0.6, 0, 0))
					f.hist.clear()
					arena.burst(global_position + Vector3(0, 1.0, 0), p.get("col", Color.WHITE), 8, 4.0)
					arena.burst(mate.global_position + Vector3(0, 1.0, 0), mate.p.get("col", Color.WHITE), 8, 4.0)
			"line":
				pass
	if kind == "charge" and age >= float(p["fuse"]):
		_explode_charge()
		return
	if kind == "line":
		tick -= delta
		if tick <= 0.0:
			tick = 0.4
			var a = Vector3(p["a"])
			var b = Vector3(p["b"])
			for f in arena.fighters:
				if f.alive and is_enemy_of(f):
					if _dist_seg(f.global_position, a, b) < float(p["w"]) * 0.5 + Fighter.BODY_R * 0.6:
						f.take_damage(float(p["dmg"]), owner_f)
						arena.burst(f.global_position + Vector3(0, 1.0, 0), Color(1, 0.4, 0.8), 4, 3.0)
	if kind == "decoy" and vis != null:
		vis.position.y = 0.0


static func _dist_seg(pt: Vector3, a: Vector3, b: Vector3) -> float:
	var ab = b - a
	ab.y = 0.0
	var ap = pt - a
	ap.y = 0.0
	var t = clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (ap - ab * t).length()


func _trigger(f) -> void:
	done = true
	match kind:
		"trap":
			f.take_damage(float(p["dmg"]), owner_f)
			f.apply_slow(float(p["slow_t"]), float(p["slow"]))
			arena.floating_text(f.global_position + Vector3(0, 3.0, 0), "Langsam", Color(0.6, 1.0, 0.7))
		"shell":
			f.take_damage(float(p["dmg"]), owner_f)
			f.root_t = maxf(f.root_t, float(p["root"]))
			arena.floating_text(f.global_position + Vector3(0, 3.0, 0), "Gefangen", Color(1.0, 0.7, 0.8))
	arena.burst(global_position + Vector3(0, 0.5, 0), p.get("col", Color.WHITE), 10, 5.0)
	arena.sfx_at(global_position, "hit")
	_remove()


func _explode_charge() -> void:
	done = true
	var r = radius
	arena.add_shake(0.8)
	Sfx.play("slam")
	arena._flat_ring(global_position, r, Color(1.0, 0.6, 0.2), 0.2)
	arena.burst(global_position + Vector3(0, 0.6, 0), Color(1.0, 0.7, 0.3), 18, 7.0)
	if owner_f != null and is_instance_valid(owner_f):
		for f in arena.fighters:
			if f.alive and f.team != owner_f.team:
				var off = f.global_position - global_position
				off.y = 0.0
				if off.length() < r:
					f.take_damage(float(p["dmg"]), owner_f)
					f.knock = off.normalized() * 8.0
		arena._hit_blocks_in(global_position, r + 0.6, float(p["dmg"]) * float(p.get("block_mult", 4.0)), owner_f)
	_remove()


func hit_decoy(dmg: float) -> void:
	hp -= dmg
	arena.burst(global_position + Vector3(0, 1.0, 0), Color(1, 1, 1), 5, 3.0)
	if hp <= 0.0:
		done = true
		arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 14, 5.0)
		_remove()


func _expire() -> void:
	done = true
	_remove()


func _remove() -> void:
	arena.deploys.erase(self)
	queue_free()
