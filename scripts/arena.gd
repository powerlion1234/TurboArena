class_name Arena
extends Node3D
# Showdown: 1 Spieler gegen 5 Bots, Kisten mit Power-Wuerfeln, Buesche, schrumpfendes Gas

signal finished(place, kills)

var half = 25.0
var fighters = []
var player = null
var camera = null
var hud = null
var blocks = []
var bush_list = []
var cubes = []
var gas_mat = null
var gas_radius = 40.0
var match_time = 0.0
var frozen = false
var ended = false
var end_timer = -1.0
var end_place = 0
var shake = 0.0
var cam_pos = Vector3.ZERO
var follow = null
var aim_node = null
var vis_t = 0.0
var gas_tick = 0.0
var touch = false
var spawn_points = []
var warned_gas = false
var warned_final = false
var rng = RandomNumberGenerator.new()
var anim_t = 0.0


func _ready() -> void:
	rng.randomize()
	touch = DisplayServer.is_touchscreen_available()
	_build_world()
	_build_obstacles()
	_spawn_fighters()
	_build_hud()
	cam_pos = player.global_position
	follow = player


# ---------------- Aufbau ----------------

func _build_world() -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.55, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.95)
	env.ambient_light_energy = 0.75
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -32, 0)
	sun.light_energy = 1.05
	add_child(sun)

	var g = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(half * 2.0 + 6.0, half * 2.0 + 6.0)
	g.mesh = pm
	var gm = ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	g.material_override = gm
	add_child(g)

	var outer = MeshInstance3D.new()
	var om = PlaneMesh.new()
	om.size = Vector2(300, 300)
	outer.mesh = om
	outer.material_override = Style.toon(Color(0.12, 0.38, 0.4), 0.0)
	outer.position = Vector3(0, -0.05, 0)
	add_child(outer)

	var gas = MeshInstance3D.new()
	var gp = PlaneMesh.new()
	gp.size = Vector2(300, 300)
	gas.mesh = gp
	gas_mat = ShaderMaterial.new()
	gas_mat.shader = load("res://shaders/gas.gdshader")
	gas_mat.set_shader_parameter("radius", 40.0)
	gas.material_override = gas_mat
	gas.position = Vector3(0, 0.08, 0)
	add_child(gas)

	camera = Camera3D.new()
	camera.fov = 40.0
	camera.far = 220.0
	camera.rotation_degrees = Vector3(-54.9, 0, 0)
	add_child(camera)
	camera.make_current()

	aim_node = Node3D.new()
	aim_node.visible = false
	add_child(aim_node)
	var qm = QuadMesh.new()
	qm.size = Vector2(0.9, 10.0)
	var am = StandardMaterial3D.new()
	am.albedo_color = Color(1, 1, 1, 0.35)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	var aq = MeshInstance3D.new()
	aq.mesh = qm
	aq.material_override = am
	aq.rotation_degrees = Vector3(-90, 0, 0)
	aq.position = Vector3(0, 0.06, -5.0)
	aim_node.add_child(aq)


func _build_obstacles() -> void:
	spawn_points.clear()
	var a0 = rng.randf() * TAU
	for i in 6:
		var a = a0 + TAU * float(i) / 6.0
		spawn_points.append(Vector3(cos(a), 0, sin(a)) * 19.0)
	_build_border()

	var made = 0
	var tries = 0
	while made < 13 and tries < 250:
		tries += 1
		var p = _rand_pos()
		var horizontal = rng.randf() < 0.5
		var size = Vector3(5.0, 1.6, 1.3) if horizontal else Vector3(1.3, 1.6, 5.0)
		if not _spot_free(p, size.x * 0.5 + 1.0, size.z * 0.5 + 1.0):
			continue
		_add_block(p, size, Color(0.56, 0.5, 0.66), "rock")
		made += 1
		if rng.randf() < 0.45:
			var q = p
			var s2 = Vector3.ZERO
			if horizontal:
				q = p + Vector3(size.x * 0.5 - 0.65, 0, 2.4)
				s2 = Vector3(1.3, 1.6, 3.5)
			else:
				q = p + Vector3(2.4, 0, size.z * 0.5 - 0.65)
				s2 = Vector3(3.5, 1.6, 1.3)
			if _spot_free(q, s2.x * 0.5 + 0.3, s2.z * 0.5 + 0.3):
				_add_block(q, s2, Color(0.56, 0.5, 0.66), "rock")

	made = 0
	tries = 0
	while made < 12 and tries < 250:
		tries += 1
		var p = _rand_pos()
		if not _spot_free(p, 2.2, 2.2):
			continue
		var n = rng.randi_range(2, 4)
		var offs = [Vector3(0, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(1.4, 0, 1.4)]
		offs.shuffle()
		for i in n:
			_add_block(p + offs[i], Vector3(1.3, 1.3, 1.3), Color(0.82, 0.58, 0.28), "crate", 2600.0)
		made += 1

	made = 0
	tries = 0
	while made < 9 and tries < 250:
		tries += 1
		var p = _rand_pos()
		if not _spot_free(p, 2.8, 2.8):
			continue
		var too_close = false
		for b in bush_list:
			if b["pos"].distance_to(p) < 5.5:
				too_close = true
		if too_close:
			continue
		_add_bush(p)
		made += 1


func _rand_pos() -> Vector3:
	var lim = half - 4.0
	return Vector3(rng.randf_range(-lim, lim), 0, rng.randf_range(-lim, lim))


func _spot_free(p: Vector3, hx: float, hz: float) -> bool:
	for s in spawn_points:
		if Vector2(s.x - p.x, s.z - p.z).length() < 4.5 + maxf(hx, hz) * 0.5:
			return false
	for b in blocks:
		var bh = b["half"]
		var bp = b["pos"]
		if absf(p.x - bp.x) < hx + bh.x and absf(p.z - bp.z) < hz + bh.y:
			return false
	return true


func _build_border() -> void:
	var t = 2.0
	var h = 1.8
	var l = half * 2.0 + t * 2.0
	_add_block(Vector3(0, 0, -half - t * 0.5), Vector3(l, h, t), Color(0.18, 0.5, 0.25), "border")
	_add_block(Vector3(0, 0, half + t * 0.5), Vector3(l, h, t), Color(0.18, 0.5, 0.25), "border")
	_add_block(Vector3(-half - t * 0.5, 0, 0), Vector3(t, h, l), Color(0.18, 0.5, 0.25), "border")
	_add_block(Vector3(half + t * 0.5, 0, 0), Vector3(t, h, l), Color(0.18, 0.5, 0.25), "border")


func _add_block(pos: Vector3, size: Vector3, color: Color, kind: String, hp: float = 0.0):
	var body = StaticBody3D.new()
	body.position = pos + Vector3(0, size.y * 0.5, 0)
	var cs = CollisionShape3D.new()
	var shp = BoxShape3D.new()
	shp.size = size
	cs.shape = shp
	body.add_child(cs)
	var ol = Style.env_outline()
	body.add_child(Style.box(size, color, ol))
	if kind == "rock" or kind == "border":
		var cap = Style.box(Vector3(size.x * 0.94, 0.24, size.z * 0.94), color.lightened(0.22), ol)
		cap.position = Vector3(0, size.y * 0.5, 0)
		body.add_child(cap)
	elif kind == "crate":
		var band = color.darkened(0.35)
		body.add_child(Style.box(Vector3(size.x + 0.06, size.y * 0.2, size.z + 0.06), band, 0.0))
		body.add_child(Style.box(Vector3(size.x * 0.2, size.y + 0.06, size.z + 0.06), band, 0.0))
	add_child(body)
	var entry = {"pos": pos, "half": Vector2(size.x * 0.5, size.z * 0.5), "kind": kind, "hp": hp, "node": body}
	blocks.append(entry)
	return entry


func _add_bush(p: Vector3) -> void:
	var ol = Style.env_outline()
	for i in 6:
		var a = rng.randf() * TAU
		var r = rng.randf() * 1.5
		var col = Color(0.22, 0.62, 0.3).lightened(rng.randf() * 0.15)
		var s = Style.sphere(rng.randf_range(0.75, 1.0), col, 0.85, ol)
		s.position = p + Vector3(cos(a) * r, 0.5, sin(a) * r)
		add_child(s)
	bush_list.append({"pos": p, "r": 2.4})


func _spawn_fighters() -> void:
	var names = ["Blitz", "Nova", "Kuro", "Fenn", "Tiko", "Rex", "Luna", "Pico"]
	names.shuffle()
	for i in 6:
		var f = Fighter.new()
		var is_p = (i == 0)
		var bid = Game.selected if is_p else Game.order[rng.randi() % Game.order.size()]
		add_child(f)
		f.setup(self, bid, is_p, "Du" if is_p else names[i])
		f.position = spawn_points[i]
		f.face_dir = (-spawn_points[i]).normalized()
		f.model.rotation.y = atan2(-f.face_dir.x, -f.face_dir.z)
		if is_p:
			player = f
		else:
			f.goal = Vector3.ZERO
		fighters.append(f)
	var rg = float(player.data["range"])
	for c in aim_node.get_children():
		if c is MeshInstance3D:
			c.mesh.size = Vector2(0.9, rg)
			c.position = Vector3(0, 0.06, -rg * 0.5)


func _build_hud() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.arena = self
	hud.camera = camera
	layer.add_child(hud)
	hud.attack_released.connect(_on_attack)
	hud.super_pressed.connect(_on_super)
	hud.quit_match.connect(_on_quit)
	hud.show_banner("LOS GEHT'S!")


# ---------------- Abfragen ----------------

func block_at(p: Vector3):
	for b in blocks:
		var h = b["half"]
		var bp = b["pos"]
		if absf(p.x - bp.x) < h.x and absf(p.z - bp.z) < h.y:
			return b
	return null


func line_clear(a: Vector3, b: Vector3) -> bool:
	var d = a.distance_to(b)
	var n = int(d / 0.8)
	for i in range(1, n):
		var p = a.lerp(b, float(i) / float(n))
		if block_at(p) != null:
			return false
	return true


func in_bush(p: Vector3) -> bool:
	for b in bush_list:
		if Vector2(p.x - b["pos"].x, p.z - b["pos"].z).length() < b["r"]:
			return true
	return false


func can_see(a, b) -> bool:
	var d = a.global_position.distance_to(b.global_position)
	if in_bush(b.global_position) and d > 5.5:
		return false
	return line_clear(a.global_position, b.global_position)


func alive_count() -> int:
	var n = 0
	for f in fighters:
		if f.alive:
			n += 1
	return n


func nearest_cube(pos: Vector3, maxd: float):
	var best = null
	var bd = maxd
	for c in cubes:
		var d = Vector2(c.position.x - pos.x, c.position.z - pos.z).length()
		if d < bd:
			bd = d
			best = c.position
	return best


func nearest_crate(pos: Vector3, maxd: float):
	var best = null
	var bd = maxd
	for b in blocks:
		if b["kind"] != "crate":
			continue
		var d = Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length()
		if d < bd:
			bd = d
			best = b["pos"]
	return best


func _any_alive():
	for f in fighters:
		if f.alive:
			return f
	return null


func _auto_target(src):
	var best = null
	var bd = float(src.data["range"]) + 3.0
	for f in fighters:
		if f == src or not f.alive or not f.visible:
			continue
		var d = f.global_position.distance_to(src.global_position)
		if d < bd:
			bd = d
			best = f
	return best


# ---------------- Effekte ----------------

func add_shake(v: float) -> void:
	shake = maxf(shake, v)


func sfx_at(pos: Vector3, sname: String, base: float = -3.0) -> void:
	var ref = Vector3.ZERO
	if follow != null:
		ref = follow.global_position
	var d = pos.distance_to(ref)
	if d > 32.0:
		return
	Sfx.play(sname, base - d * 0.6, randf_range(0.93, 1.07))


func spawn_projectile(src, pos: Vector3, dir: Vector3, spd: float, dm: float, dist: float, prc: bool, c: Color, sz: float) -> void:
	var p = Projectile.new()
	p.setup(self, src, pos, dir, spd, dm, dist, prc, c, sz)
	add_child(p)


func burst(pos: Vector3, color: Color, count: int = 6, spd: float = 3.0) -> void:
	for i in count:
		var s = Style.sphere(0.13, color, 1.0, 0.0)
		s.position = pos
		add_child(s)
		var a = randf() * TAU
		var tgt = pos + Vector3(cos(a), randf() * 1.2, sin(a)) * randf_range(0.5, 1.0) * spd * 0.35
		var tw = create_tween()
		tw.set_parallel(true)
		tw.tween_property(s, "position", tgt, 0.3)
		tw.tween_property(s, "scale", Vector3(0.05, 0.05, 0.05), 0.3)
		tw.finished.connect(s.queue_free)


func floating_text(pos: Vector3, text: String, color: Color, big: bool = false) -> void:
	var l = Label3D.new()
	l.text = text
	l.font_size = 64 if big else 44
	l.pixel_size = 0.012
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.05, 0.15)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	add_child(l)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y + 1.4, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.finished.connect(l.queue_free)


func slam(src, pos: Vector3, radius: float, dmg: float) -> void:
	add_shake(0.9)
	Sfx.play("slam")
	var ring = Style.cylinder(radius, radius, 0.1, Color(1.0, 0.75, 0.3), 0.0)
	ring.position = pos + Vector3(0, 0.12, 0)
	ring.scale = Vector3(0.2, 1, 0.2)
	add_child(ring)
	var tw = create_tween()
	tw.tween_property(ring, "scale", Vector3(1, 1, 1), 0.25)
	tw.tween_property(ring, "scale", Vector3(1.1, 0.01, 1.1), 0.15)
	tw.finished.connect(ring.queue_free)
	burst(pos + Vector3(0, 0.5, 0), Color(0.85, 0.7, 0.45), 14, 7.0)
	for f in fighters:
		if f == src or not f.alive:
			continue
		var off = f.global_position - pos
		off.y = 0.0
		if off.length() < radius:
			f.take_damage(dmg, src)
			if f.alive:
				f.knock = off.normalized() * 14.0
				f.stun = 0.35
	for b in blocks.duplicate():
		if b["kind"] == "crate" and Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length() < radius:
			hit_block(b, dmg, src)


func hit_block(b, dmg: float, src) -> void:
	if b["kind"] != "crate":
		return
	b["hp"] -= dmg
	if b["hp"] <= 0.0:
		_destroy_crate(b)
		return
	var n = b["node"]
	var old = b.get("tw")
	if old != null and old.is_valid():
		old.kill()
	var tw = create_tween()
	tw.tween_property(n, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
	tw.tween_property(n, "scale", Vector3.ONE, 0.08)
	b["tw"] = tw


func _destroy_crate(b) -> void:
	blocks.erase(b)
	var old = b.get("tw")
	if old != null and old.is_valid():
		old.kill()
	b["node"].queue_free()
	burst(b["pos"] + Vector3(0, 0.7, 0), Color(0.82, 0.58, 0.28), 10, 5.0)
	sfx_at(b["pos"], "crate")
	spawn_cube(b["pos"])
	if rng.randf() < 0.3:
		spawn_cube(b["pos"])


func spawn_cube(pos: Vector3) -> void:
	var n = Node3D.new()
	n.position = Vector3(pos.x + rng.randf_range(-0.7, 0.7), 0, pos.z + rng.randf_range(-0.7, 0.7))
	var vis = Style.box(Vector3(0.55, 0.55, 0.55), Color(0.35, 0.95, 0.45), 0.035)
	vis.position = Vector3(0, 0.9, 0)
	n.add_child(vis)
	var sh = Style.blob_shadow(0.4, 0.25)
	sh.position = Vector3(0, 0.04, 0)
	n.add_child(sh)
	n.set_meta("vis", vis)
	add_child(n)
	cubes.append(n)


func on_fighter_died(f, killer) -> void:
	burst(f.global_position + Vector3(0, 1.0, 0), f.data["color"], 14, 6.0)
	for i in 1 + f.power:
		spawn_cube(f.global_position)
	var kname = ""
	if killer != null and killer != f:
		kname = killer.display_name
		hud.add_feed("%s besiegt %s" % [kname, f.display_name], Color(1, 1, 1))
	else:
		hud.add_feed("%s hat das Gas erwischt" % f.display_name, Color(0.6, 1.0, 0.4))
	if f == player:
		Sfx.play("lose")
		hud.show_banner("BESIEGT")
		if killer != null and killer.alive:
			follow = killer
		else:
			follow = _any_alive()
	elif follow == f:
		follow = _any_alive()


# ---------------- Eingabe ----------------

func _key_vec() -> Vector2:
	var v = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v


func _unhandled_input(event) -> void:
	if touch or player == null or not player.alive or frozen:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var from = camera.project_ray_origin(event.position)
		var dn = camera.project_ray_normal(event.position)
		var hit = Plane(Vector3.UP, 0.0).intersects_ray(from, dn)
		if hit != null:
			var d = hit - player.global_position
			d.y = 0.0
			player.shoot(d)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_on_super()


func _on_attack(vec: Vector2, tapped: bool) -> void:
	if player == null or not player.alive or frozen:
		return
	var dir = Vector3.ZERO
	if tapped:
		var t = _auto_target(player) if Game.auto_aim else null
		if t != null:
			dir = t.global_position - player.global_position
		else:
			dir = player.face_dir
	else:
		dir = Vector3(vec.x, 0, vec.y)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = player.face_dir
	player.shoot(dir.normalized())


func _on_super() -> void:
	if player == null or not player.alive or frozen:
		return
	var dir = player.face_dir
	var t = _auto_target(player)
	if t != null:
		dir = t.global_position - player.global_position
	if hud.aiming and hud.aim_vec.length() > 0.25:
		dir = Vector3(hud.aim_vec.x, 0, hud.aim_vec.y)
	player.do_super(dir)


func _on_quit() -> void:
	if ended:
		return
	ended = true
	finished.emit(alive_count(), player.kills)


# ---------------- Spielschleife ----------------

func _update_gas(delta: float) -> void:
	if match_time < 12.0:
		gas_radius = 36.0
	else:
		gas_radius = lerpf(36.0, 4.5, clampf((match_time - 12.0) / 120.0, 0.0, 1.0))
	gas_mat.set_shader_parameter("radius", gas_radius)
	if match_time > 12.0 and not warned_gas:
		warned_gas = true
		hud.show_banner("DAS GAS KOMMT!")
	gas_tick -= delta
	if gas_tick <= 0.0:
		gas_tick = 0.5
		var dmg = 320.0 + 90.0 * floor(match_time / 30.0)
		for f in fighters:
			if f.alive and Vector2(f.global_position.x, f.global_position.z).length() > gas_radius:
				f.take_damage(dmg, null)


func _update_visibility() -> void:
	var viewer = player
	if not player.alive and follow != null:
		viewer = follow
	for f in fighters:
		if f == viewer or not f.alive:
			continue
		var hidden = false
		if in_bush(f.global_position) and f.global_position.distance_to(viewer.global_position) > 5.5:
			hidden = true
		f.visible = not hidden


func _collect_cubes() -> void:
	for i in range(cubes.size() - 1, -1, -1):
		var c = cubes[i]
		for f in fighters:
			if not f.alive:
				continue
			if Vector2(f.global_position.x - c.position.x, f.global_position.z - c.position.z).length() < 1.3:
				f.add_cube()
				c.queue_free()
				cubes.remove_at(i)
				break


func _physics_process(delta: float) -> void:
	if ended:
		return
	if not frozen:
		match_time += delta
		_update_gas(delta)
	_collect_cubes()
	vis_t -= delta
	if vis_t <= 0.0:
		vis_t = 0.1
		_update_visibility()
	if player.alive and not frozen:
		var v = hud.move_vec + _key_vec()
		if v.length() > 1.0:
			v = v.normalized()
		player.move_dir = Vector3(v.x, 0, v.y)
		if hud.aiming and hud.aim_vec.length() > 0.2:
			player.face_dir = Vector3(hud.aim_vec.x, 0, hud.aim_vec.y).normalized()
		elif v.length() > 0.15:
			player.face_dir = Vector3(v.x, 0, v.y).normalized()
	else:
		player.move_dir = Vector3.ZERO
	_check_end(delta)


func _check_end(delta: float) -> void:
	var alive = alive_count()
	if end_timer < 0.0:
		if not player.alive:
			end_place = alive + 1
			end_timer = 2.4
		elif alive <= 1:
			end_place = 1
			frozen = true
			end_timer = 2.8
			hud.show_banner("SIEG!")
			Sfx.play("win")
		elif alive == 2 and not warned_final:
			warned_final = true
			hud.show_banner("FINALE!")
	else:
		end_timer -= delta
		if end_timer <= 0.0:
			ended = true
			finished.emit(end_place, player.kills)


func _process(delta: float) -> void:
	anim_t += delta
	if follow != null and not follow.alive and not player.alive:
		var nf = _any_alive()
		if nf != null:
			follow = nf
	var tgt = follow.global_position if follow != null else Vector3.ZERO
	cam_pos = cam_pos.lerp(tgt, clampf(delta * 9.0, 0.0, 1.0))
	var lim = half - 3.0
	var cp = Vector3(clampf(cam_pos.x, -lim, lim), 0, clampf(cam_pos.z, -lim, lim))
	shake = maxf(0.0, shake - delta * 2.5)
	var so = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake * 0.3
	camera.position = cp + Vector3(0, 12.8, 9.0) + so
	for c in cubes:
		var v = c.get_meta("vis")
		v.rotation.y += delta * 2.2
		v.position.y = 0.9 + sin(anim_t * 3.0 + c.position.x) * 0.15
	var show = hud != null and hud.aiming and hud.aim_vec.length() > 0.2 and player.alive
	aim_node.visible = show
	if show:
		aim_node.position = player.global_position
		var d = Vector3(hud.aim_vec.x, 0, hud.aim_vec.y)
		aim_node.rotation.y = atan2(-d.x, -d.z)
