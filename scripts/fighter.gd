class_name Fighter
extends CharacterBody3D
# Spieler und Bots. Der Spieler wird von der Arena gesteuert (move_dir/face_dir), Bots denken selbst.

var arena = null
var id = "bolt"
var data = {}
var display_name = ""
var is_player = false
var alive = true
var base_hp = 3000.0
var hp = 3000.0
var max_hp = 3000.0
var ammo = 3.0
var power = 0
var charge = 0.0
var kills = 0
var model = null
var move_dir = Vector3.ZERO
var face_dir = Vector3(0, 0, -1)
var knock = Vector3.ZERO
var stun = 0.0
var boost_t = 0.0
var last_hit_by = null

# Bot-Zustand
var think_t = 0.0
var target = null
var crate_t = null
var goal = Vector3.ZERO
var strafe_sign = 1.0
var shoot_cd = 1.0
var low_hp = false


func setup(p_arena, p_id: String, p_player: bool, p_name: String) -> void:
	arena = p_arena
	id = p_id
	data = Game.BRAWLERS[p_id]
	is_player = p_player
	display_name = p_name
	base_hp = float(data["hp"])
	hp = base_hp
	max_hp = base_hp
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	model = BrawlerModel.new()
	add_child(model)
	model.build(id)
	think_t = randf() * 0.3
	shoot_cd = 0.8 + randf()


func damage_mult() -> float:
	return 1.0 + 0.1 * float(power)


func _physics_process(delta: float) -> void:
	if not alive or arena == null:
		return
	stun = maxf(0.0, stun - delta)
	boost_t = maxf(0.0, boost_t - delta)
	var reload_time = float(data["reload"])
	if boost_t > 0.0:
		reload_time /= 2.2
	if ammo < 3.0:
		ammo = minf(3.0, ammo + delta / reload_time)
	if not is_player and not arena.frozen:
		_bot_logic(delta)
	var spd = float(data["speed"])
	if boost_t > 0.0:
		spd *= 1.45
	var dir = move_dir
	if stun > 0.0 or arena.frozen:
		dir = Vector3.ZERO
	velocity = dir * spd + knock
	knock = knock.move_toward(Vector3.ZERO, 36.0 * delta)
	move_and_slide()
	position.y = 0.0
	var lim = arena.half - 0.7
	position.x = clampf(position.x, -lim, lim)
	position.z = clampf(position.z, -lim, lim)
	var fd = face_dir
	if fd.length() > 0.01:
		var target_y = atan2(-fd.x, -fd.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_y, clampf(16.0 * delta, 0.0, 1.0))
	model.speed_factor = lerpf(model.speed_factor, clampf(dir.length(), 0.0, 1.0), clampf(10.0 * delta, 0.0, 1.0))


func shoot(dir: Vector3) -> bool:
	if not alive or stun > 0.0 or ammo < 1.0:
		return false
	dir.y = 0.0
	if dir.length() < 0.001:
		dir = face_dir
	dir = dir.normalized()
	ammo -= 1.0
	face_dir = dir
	var n = int(data["count"])
	var spread = float(data["spread"])
	var mult = damage_mult()
	for i in n:
		var ang = 0.0
		if n > 1:
			ang = deg_to_rad(lerpf(-spread * 0.5, spread * 0.5, float(i) / float(n - 1)))
		var d = dir.rotated(Vector3.UP, ang)
		arena.spawn_projectile(self, global_position + Vector3(0, 1.1, 0) + d * 0.9, d, float(data["pspeed"]), float(data["damage"]) * mult, float(data["range"]), bool(data["pierce"]), data["proj_color"], float(data["psize"]))
	model.kick = 1.0
	arena.sfx_at(global_position, "shoot", -5.0)
	return true


func do_super(dir: Vector3) -> bool:
	if not alive or stun > 0.0 or charge < 100.0:
		return false
	dir.y = 0.0
	if dir.length() < 0.001:
		dir = face_dir
	dir = dir.normalized()
	face_dir = dir
	charge = 0.0
	var mult = damage_mult()
	var origin = global_position + Vector3(0, 1.1, 0)
	match String(data["super"]):
		"ring":
			for i in 12:
				var d = Vector3(0, 0, -1).rotated(Vector3.UP, TAU * float(i) / 12.0)
				arena.spawn_projectile(self, origin + d, d, 17.0, 900.0 * mult, 10.0, false, data["proj_color"], 0.34)
		"slam":
			arena.slam(self, global_position, 5.2, 2000.0 * mult)
		"beam":
			arena.spawn_projectile(self, origin + dir, dir, 34.0, 2300.0 * mult, 22.0, true, Color(1.0, 0.55, 1.0), 0.7)
		"boost":
			boost_t = 4.5
			ammo = 3.0
			heal(900.0)
	model.kick = 1.5
	arena.sfx_at(global_position, "super", -2.0)
	return true


func add_charge(amount: float) -> void:
	charge = minf(100.0, charge + amount)


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	arena.floating_text(global_position + Vector3(0, 2.4, 0), "+" + str(int(amount)), Color(0.4, 1.0, 0.5))


func add_cube() -> void:
	power += 1
	max_hp = base_hp * (1.0 + 0.1 * float(power))
	hp = minf(max_hp, hp + base_hp * 0.1)
	arena.floating_text(global_position + Vector3(0, 2.6, 0), "+1 Power", Color(0.5, 1.0, 0.55), true)
	arena.sfx_at(global_position, "pickup", -2.0)


func take_damage(amount: float, source) -> void:
	if not alive:
		return
	hp -= amount
	if source != null and source != self:
		last_hit_by = source
		source.add_charge(amount / 38.0)
	model.hit_flash()
	var col = Color(1.0, 0.9, 0.3)
	if is_player:
		col = Color(1.0, 0.4, 0.4)
		arena.add_shake(0.45)
		Sfx.play("hurt", -3.0)
	arena.floating_text(global_position + Vector3(0, 2.4, 0), str(int(amount)), col)
	if hp <= 0.0:
		die(source if source != null else last_hit_by)


func die(killer) -> void:
	alive = false
	hp = 0.0
	collision_layer = 0
	move_dir = Vector3.ZERO
	arena.on_fighter_died(self, killer)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(model, "scale", Vector3(1.3, 0.05, 1.3), 0.35)
	tw.tween_property(model, "rotation:y", model.rotation.y + 3.0, 0.35)
	tw.chain().tween_callback(func(): visible = false)


# ---------------- Bot-KI ----------------

func _bot_think() -> void:
	low_hp = hp < max_hp * 0.3
	if randf() < 0.35:
		strafe_sign = -strafe_sign
	var best = null
	var bd = 9999.0
	for f in arena.fighters:
		if f == self or not f.alive:
			continue
		if not arena.can_see(self, f):
			continue
		var d = f.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = f
	target = null
	if best != null and bd < 16.0:
		target = best
	crate_t = null
	var pos = global_position
	var safe = arena.gas_radius
	if Vector2(pos.x, pos.z).length() > safe - 4.0:
		goal = Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
		return
	if target != null and not low_hp:
		return
	var cube = arena.nearest_cube(pos, 18.0)
	if cube != null:
		goal = cube
		return
	if target != null:
		return
	var cr = arena.nearest_crate(pos, 16.0)
	if cr != null:
		crate_t = cr
		goal = cr
		return
	if goal.distance_to(pos) < 2.0 or randf() < 0.1:
		var a = randf() * TAU
		var r = randf_range(2.0, maxf(3.0, safe - 5.0))
		goal = Vector3(cos(a), 0, sin(a)) * r


func _avoid(desired: Vector3) -> Vector3:
	if desired.length() < 0.05:
		return desired
	var d = desired.normalized()
	var p = global_position
	if arena.block_at(p + d * 1.5) == null and arena.block_at(p + d * 0.8) == null:
		return d
	for a in [0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		var nd = d.rotated(Vector3.UP, a)
		if arena.block_at(p + nd * 1.5) == null:
			return nd
	return d.rotated(Vector3.UP, 1.6)


func _bot_logic(delta: float) -> void:
	think_t -= delta
	shoot_cd -= delta
	if think_t <= 0.0:
		think_t = 0.2 + randf() * 0.2
		_bot_think()
	var desired = Vector3.ZERO
	var rng_d = float(data["range"])
	if target != null and target.alive:
		var to_t = target.global_position - global_position
		to_t.y = 0.0
		var d = to_t.length()
		var dirt = to_t / maxf(d, 0.01)
		var ideal = rng_d * 0.62
		var side = Vector3(-dirt.z, 0, dirt.x) * strafe_sign
		if low_hp:
			desired = -dirt * 0.8 + side * 0.5
		elif d > ideal + 1.5:
			desired = dirt + side * 0.35
		elif d < ideal - 2.0:
			desired = -dirt * 0.8 + side * 0.6
		else:
			desired = side
		face_dir = dirt
		if d <= rng_d * 0.97 and shoot_cd <= 0.0 and ammo >= 1.0:
			if arena.line_clear(global_position, target.global_position):
				var err = deg_to_rad(randf_range(-9.0, 9.0))
				shoot(dirt.rotated(Vector3.UP, err))
				shoot_cd = 0.45 + randf() * 0.5
		if charge >= 100.0 and d < float(data["super_range"]):
			do_super(dirt)
	elif crate_t != null:
		var to_c = crate_t - global_position
		to_c.y = 0.0
		var dc = to_c.length()
		if dc > 0.01:
			face_dir = to_c / dc
		if dc < rng_d * 0.8:
			desired = Vector3.ZERO
			if shoot_cd <= 0.0 and ammo >= 1.0:
				shoot(face_dir)
				shoot_cd = 0.6
		else:
			desired = face_dir
	else:
		var to_g = goal - global_position
		to_g.y = 0.0
		if to_g.length() > 1.0:
			desired = to_g.normalized()
			face_dir = desired
	if Vector2(global_position.x, global_position.z).length() > arena.gas_radius - 0.5:
		var back = -global_position
		back.y = 0.0
		desired = back.normalized()
	desired = _avoid(desired)
	move_dir = desired.normalized() if desired.length() > 0.05 else Vector3.ZERO
