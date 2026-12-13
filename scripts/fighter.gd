class_name Fighter
extends CharacterBody3D
# Spieler und Bots. Der Spieler wird von der Arena gesteuert (move_dir/face_dir), Bots denken über BotBrain.
# Angriffs- und Super-Geometrie kommt aus attack_lanes() / make_super_spec(): Vorschau UND Wirkung nutzen dieselben Daten.

const BODY_R = 0.72
const MUZZLE = 0.9
const REGEN_DELAY = 3.0
const REGEN_RATE = 0.12

var arena = null
var id = "bolt"
var data = {}
var display_name = ""
var is_player = false
var alive = true
var team = 0
var base_hp = 3000.0
var hp = 3000.0
var max_hp = 3000.0
var ammo = 3.0
var power = 0
var gems = 0
var charge = 0.0
var kills = 0
var damage_done = 0.0
var model = null
var move_dir = Vector3.ZERO
var face_dir = Vector3(0, 0, -1)
var knock = Vector3.ZERO
var stun = 0.0
var shield_t = 0.0
var shield_reduce = 0.0
var shield_vis = null
var boost_t = 0.0
var invuln = 0.0
var last_hit_by = null
var since_hit = 99.0
var regen_active = false
var dash = null
var brain = null
var hist = []
var hist_t = 0.0
var die_tween = null
var hrole = "att"


func setup(p_arena, p_id: String, p_player: bool, p_name: String, p_team: int = 0) -> void:
	arena = p_arena
	id = p_id
	data = Game.BRAWLERS[p_id]
	is_player = p_player
	display_name = p_name
	team = p_team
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
	model.spawn_pop()
	if not p_player:
		brain = BotBrain.new(self, arena, Game.DIFFS[Game.difficulty])


func damage_mult() -> float:
	return 1.0 + 0.1 * float(power)


func sup() -> Dictionary:
	return data["sup"]


func is_enemy(o) -> bool:
	return o != null and o != self and o.team != team


# ---------------- Geometrie (gemeinsam für Vorschau und Wirkung) ----------------

static func fan_lanes(origin: Vector3, dir: Vector3, n: int, total_deg: float, length: float, w: float, ring: bool) -> Array:
	var lanes = []
	for i in n:
		var ang = 0.0
		if ring:
			ang = TAU * float(i) / float(n)
		elif n > 1:
			ang = deg_to_rad(lerpf(-total_deg * 0.5, total_deg * 0.5, float(i) / float(n - 1)))
		var d = dir.rotated(Vector3.UP, ang)
		lanes.append({"o": origin + d * MUZZLE, "d": d, "len": length, "w": w})
	return lanes


func _norm_dir(dir: Vector3) -> Vector3:
	dir.y = 0.0
	if dir.length() < 0.001:
		dir = face_dir
	return dir.normalized()


func lane_width(psize: float) -> float:
	return 2.0 * (BODY_R + psize)


func attack_lanes(dir: Vector3) -> Array:
	dir = _norm_dir(dir)
	var o = global_position
	o.y = 0.0
	return fan_lanes(o, dir, int(data["count"]), float(data["spread"]), float(data["range"]), lane_width(float(data["psize"])), false)


func make_super_spec(dir: Vector3, dist: float = 0.0) -> Dictionary:
	dir = _norm_dir(dir)
	var s = sup()
	var pos = global_position
	pos.y = 0.0
	var spec = {"type": String(s["type"]), "lanes": [], "circle": null, "ring": null, "dir": dir}
	match String(s["type"]):
		"ring":
			spec["lanes"] = fan_lanes(pos, dir, int(s["n"]), 360.0, float(s["range"]), lane_width(float(s["psize"])), true)
		"cone":
			spec["lanes"] = fan_lanes(pos, dir, int(s["n"]), float(s["angle"]), float(s["range"]), lane_width(float(s["psize"])), false)
		"beam":
			spec["lanes"] = fan_lanes(pos, dir, 1, 0.0, float(s["range"]), lane_width(float(s["psize"])), false)
		"slam", "heal", "boost", "shield":
			spec["circle"] = {"c": pos, "r": float(s["radius"])}
		"dash":
			spec["lanes"] = [{"o": pos, "d": dir, "len": float(s["range"]), "w": float(s["width"])}]
		"bomb", "pull":
			var dd = clampf(dist, 0.0, float(s["range"]))
			spec["circle"] = {"c": pos + dir * dd, "r": float(s["radius"])}
			spec["ring"] = {"c": pos, "r": float(s["range"])}
	return spec


func super_needs_aim_point() -> bool:
	return ["bomb", "pull"].has(String(sup()["type"]))


func super_is_self_area() -> bool:
	return ["slam", "heal", "boost", "shield"].has(String(sup()["type"]))


func super_color() -> Color:
	match String(sup()["type"]):
		"heal", "boost":
			return Color(0.4, 1.0, 0.55)
		"shield":
			return Color(0.45, 0.9, 1.0)
		"pull":
			return Color(0.85, 0.5, 1.0)
		"slam":
			return Color(1.0, 0.75, 0.3)
	return Color(data["proj_color"]).lightened(0.2)


# ---------------- Physik ----------------

func _physics_process(delta: float) -> void:
	if not alive or arena == null:
		return
	stun = maxf(0.0, stun - delta)
	boost_t = maxf(0.0, boost_t - delta)
	if shield_t > 0.0:
		shield_t = maxf(0.0, shield_t - delta)
	_update_shield_vis()
	invuln = maxf(0.0, invuln - delta)
	hist_t -= delta
	if hist_t <= 0.0:
		hist_t = 0.05
		hist.append(global_position)
		if hist.size() > 40:
			hist.pop_front()
	_update_regen(delta)
	var reload_time = float(data["reload"])
	if boost_t > 0.0:
		reload_time /= 2.2
	if ammo < 3.0:
		ammo = minf(3.0, ammo + delta / reload_time)
	if brain != null and not arena.frozen:
		brain.update(delta)
	var spd = float(data["speed"])
	if boost_t > 0.0:
		spd *= 1.45
	var dir = move_dir
	if stun > 0.0 or arena.frozen:
		dir = Vector3.ZERO
	if dash != null:
		_dash_step(delta)
	else:
		velocity = dir * spd + knock
	knock = knock.move_toward(Vector3.ZERO, 36.0 * delta)
	var before = global_position
	move_and_slide()
	position.y = 0.0
	var lim = arena.half - 0.7
	position.x = clampf(position.x, -lim, lim)
	position.z = clampf(position.z, -lim, lim)
	if dash != null:
		dash["left"] -= global_position.distance_to(before)
		if global_position.distance_to(before) < 0.2 * delta * float(dash["speed"]) or dash["left"] <= 0.0:
			dash = null
			velocity = Vector3.ZERO
	var fd = face_dir
	if fd.length() > 0.01:
		var target_y = atan2(-fd.x, -fd.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_y, clampf(16.0 * delta, 0.0, 1.0))
	model.speed_factor = lerpf(model.speed_factor, clampf(dir.length(), 0.0, 1.0) if dash == null else 1.0, clampf(10.0 * delta, 0.0, 1.0))


func _update_shield_vis() -> void:
	if shield_t > 0.0 and shield_vis == null:
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.9, 1.0, 0.28)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var sm = SphereMesh.new()
		sm.radius = 1.25
		sm.height = 2.5
		shield_vis = MeshInstance3D.new()
		shield_vis.mesh = sm
		shield_vis.material_override = m
		shield_vis.position = Vector3(0, 1.05, 0)
		add_child(shield_vis)
	if shield_vis != null:
		shield_vis.visible = shield_t > 0.0
		if shield_t > 0.0:
			var k = 1.0 + sin(Time.get_ticks_msec() * 0.01) * 0.03
			shield_vis.scale = Vector3(k, k, k)


func _update_regen(delta: float) -> void:
	since_hit += delta
	if since_hit >= REGEN_DELAY and hp < max_hp:
		if not regen_active:
			regen_active = true
			if is_player:
				arena.floating_text(global_position + Vector3(0, 2.4, 0), "Heilung", Color(0.4, 1.0, 0.55))
		hp = minf(max_hp, hp + REGEN_RATE * max_hp * delta)
		if is_player and int(arena.anim_t * 4.0) != int((arena.anim_t - delta) * 4.0):
			arena.burst(global_position + Vector3(randf_range(-0.5, 0.5), 0.3, randf_range(-0.5, 0.5)), Color(0.4, 1.0, 0.55), 1, 1.0)
	else:
		regen_active = false


func pos_ago(sec: float) -> Vector3:
	var i = hist.size() - 1 - int(sec / 0.05)
	if i < 0:
		return hist[0] if hist.size() > 0 else global_position
	return hist[i]


func vel_est() -> Vector3:
	if hist.size() < 6:
		return Vector3.ZERO
	var v = (hist[hist.size() - 1] - hist[hist.size() - 5]) / 0.2
	v.y = 0.0
	return v


func _dash_step(_delta: float) -> void:
	var d = dash["dir"]
	velocity = d * float(dash["speed"])
	for f in arena.fighters:
		if not f.alive or not is_enemy(f) or dash["hit"].has(f):
			continue
		var off = f.global_position - global_position
		off.y = 0.0
		if off.length() < float(dash["w"]) * 0.5:
			dash["hit"].append(f)
			f.take_damage(float(dash["dmg"]), self)
			if f.alive:
				f.stun = maxf(f.stun, float(dash["stun"]))
				var side = Vector3(-d.z, 0, d.x)
				if off.dot(side) < 0.0:
					side = -side
				f.knock = side * 8.0
			arena.burst(f.global_position + Vector3(0, 1.0, 0), Color(1, 0.4, 0.4), 8, 4.0)
			arena.sfx_at(f.global_position, "hit")


# ---------------- Aktionen ----------------

func shoot(dir: Vector3) -> bool:
	if not alive or stun > 0.0 or ammo < 1.0 or dash != null:
		return false
	dir = _norm_dir(dir)
	ammo -= 1.0
	face_dir = dir
	var mult = damage_mult()
	for lane in attack_lanes(dir):
		arena.spawn_projectile(self, lane["o"] + Vector3(0, 1.1, 0), lane["d"], float(data["pspeed"]), float(data["damage"]) * mult, float(lane["len"]), bool(data["pierce"]), data["proj_color"], float(data["psize"]))
	model.kick = 1.0
	arena.sfx_at(global_position, "shoot", -5.0)
	return true


func do_super(dir: Vector3, dist: float = 0.0) -> bool:
	if not alive or stun > 0.0 or charge < 100.0 or dash != null:
		return false
	var spec = make_super_spec(dir, dist)
	return fire_super(spec)


func fire_super(spec: Dictionary) -> bool:
	var s = sup()
	var dir = Vector3(spec["dir"])
	face_dir = dir
	charge = 0.0
	var mult = damage_mult()
	match String(spec["type"]):
		"ring", "cone", "beam":
			var pcol = Color(1.0, 0.55, 1.0) if String(spec["type"]) == "beam" and id == "mira" else super_color()
			if String(spec["type"]) != "beam":
				pcol = data["proj_color"]
			for lane in spec["lanes"]:
				arena.spawn_projectile(self, lane["o"] + Vector3(0, 1.1, 0), lane["d"], float(s["speed"]), float(s["dmg"]) * mult, float(lane["len"]), String(spec["type"]) == "beam", pcol, float(s["psize"]))
		"slam":
			arena.slam(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dmg"]) * mult, float(s["stun"]))
		"heal":
			arena.heal_area(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["heal"]))
		"boost":
			arena.buff_area(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dur"]), float(s["heal"]))
		"dash":
			var lane = spec["lanes"][0]
			dash = {"dir": lane["d"], "left": float(lane["len"]), "speed": float(s["speed"]), "w": float(lane["w"]),
				"dmg": float(s["dmg"]) * mult, "stun": float(s["stun"]), "hit": []}
			arena.burst(global_position + Vector3(0, 0.5, 0), Color(1, 0.4, 0.4), 8, 4.0)
		"bomb":
			arena.bomb(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dmg"]) * mult, float(s["delay"]), data["proj_color"])
		"pull":
			arena.vortex(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dmg"]) * mult, float(s["delay"]))
		"shield":
			arena.shield_area(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dur"]), float(s["reduce"]))
	model.kick = 1.5
	arena.sfx_at(global_position, "super", -2.0)
	return true


func add_charge(amount: float) -> void:
	charge = minf(100.0, charge + amount)


func heal(amount: float, show: bool = true) -> void:
	if not alive:
		return
	var before = hp
	hp = minf(max_hp, hp + amount)
	if show and hp > before:
		arena.floating_text(global_position + Vector3(0, 2.4, 0), "+" + str(int(hp - before)), Color(0.4, 1.0, 0.5))


func add_cube() -> void:
	power += 1
	max_hp = base_hp * (1.0 + 0.1 * float(power))
	hp = minf(max_hp, hp + base_hp * 0.1)
	arena.floating_text(global_position + Vector3(0, 2.6, 0), "+1 Power", Color(0.5, 1.0, 0.55), true)
	arena.sfx_at(global_position, "pickup", -2.0)


func take_damage(amount: float, source) -> void:
	if not alive or invuln > 0.0:
		return
	if source != null and source != self and source.team == team:
		return
	if shield_t > 0.0:
		amount *= (1.0 - shield_reduce)
	hp -= amount
	since_hit = 0.0
	regen_active = false
	if source != null and source != self:
		last_hit_by = source
		source.add_charge(amount / 38.0)
		source.damage_done += amount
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
	dash = null
	collision_layer = 0
	move_dir = Vector3.ZERO
	arena.on_fighter_died(self, killer)
	die_tween = create_tween()
	die_tween.set_parallel(true)
	die_tween.tween_property(model, "scale", Vector3(1.3, 0.05, 1.3), 0.35)
	die_tween.tween_property(model, "rotation:y", model.rotation.y + 3.0, 0.35)
	die_tween.chain().tween_callback(func(): visible = false)


func respawn(pos: Vector3, look: Vector3) -> void:
	if die_tween != null and die_tween.is_valid():
		die_tween.kill()
	alive = true
	hp = max_hp
	ammo = 3.0
	stun = 0.0
	knock = Vector3.ZERO
	boost_t = 0.0
	dash = null
	since_hit = 0.0
	regen_active = false
	invuln = 2.0
	shield_t = 0.0
	model.spawn_pop()
	position = pos
	face_dir = look
	hist.clear()
	collision_layer = 2
	visible = true
	model.scale = Vector3.ONE
	model.rotation.y = atan2(-look.x, -look.z)
	if brain != null:
		brain.reset()
