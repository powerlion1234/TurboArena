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
var bounty = 0
var charge = 0.0
var kills = 0
var damage_done = 0.0
var damage_taken = 0.0
var supers_used = 0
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
var leech_t = 0.0
var chill = 0
var chill_t = 0.0
var bank = 0.0
var bank_t = 0.0
var armor_stacks = 0
var armor_t = 0.0
var store = 0.0
var burrow_t = 0.0
var dig_t = 0.0
var dig_acc = 0.0
var dig_fin = null
var thorn_t = 0.0
var gad_cd = 0.0
var haste_t = 0.0
var haste_f = 0.0
var sat_n = 0
var sat_t = 0.0
var sat_nodes: Array = []
var lift_t = 0.0
var lift_dmg = 0.0
var lift_src = null
var jet_t = 0.0
var heal_t = 0.0
var heal_rate = 0.0
var thorn_acc = 0.0
var oc_t = 0.0
var hist_t = 0.0
var die_tween = null
var hrole = "att"
var root_t = 0.0
var mark_t = 0.0
var parry_t = 0.0
var parry_info = {}
var link_t = 0.0
var link_partner = null
var buff_t = 0.0
var hold_t = 0.0
var idle_t = 0.0
var aiming = false
var combo_n = 0
var combo_t = 0.0
var cloak_t = 0.0
var focus_t = 0.0
var swarm_t = 0.0
var swarm_tick = 0.0
var swarm_orbs = []
var slow_t = 0.0
var slow_f = 0.0
var dot_t = 0.0
var dot_dps = 0.0
var dot_src = null
var dot_acc = 0.0
var reveal_t = 0.0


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
	if p_player:
		model.set_skin(Game.skin_for(id))
	model.spawn_pop()
	if not p_player:
		brain = BotBrain.new(self, arena, Game.DIFFS[Game.difficulty])


func damage_mult() -> float:
	var m = 1.0 + 0.1 * float(power)
	if buff_t > 0.0:
		m *= 1.2
	m *= 1.0 + star_val("dmg")
	if hp < max_hp * 0.5:
		m *= 1.0 + star_val("lowhp")
	return m


func atk_kind() -> String:
	return String(data.get("atk", "proj"))


func is_shape(sh: String) -> String:
	return String(data.get("shape", "orb")) if sh == "" else sh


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


func attack_lanes(dir: Vector3, dist: float = 0.0) -> Array:
	dir = _norm_dir(dir)
	var o = global_position
	o.y = 0.0
	var kind = atk_kind()
	if kind == "lob":
		return [{"o": o, "d": dir, "len": clampf(dist if dist > 0.0 else lob_range(), 1.5, lob_range()), "w": 0.9}]
	if kind == "boom":
		var L = cur_range()
		var side = Vector3(-dir.z, 0, dir.x) * float(data["boom_lat"])
		var w = lane_width(float(data["psize"]))
		return [{"o": o, "d": dir, "len": L, "w": w}, {"o": o + side + dir * L, "d": -dir, "len": L, "w": w}]
	if kind == "combo":
		var w2 = lane_width(float(data["psize"]))
		if combo_n >= 2:
			return fan_lanes(o, dir, 3, float(data["spread3"]), cur_range(), w2, false)
		return fan_lanes(o, dir, 1, 0.0, cur_range(), w2, false)
	return fan_lanes(o, dir, int(data["count"]), float(data["spread"]), cur_range(), lane_width(float(data["psize"]) * grow_of()), false)


func grow_of() -> float:
	return float(data.get("fx", {}).get("grow", 1.0))


func cur_range() -> float:
	var r = float(data["range"])
	if focus_t > 0.0:
		r *= float(sup()["range_mult"])
	return r


var charge_ring = null


# Wie weit die Ladung beim Halten der Angriffstaste ist (0 bis 1)
func charge_frac() -> float:
	if not data.has("charge"):
		return 0.0
	return clampf(hold_t / float(data.get("charge_t", 1.0)), 0.0, 1.0)


# Ring unter den Fuessen: waechst beim Halten, wird bei voller Ladung hell
func _update_charge_ring() -> void:
	var cf = charge_frac() if (is_player and aiming) else 0.0
	if cf <= 0.02:
		if charge_ring != null:
			charge_ring.visible = false
		return
	if charge_ring == null:
		charge_ring = Style.cylinder(1.0, 1.0, 0.03, Color(1.0, 0.85, 0.3), 0.0)
		charge_ring.position = Vector3(0, 0.08, 0)
		add_child(charge_ring)
	charge_ring.visible = true
	var r = 0.5 + cf * 1.3
	charge_ring.scale = Vector3(r, 1.0, r)
	charge_ring.material_override.set_shader_parameter("flash", 0.5 if cf < 1.0 else 0.95)


func is_melee() -> bool:
	return bool(data.get("melee", false)) or atk_kind() == "combo"


func lob_range() -> float:
	return cur_range()


# Landepunkt eines Wurfs: gewuenschte Entfernung (oder volle Reichweite), nicht in Waenden
func lob_land(dir: Vector3, dist: float) -> Vector3:
	var d = clampf(dist if dist > 0.0 else lob_range(), 1.5, lob_range())
	var o = global_position
	o.y = 0.0
	var c = o + _norm_dir(dir) * d
	var guard = 0
	while arena.block_at(c) != null and guard < 30:
		d -= 0.4
		c = o + _norm_dir(dir) * maxf(d, 0.6)
		guard += 1
	var lim = arena.half - 1.0
	c.x = clampf(c.x, -lim, lim)
	c.z = clampf(c.z, -lim, lim)
	return c


func attack_circle(dir: Vector3, dist: float = 0.0):
	if atk_kind() == "lob":
		return {"c": lob_land(dir, dist), "r": float(data["lob"]["r"])}
	return null


func is_cloaked() -> bool:
	return cloak_t > 0.0


func is_revealed() -> bool:
	return reveal_t > 0.0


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
		"slam", "heal", "boost", "shield", "swarm", "fog":
			spec["circle"] = {"c": pos, "r": float(s["radius"])}
		"ram":
			spec["lanes"] = [{"o": pos, "d": dir, "len": float(s["range"]), "w": float(s["width"])}]
		"salvo":
			var ln = float(s["start"]) + float(int(s["n"]) - 1) * float(s["spacing"]) + float(s["radius"])
			spec["lanes"] = [{"o": pos, "d": dir, "len": ln, "w": float(s["radius"]) * 2.0}]
		"cover", "pad", "swap", "watch", "relocate", "timebubble", "portal":
			var ddc = clampf(dist, 1.5, float(s["range"]))
			if arena != null:
				var clc = arena.clip_lane({"o": pos, "d": dir, "len": ddc, "w": 1.0})
				if float(clc["len"]) < ddc - 0.01:
					ddc = maxf(0.0, float(clc["len"]) - 0.7)
			spec["circle"] = {"c": pos + dir * ddc, "r": float(s["radius"])}
			spec["ring"] = {"c": pos, "r": float(s["range"])}
			spec["dist"] = ddc
		"wind":
			var ddw = clampf(dist, 3.0, float(s["range"]))
			var cw = pos + dir * ddw
			spec["lanes"] = [{"o": cw - dir * float(s["len"]) * 0.5, "d": dir, "len": float(s["len"]), "w": float(s["w"])}]
			spec["ring"] = {"c": pos, "r": float(s["range"])}
			spec["dist"] = ddw
		"line":
			var la = pos + dir * float(s["start"])
			spec["lanes"] = [{"o": la, "d": dir, "len": float(s["len"]), "w": float(s["w"])}]
		"jet":
			spec["lanes"] = [{"o": pos, "d": dir, "len": float(s["range"]), "w": float(s["w"])}]
		"split":
			spec["lanes"] = fan_lanes(pos, dir, int(s["n"]), float(s["angle"]), float(s["range"]), lane_width(float(s["psize"])), false)
		"linkally", "silence", "clone", "stop", "frostnova", "burst", "bloodmoon", "dice", "burrow", "thornaura", "overcharge", "jetpack", "satshield", "gravity", "dig", "dam":
			spec["circle"] = {"c": pos, "r": float(s["radius"])}
		"leap", "tele":
			var dd2 = clampf(dist, 1.0, float(s["range"]))
			var land = pos + dir * dd2
			if arena != null:
				land = arena.free_spot(land)
			dd2 = Vector2(land.x - pos.x, land.z - pos.z).length()
			spec["circle"] = {"c": land, "r": float(s["radius"])}
			spec["ring"] = {"c": pos, "r": float(s["range"])}
			spec["dist"] = dd2
		"vault":
			var vl = pos + dir * float(s["range"])
			if arena != null:
				vl = arena.free_spot(vl)
			spec["lanes"] = [{"o": pos, "d": dir, "len": float(s["range"]), "w": float(s["width"])}]
			spec["dest"] = vl
		"strike":
			var tg = strike_target(dir)
			var sl = pos + dir * float(s["range"]) * 0.6
			if tg != null:
				var tv = tg.global_position - pos
				tv.y = 0.0
				sl = tg.global_position + tv.normalized() * 1.3
			if arena != null:
				sl = arena.free_spot(sl)
			spec["circle"] = {"c": sl, "r": float(s["radius"])}
			spec["ring"] = {"c": pos, "r": float(s["range"])}
			spec["target"] = tg
		"dash":
			spec["lanes"] = [{"o": pos, "d": dir, "len": float(s["range"]), "w": float(s["width"])}]
		"bomb", "pull", "nutstorm":
			var dd = clampf(dist, 0.0, float(s["range"]))
			spec["circle"] = {"c": pos + dir * dd, "r": float(s["radius"])}
			spec["ring"] = {"c": pos, "r": float(s["range"])}
	return spec


# Ziel des Dolchsprungs: sichtbarer Gegner, der der Zielrichtung am naechsten liegt
func strike_target(dir: Vector3):
	var best = null
	var ba = 9999.0
	var rng = float(sup()["range"])
	for e in arena.fighters:
		if not e.alive or not is_enemy(e) or not arena.can_see(self, e):
			continue
		var v = e.global_position - global_position
		v.y = 0.0
		var dd = v.length()
		if dd > rng or dd < 0.1:
			continue
		var ang = absf(dir.angle_to(v / dd))
		if ang < deg_to_rad(40.0) and ang < ba:
			ba = ang
			best = e
	return best


func super_needs_aim_point() -> bool:
	return ["bomb", "pull", "leap", "tele", "cover", "pad", "swap", "watch", "relocate", "wind", "timebubble", "portal", "nutstorm"].has(String(sup()["type"]))


func super_is_self_area() -> bool:
	return ["slam", "heal", "boost", "shield", "swarm", "fog", "cloak", "focus", "parry", "linkally", "silence", "clone", "stop", "frostnova", "burst", "bloodmoon", "dice", "burrow", "thornaura", "overcharge", "jetpack", "satshield", "gravity", "dig", "dam"].has(String(sup()["type"]))


func super_color() -> Color:
	match String(sup()["type"]):
		"heal", "boost":
			return Color(0.4, 1.0, 0.55)
		"shield":
			return Color(0.45, 0.9, 1.0)
		"pull":
			return Color(0.85, 0.5, 1.0)
		"fog", "jet", "wind":
			return Color(0.5, 0.85, 1.0)
		"cover", "silence", "relocate":
			return Color(0.9, 0.75, 0.4)
		"parry", "linkally", "swap", "watch", "pad":
			return Color(0.85, 0.7, 1.0)
		"line", "split":
			return Color(1.0, 0.6, 0.85)
		"swarm":
			return Color(1.0, 0.95, 0.4)
		"leap", "tele", "vault", "strike":
			return Color(1.0, 0.5, 0.65)
		"ram":
			return Color(1.0, 0.7, 0.3)
		"slam":
			return Color(1.0, 0.75, 0.3)
		"timebubble", "stop", "clone", "overcharge":
			return Color(1.0, 0.85, 0.4)
		"thornaura":
			return Color(0.5, 0.95, 0.4)
		"jetpack", "satshield", "gravity":
			return Color(0.5, 0.75, 1.0)
		"frostnova", "portal", "burst":
			return Color(0.6, 0.9, 1.0)
		"bloodmoon", "dice", "burrow":
			return Color(0.9, 0.4, 0.8)
		"dig":
			return Color(1.0, 0.85, 0.35)
		"nutstorm", "dam":
			return Color(0.85, 0.6, 0.35)
	return Color(data["proj_color"]).lightened(0.2)


# ---------------- Physik ----------------

func _physics_process(delta: float) -> void:
	if not alive or arena == null:
		return
	stun = maxf(0.0, stun - delta)
	model.stunned = stun > 0.0 and alive
	boost_t = maxf(0.0, boost_t - delta)
	if shield_t > 0.0:
		shield_t = maxf(0.0, shield_t - delta)
	_update_shield_vis()
	invuln = maxf(0.0, invuln - delta)
	_tick_new(delta)
	hist_t -= delta
	if hist_t <= 0.0:
		hist_t = 0.05
		hist.append(global_position)
		if hist.size() > 40:
			hist.pop_front()
	_update_regen(delta)
	_update_status(delta)
	var reload_time = float(data["reload"])
	if boost_t > 0.0:
		reload_time /= 2.2
	if focus_t > 0.0:
		reload_time /= 1.4
	reload_time /= 1.0 + star_val("reload")
	if ammo < 3.0:
		ammo = minf(3.0, ammo + delta / reload_time)
	if brain != null and not arena.frozen:
		brain.update(delta)
	var spd = float(data["speed"])
	if boost_t > 0.0:
		spd *= 1.45
	if haste_t > 0.0:
		spd *= 1.0 + haste_f
	spd *= 1.0 + star_val("speed")
	if slow_t > 0.0:
		spd *= (1.0 - slow_f)
	var dir = move_dir
	if stun > 0.0 or arena.frozen or root_t > 0.0:
		dir = Vector3.ZERO
	if aiming and data.has("charge") and dash == null:
		dir *= 0.55
	if dash != null:
		_dash_step(delta)
	else:
		velocity = dir * spd + knock
	knock = knock.move_toward(Vector3.ZERO, 36.0 * delta)
	var before = global_position
	collision_mask = 0 if ((dash != null and dash.has("hop")) or burrow_t > 0.0 or jet_t > 0.0 or dig_t > 0.0) else 1
	move_and_slide()
	position.y = 0.0
	var lim = arena.half - 0.7
	position.x = clampf(position.x, -lim, lim)
	position.z = clampf(position.z, -lim, lim)
	if dash != null:
		dash["left"] -= global_position.distance_to(before)
		if dash.has("hop"):
			var tot = maxf(float(dash.get("total", 1.0)), 0.5)
			var pr = clampf(1.0 - float(dash["left"]) / tot, 0.0, 1.0)
			model.position.y = sin(pr * PI) * 1.9
		if dash.has("carry"):
			arena.ram_blocks(self, global_position, 1.6, float(dash["dmg"]) * 0.5)
		if global_position.distance_to(before) < 0.2 * delta * float(dash["speed"]) or dash["left"] <= 0.0:
			if dash.has("hop"):
				global_position = Vector3(dash["dest"]) if dash.has("dest") else arena.free_spot(global_position)
				collision_mask = 1
				model.position.y = 0.0
			if dash.has("land"):
				var ld = dash["land"]
				arena.slam(self, global_position, float(ld["r"]), float(ld["dmg"]), float(ld["stun"]))
			dash = null
			velocity = Vector3.ZERO
	var fd = face_dir
	if fd.length() > 0.01:
		var target_y = atan2(-fd.x, -fd.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_y, clampf(16.0 * delta, 0.0, 1.0))
	model.speed_factor = lerpf(model.speed_factor, clampf(dir.length(), 0.0, 1.0) if dash == null else 1.0, clampf(10.0 * delta, 0.0, 1.0))


func _update_status(delta: float) -> void:
	if dot_t > 0.0 and alive:
		dot_t -= delta
		dot_acc += delta
		if dot_acc >= 0.5:
			dot_acc -= 0.5
			var srcd = dot_src if (dot_src != null and is_instance_valid(dot_src)) else null
			take_damage(dot_dps * 0.5, srcd)
			arena.burst(global_position + Vector3(0, 1.4, 0), Color(0.5, 0.9, 0.3), 3, 1.5)
	elif dot_t <= 0.0:
		dot_acc = 0.0
	cloak_t = maxf(0.0, cloak_t - delta)
	focus_t = maxf(0.0, focus_t - delta)
	slow_t = maxf(0.0, slow_t - delta)
	reveal_t = maxf(0.0, reveal_t - delta)
	root_t = maxf(0.0, root_t - delta)
	mark_t = maxf(0.0, mark_t - delta)
	buff_t = maxf(0.0, buff_t - delta)
	link_t = maxf(0.0, link_t - delta)
	if link_t <= 0.0:
		link_partner = null
	if parry_t > 0.0:
		parry_t -= delta
	combo_t = maxf(0.0, combo_t - delta)
	if combo_t <= 0.0:
		combo_n = 0
	if aiming and data.has("charge"):
		hold_t += delta
		idle_t = 0.0
	else:
		idle_t += delta
		if idle_t > 0.25:
			hold_t = 0.0
	_update_charge_ring()
	if swarm_t > 0.0:
		swarm_t -= delta
		swarm_tick -= delta
		var s = sup()
		var r = float(s["radius"])
		for i in swarm_orbs.size():
			var a = Time.get_ticks_msec() * 0.004 + TAU * float(i) / float(swarm_orbs.size())
			swarm_orbs[i].position = Vector3(cos(a) * r * 0.85, 1.0 + sin(a * 2.0) * 0.25, sin(a) * r * 0.85)
		if swarm_tick <= 0.0 and alive:
			swarm_tick = float(s["tick"])
			for f in arena.fighters:
				if f.alive and is_enemy(f) and f.global_position.distance_to(global_position) < r:
					f.take_damage(float(s["dmg"]) * damage_mult(), self)
					arena.burst(f.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.95, 0.4), 4, 3.0)
		if swarm_t <= 0.0:
			_clear_swarm()


func _start_swarm() -> void:
	_clear_swarm()
	swarm_t = float(sup()["dur"])
	swarm_tick = 0.2
	for i in 4:
		var o = Style.sphere(0.2, Color(1.0, 0.95, 0.4), 1.0, 0.03)
		add_child(o)
		swarm_orbs.append(o)


func _clear_swarm() -> void:
	for o in swarm_orbs:
		if is_instance_valid(o):
			o.queue_free()
	swarm_orbs.clear()
	swarm_t = 0.0


func apply_slow(dur: float, amount: float) -> void:
	slow_t = maxf(slow_t, dur)
	slow_f = maxf(slow_f if slow_t > 0.0 else 0.0, amount)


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
				if dash.has("carry"):
					f.knock = d * 16.0
			arena.burst(f.global_position + Vector3(0, 1.0, 0), Color(1, 0.4, 0.4), 8, 4.0)
			arena.sfx_at(f.global_position, "hit")


# ---------------- Aktionen ----------------

func shoot(dir: Vector3, dist: float = 0.0) -> bool:
	if not alive or stun > 0.0 or ammo < 1.0 or dash != null or dig_t > 0.0:
		return false
	dir = _norm_dir(dir)
	ammo -= 1.0
	face_dir = dir
	var mult = damage_mult()
	if focus_t > 0.0:
		mult *= float(sup()["dmg_mult"])
	if data.has("ambush") and (cloak_t > 0.0 or arena.in_bush(global_position)):
		mult *= float(data["ambush"])
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Hinterhalt!", Color(0.85, 0.6, 1.0))
	if cloak_t > 0.0:
		cloak_t = 0.0
		arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.7, 0.5, 1.0), 8, 3.0)
	if data.has("charge"):
		var cf = charge_frac() if is_player else 0.85
		mult *= 1.0 + cf * float(data["charge"])
		hold_t = 0.0
	if data.has("recoil"):
		knock = -dir * float(data["recoil"])
	if is_melee():
		_melee(dir, mult)
		model.kick = 1.0
		model.play_swing()
		arena.sfx_at(global_position, "shoot", -5.0)
		return true
	if atk_kind() == "lob":
		_lob(dir, dist, mult)
		model.kick = 1.0
		arena.sfx_at(global_position, "shoot", -5.0)
		return true
	_spawn_shot(dir, mult)
	_mimic_shots(dir, mult)
	if data.has("volley"):
		for i in range(1, int(data["volley"])):
			get_tree().create_timer(float(data.get("volley_gap", 0.12)) * float(i)).timeout.connect(_volley_shot.bind(dir, mult))
	model.kick = 1.0
	arena.sfx_at(global_position, "shoot", -5.0)
	return true


func _echo_shot(o: Vector3, d: Vector3, ln: float, mult: float) -> void:
	if arena == null or arena.ended or not is_inside_tree():
		return
	var em = float(data["echo"]["mult"])
	var pr = arena.spawn_projectile(self, o + Vector3(0, 1.1, 0), d, float(data["pspeed"]), float(data["damage"]) * mult * em, ln, bool(data["pierce"]), proj_col().lightened(0.3), float(data["psize"]))
	_style_proj(pr, data)
	arena.burst(o + Vector3(0, 1.1, 0), proj_col(), 5, 2.0)
	arena.sfx_at(o, "shoot", -10.0)


# Nachbild (Echo): alle Doppelgaenger des Besitzers feuern mit
func _mimic_shots(dir: Vector3, mult: float) -> void:
	for dp in arena.deploys:
		if dp.kind == "decoy" and dp.owner_f == self and not dp.done and dp.p.get("mimic", false):
			var o = dp.global_position
			o.y = 0.0
			for lane in attack_lanes(dir):
				var pr = arena.spawn_projectile(self, o + Vector3(0, 1.1, 0), lane["d"], float(data["pspeed"]), float(data["damage"]) * mult * 0.8, float(lane["len"]), bool(data["pierce"]), proj_col().lightened(0.25), float(data["psize"]))
				_style_proj(pr, data)
			arena.burst(o + Vector3(0, 1.1, 0), proj_col(), 4, 2.0)


func leech_frac() -> float:
	var l = float(data.get("leech", 0.0))
	if leech_t > 0.0:
		l = maxf(l, float(sup().get("leech", 0.7)))
	return l + star_val("leech")


func add_chill(n: int, src) -> void:
	chill += n
	chill_t = 4.0
	apply_slow(1.5, 0.12 * float(mini(chill, 3)))
	if chill >= 3:
		chill = 0
		stun = maxf(stun, 1.3)
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Eingefroren!", Color(0.6, 0.95, 1.0), true)
		arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.75, 0.95, 1.0), 14, 4.0)
	else:
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Frost %d/3" % chill, Color(0.6, 0.9, 1.0))


func _tick_new(delta: float) -> void:
	if leech_t > 0.0:
		leech_t = maxf(0.0, leech_t - delta)
	if chill_t > 0.0:
		chill_t -= delta
		if chill_t <= 0.0:
			chill = 0
	if armor_t > 0.0:
		armor_t -= delta
		if armor_t <= 0.0:
			armor_stacks = 0
	store = maxf(0.0, store - 300.0 * delta)
	if bank_t > 0.0:
		bank_t -= delta
		if bank_t <= 0.0:
			bank_t = 0.0
			var bd = bank * 1.3
			bank = 0.0
			if bd > 0.0 and alive:
				arena.floating_text(global_position + Vector3(0, 3.0, 0), "Zeit läuft!", Color(1.0, 0.85, 0.4), true)
				take_damage(bd, last_hit_by if last_hit_by != null else null)
	if oc_t > 0.0:
		oc_t = maxf(0.0, oc_t - delta)
	gad_cd = maxf(0.0, gad_cd - delta)
	haste_t = maxf(0.0, haste_t - delta)
	if heal_t > 0.0:
		heal_t = maxf(0.0, heal_t - delta)
		heal(heal_rate * delta, false)
	if jet_t > 0.0:
		jet_t -= delta
		model.position.y = lerpf(model.position.y, 1.3, clampf(8.0 * delta, 0.0, 1.0))
		if jet_t <= 0.0:
			_land_jet()
	if sat_nodes.size() > 0:
		sat_t -= delta
		_update_sats()
		if sat_t <= 0.0 or sat_n <= 0:
			sat_n = 0
			_clear_sats()
	if lift_t > 0.0:
		lift_t -= delta
		stun = maxf(stun, 0.15)
		model.position.y = minf(1.9, model.position.y + 7.0 * delta)
		if lift_t <= 0.0:
			model.position.y = 0.0
			arena.burst(global_position + Vector3(0, 0.3, 0), Color(0.7, 0.6, 0.85), 14, 5.0)
			arena.add_shake(0.5)
			take_damage(lift_dmg, lift_src if (lift_src != null and is_instance_valid(lift_src)) else null)
			stun = maxf(stun, 0.5)
	if brain != null and gad_cd <= 0.0 and alive and stun <= 0.0:
		_bot_gadget()
	if thorn_t > 0.0:
		thorn_t = maxf(0.0, thorn_t - delta)
		thorn_acc -= delta
		if thorn_acc <= 0.0:
			thorn_acc = 0.5
			var ts = sup()
			arena._flat_ring(global_position, float(ts["radius"]), Color(0.5, 0.95, 0.4), 0.25)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < float(ts["radius"]) + BODY_R * 0.5:
					e.take_damage(float(ts["dps"]) * 0.5 * damage_mult(), self)
					e.apply_slow(0.8, float(ts["slow"]))
	if dig_t > 0.0:
		_tick_dig(delta)
	if burrow_t > 0.0:
		burrow_t -= delta
		model.position.y = -0.6
		if burrow_t <= 0.0:
			_emerge()


func _start_dig(s: Dictionary) -> void:
	dig_t = float(s["dur"])
	dig_acc = 0.4
	cloak_t = 0.3
	boost_t = maxf(boost_t, dig_t)
	arena.burst(global_position + Vector3(0, 0.4, 0), Color(0.6, 0.45, 0.3), 18, 6.0)
	arena.burst(global_position + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35), 8, 4.0)
	arena._flat_ring(global_position, 1.8, Color(0.6, 0.45, 0.3), 0.4)
	arena.add_shake(0.4)
	arena.floating_text(global_position + Vector3(0, 3.0, 0), "Abgetaucht!", Color(1.0, 0.85, 0.4), true)
	if dig_fin == null or not is_instance_valid(dig_fin):
		dig_fin = Node3D.new()
		var nose = Style.cylinder(0.0, 0.34, 0.8, Color(1.0, 0.6, 0.7), 0.03)
		nose.position.y = 0.4
		dig_fin.add_child(nose)
		for sx in [-1.0, 1.0]:
			var wh = Style.box(Vector3(0.7, 0.03, 0.03), Color(1, 1, 1), 0.0)
			wh.position = Vector3(sx * 0.4, 0.3, 0.0)
			wh.rotation_degrees = Vector3(0, 0, sx * -12.0)
			dig_fin.add_child(wh)
		add_child(dig_fin)
	dig_fin.visible = true


func _end_dig() -> void:
	dig_t = 0.0
	if dig_fin != null and is_instance_valid(dig_fin):
		dig_fin.queue_free()
	dig_fin = null
	if model != null:
		model.position.y = 0.0


func _tick_dig(delta: float) -> void:
	dig_t -= delta
	cloak_t = maxf(cloak_t, 0.25)
	model.position.y = lerpf(model.position.y, -2.4, clampf(14.0 * delta, 0.0, 1.0))
	if dig_fin != null and is_instance_valid(dig_fin):
		dig_fin.rotation.y = model.rotation.y
		dig_fin.position.y = 0.05 + 0.04 * sin(Time.get_ticks_msec() * 0.012)
	dig_acc -= delta
	if randf() < delta * 14.0:
		arena.burst(global_position + Vector3(randf_range(-0.4, 0.4), 0.15, randf_range(-0.4, 0.4)), Color(0.6, 0.45, 0.3), 2, 2.5)
	if dig_acc <= 0.0:
		dig_acc = 0.45
		var s = sup()
		var shark = star_key() == "shark"
		var hit_any = false
		for e in arena.fighters:
			if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < float(s["radius"]) + BODY_R * 0.5:
				var dm = float(s["dmg"]) * damage_mult()
				var before = e.hp
				e.take_damage(dm, self)
				var dealt = maxf(0.0, before - e.hp)
				if dealt > 0.0:
					hit_any = true
					heal(dealt * (0.8 if shark else 0.5), false)
					arena.burst(e.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 6, 3.0)
		if hit_any:
			dig_t = minf(dig_t + float(s["ext"]) * (1.6 if shark else 1.0), float(s["cap"]))
			boost_t = maxf(boost_t, dig_t)
			arena.floating_text(global_position + Vector3(0, 2.2, 0), "+Zeit", Color(1.0, 0.85, 0.4))
	if dig_t <= 0.0:
		_surface()


func _surface() -> void:
	if dig_t <= 0.0 and (dig_fin == null):
		return
	var s = sup()
	_end_dig()
	boost_t = 0.0
	collision_mask = 1
	global_position = arena.free_spot(global_position)
	cloak_t = 0.0
	hist.clear()
	model.position.y = -2.4
	var tw = create_tween()
	tw.tween_property(model, "position:y", 0.9, 0.16)
	tw.tween_property(model, "position:y", 0.0, 0.2)
	arena.burst(global_position + Vector3(0, 0.4, 0), Color(0.6, 0.45, 0.3), 22, 7.0)
	arena.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.35), 10, 5.0)
	arena.slam(self, global_position, float(s["slam_r"]), float(s["slam_dmg"]) * damage_mult(), 0.4)
	arena.floating_text(global_position + Vector3(0, 3.0, 0), "Aufgetaucht!", Color(1.0, 0.85, 0.4), true)


func _build_dam(s: Dictionary) -> void:
	var c = global_position
	var n = int(s["n"])
	var mason = star_key() == "mason"
	for i in n:
		var ang = TAU * (float(i) + 0.5) / float(n)
		var dv = Vector3(cos(ang), 0, sin(ang))
		var pos = c + dv * float(s["radius"])
		if arena.block_at(pos) != null or absf(pos.x) > arena.half - 1.5 or absf(pos.z) > arena.half - 1.5:
			continue
		var tang = Vector3(-dv.z, 0, dv.x)
		var size = Vector3(1.5, 1.5, 0.8) if absf(tang.x) > absf(tang.z) else Vector3(0.8, 1.5, 1.5)
		var b = arena._add_block(pos, size, Color(0.55, 0.38, 0.22), "cover", float(s["hp"]) * (1.6 if mason else 1.0))
		b["node"].scale = Vector3(1, 0.1, 1)
		var tw = create_tween()
		tw.tween_property(b["node"], "scale", Vector3.ONE, 0.2)
		var bb = b
		get_tree().create_timer(float(s["life"])).timeout.connect(func(): arena._drop_cover(bb))
	heal_t = float(s["life"])
	heal_rate = float(s["heal"]) * (1.5 if mason else 1.0) / float(s["life"])
	arena.burst(c + Vector3(0, 0.6, 0), Color(0.7, 0.5, 0.3), 16, 5.0)
	arena.floating_text(c + Vector3(0, 3.0, 0), "Staudamm!", Color(0.85, 0.65, 0.4), true)


func gadget_def() -> Dictionary:
	var gl: Array = data.get("gadgets", [])
	if gl.is_empty():
		return {}
	var i = Game.sel_g(id) if (arena != null and arena.player == self) else 0
	return gl[mini(i, gl.size() - 1)]


func star_def() -> Dictionary:
	var sl: Array = data.get("stars", [])
	if sl.is_empty():
		return {}
	var i = Game.sel_s(id) if (arena != null and arena.player == self) else 0
	return sl[mini(i, sl.size() - 1)]


# Wert der gewählten Starpower, wenn sie vom Typ "eff" ist (sonst 0)
func star_val(kind: String) -> float:
	var sd = star_def()
	if sd.is_empty() or String(sd.get("eff", "")) != kind:
		return 0.0
	return float(sd.get("v", 0.0))


func star_key() -> String:
	var sl: Array = data.get("stars", [])
	if sl.is_empty():
		return ""
	var i = Game.sel_s(id) if (arena != null and arena.player == self) else 0
	return String(sl[mini(i, sl.size() - 1)]["key"])


func _bot_gadget() -> void:
	var g = gadget_def()
	if g.is_empty():
		return
	var near = false
	for e in arena.fighters:
		if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < 4.2 and arena.can_see(self, e):
			near = true
			break
	var t = String(g["type"])
	if t == "hot" or t == "healpulse":
		if hp < max_hp * 0.6 and randf() < 0.05:
			use_gadget()
	elif t == "reload":
		if ammo < 1.0 and near and randf() < 0.05:
			use_gadget()
	elif t == "supercharge":
		if charge < 70.0 and randf() < 0.01:
			use_gadget()
	elif near and randf() < 0.04:
		use_gadget()


func use_gadget() -> bool:
	var g = gadget_def()
	if g.is_empty() or not alive or stun > 0.0 or gad_cd > 0.0 or dash != null:
		return false
	gad_cd = Game.GAD_COOLDOWN * (1.0 - clampf(star_val("gcd"), 0.0, 0.8))
	var gp = 1.0 + star_val("gadpow")
	var mult = damage_mult() * gp
	var pos = global_position
	var gcol: Color = data.get("accent", Color(1, 1, 1))
	match String(g["type"]):
		"backstep":
			var bd = -face_dir
			bd.y = 0.0
			bd = bd.normalized() if bd.length() > 0.1 else Vector3(0, 0, 1)
			dash = {"dir": bd, "speed": 26.0, "left": float(g.get("dist", 5.0)), "hit": [], "w": 0.0, "dmg": 0.0, "stun": 0.0}
			arena.burst(pos + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.2), 10, 4.0)
		"fwddash":
			var fdir = face_dir
			fdir.y = 0.0
			fdir = fdir.normalized() if fdir.length() > 0.1 else Vector3(0, 0, -1)
			dash = {"dir": fdir, "speed": 25.0, "left": float(g.get("dist", 5.0)), "hit": [], "w": 1.8, "dmg": float(g["dmg"]) * mult, "stun": 0.3}
			arena.burst(pos + Vector3(0, 0.6, 0), gcol, 10, 4.0)
		"ring":
			var rn = int(g.get("n", 8))
			for i in rn:
				var dd = Vector3(0, 0, -1).rotated(Vector3.UP, TAU * float(i) / float(rn))
				var pr = arena.spawn_projectile(self, pos + Vector3(0, 1.1, 0), dd, 20.0, float(g["dmg"]) * mult, 7.0, false, proj_col(), 0.3)
				pr.shape = "orb"
		"hot":
			heal_t = 3.0
			heal_rate = float(g["heal"]) * gp / 3.0
			arena.burst(pos + Vector3(0, 1.0, 0), Color(0.5, 1.0, 0.6), 10, 3.0)
		"healpulse":
			var hr = float(g.get("radius", 4.0))
			arena._flat_ring(pos, hr, Color(0.5, 1.0, 0.6), 0.3)
			for e in arena.fighters:
				if e.alive and e.team == team and e.global_position.distance_to(pos) < hr + BODY_R * 0.5:
					e.heal(float(g["heal"]) * gp)
					arena.burst(e.global_position + Vector3(0, 1.2, 0), Color(0.5, 1.0, 0.6), 8, 3.0)
		"emp":
			var er = float(g.get("radius", 3.2))
			arena._flat_ring(pos, er, Color(0.6, 0.9, 1.0), 0.3)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(pos) < er + BODY_R * 0.5:
					e.stun = maxf(e.stun, float(g.get("dur", 0.9)) * gp)
					arena.burst(e.global_position + Vector3(0, 1.2, 0), Color(0.6, 0.9, 1.0), 8, 3.0)
		"push":
			var pr2 = float(g.get("radius", 4.2))
			arena._flat_ring(pos, pr2, Color(0.7, 0.6, 0.9), 0.3)
			arena.add_shake(0.5)
			for e in arena.fighters:
				if e.alive and is_enemy(e):
					var off = e.global_position - pos
					off.y = 0.0
					if off.length() < pr2 + BODY_R * 0.5:
						e.knock = (off.normalized() if off.length() > 0.1 else Vector3(0, 0, -1)) * sqrt(72.0 * 5.0)
						e.stun = maxf(e.stun, 0.25)
		"blast":
			arena.slam(self, pos, float(g.get("radius", 3.2)), float(g["dmg"]) * mult, float(g.get("stun", 0.4)))
		"pool":
			arena.add_zone("cheese", self, pos, float(g.get("radius", 2.6)), float(g.get("life", 4.0)), {"slow": float(g.get("slow", 0.5)), "col": gcol})
			arena.burst(pos + Vector3(0, 0.4, 0), gcol, 12, 3.0)
		"mark":
			var mr = float(g.get("radius", 6.5))
			arena._flat_ring(pos, mr, Color(1.0, 0.85, 0.3), 0.3)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(pos) < mr + BODY_R * 0.5:
					e.mark_t = maxf(e.mark_t, float(g.get("dur", 3.0)) * gp)
					arena.burst(e.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.3), 6, 2.0)
		"haste":
			haste_t = float(g.get("dur", 3.0)) * gp
			haste_f = float(g.get("f", 0.4))
			arena.burst(pos + Vector3(0, 0.6, 0), gcol, 12, 4.0)
		"reload":
			ammo = 3.0
			arena.burst(pos + Vector3(0, 1.0, 0), gcol, 10, 3.0)
		"supercharge":
			add_charge(float(g.get("amount", 30.0)) * gp)
			arena.burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.2), 10, 3.0)
		"cloak":
			cloak_t = float(g.get("dur", 2.5)) * gp
			arena.burst(pos + Vector3(0, 1.0, 0), Color(0.7, 0.5, 1.0), 12, 3.0)
		"cheesepad":
			arena.add_zone("cheese", self, pos, float(g["radius"]), 5.0, {"slow": 0.55, "col": Color(1.0, 0.85, 0.25)})
			arena.burst(pos + Vector3(0, 0.4, 0), Color(1.0, 0.85, 0.25), 12, 3.0)
		"tailwhip":
			arena._flat_ring(pos, 2.6, Color(1.0, 0.65, 0.75), 0.25)
			for e in arena.fighters:
				if e.alive and is_enemy(e):
					var off2 = e.global_position - pos
					off2.y = 0.0
					if off2.length() < 2.6 + BODY_R * 0.5:
						e.take_damage(float(g["dmg"]) * mult, self)
						e.knock = (off2.normalized() if off2.length() > 0.1 else Vector3(0, 0, -1)) * sqrt(72.0 * 3.0)
						e.stun = maxf(e.stun, 0.2)
		"acornpile", "traps":
			var tn = int(g.get("n", 3))
			var tcol: Color = gcol if String(g["type"]) == "traps" else Color(0.85, 0.6, 0.3)
			for k in tn:
				var an = TAU * float(k) / float(tn) + randf()
				arena.add_deploy("trap", self, pos + Vector3(cos(an), 0, sin(an)) * 2.0, 1.2, 10.0, {"col": tcol, "dmg": float(g["dmg"]) * mult, "stun": 0.5, "slow": 0.4, "slow_t": 1.5, "max": tn})
		"storm":
			var sn = int(g.get("n", 12))
			for i in sn:
				var sd = Vector3(0, 0, -1).rotated(Vector3.UP, randf() * TAU)
				var sp2 = arena.spawn_projectile(self, pos + Vector3(0, 1.1, 0), sd, 18.0 + randf() * 6.0, float(g["dmg"]) * mult, 6.0 + randf() * 3.0, false, proj_col(), 0.3)
				sp2.shape = "orb"
		"bulwark":
			heal(float(g.get("heal", 800.0)) * gp)
			shield_t = float(g.get("dur", 3.0)) * gp
			shield_reduce = float(g.get("reduce", 0.5))
			arena.burst(pos + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0), 12, 4.0)
		"chill":
			var cr = float(g.get("radius", 4.5))
			arena._flat_ring(pos, cr, Color(0.55, 0.85, 1.0), 0.35)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(pos) < cr + BODY_R * 0.5:
					e.take_damage(float(g.get("dmg", 250.0)) * mult, self)
					e.apply_slow(float(g.get("dur", 2.0)) * gp, float(g.get("amount", 0.5)))
					arena.burst(e.global_position + Vector3(0, 1.2, 0), Color(0.55, 0.85, 1.0), 8, 3.0)
		"siphon":
			var sr = float(g.get("radius", 3.6))
			arena._flat_ring(pos, sr, Color(0.9, 0.2, 0.35), 0.3)
			var dealt = 0.0
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(pos) < sr + BODY_R * 0.5:
					var dm = float(g.get("dmg", 600.0)) * mult
					e.take_damage(dm, self)
					dealt += dm
					arena.burst(e.global_position + Vector3(0, 1.2, 0), Color(0.9, 0.2, 0.35), 8, 3.0)
			if dealt > 0.0:
				heal(dealt * float(g.get("leech", 0.6)))
		"overdrive":
			haste_t = float(g.get("dur", 3.5)) * gp
			haste_f = float(g.get("f", 0.3))
			ammo = 3.0
			arena.burst(pos + Vector3(0, 0.6, 0), gcol, 12, 4.0)
		"armorgad":
			shield_t = float(g.get("dur", 3.0)) * gp
			shield_reduce = float(g.get("reduce", 0.5))
			arena.burst(pos + Vector3(0, 1.0, 0), Color(0.7, 0.6, 0.9), 12, 4.0)
	arena.floating_text(pos + Vector3(0, 3.3, 0), String(g["name"]), Color(0.8, 0.95, 1.0))
	return true


func _land_jet() -> void:
	jet_t = 0.0
	model.position.y = 0.0
	collision_mask = 1
	global_position = arena.free_spot(global_position)
	hist.clear()
	if star_key() == "tank":
		heal(800.0)
	arena.burst(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.6, 0.25), 10, 4.0)


func _clear_sats() -> void:
	for n in sat_nodes:
		if is_instance_valid(n):
			n.queue_free()
	sat_nodes.clear()


func _make_sats(n: int) -> void:
	_clear_sats()
	for i in n:
		var sp = Style.sphere(0.26, Color(0.5, 1.0, 0.95), 1.0, 0.04)
		sp.material_override.set_shader_parameter("flash", 0.5)
		add_child(sp)
		sat_nodes.append(sp)
	_update_sats()


func _update_sats() -> void:
	var tt = Time.get_ticks_msec() * 0.0035
	var n = sat_nodes.size()
	for i in n:
		var nd = sat_nodes[i]
		if not is_instance_valid(nd):
			continue
		var an = tt + TAU * float(i) / float(maxi(n, 1))
		nd.position = Vector3(cos(an) * 1.25, 1.2 + sin(an * 2.0) * 0.1, sin(an) * 1.25)
		nd.visible = i < sat_n


func _emerge() -> void:
	burrow_t = 0.0
	model.position.y = 0.0
	collision_mask = 1
	global_position = arena.free_spot(global_position)
	cloak_t = 0.0
	invuln = 0.0
	hist.clear()
	var s = sup()
	arena.slam(self, global_position, float(s["radius"]), float(s["dmg"]) * damage_mult(), float(s["stun"]))


func _reset_new() -> void:
	leech_t = 0.0
	chill = 0
	chill_t = 0.0
	bank = 0.0
	bank_t = 0.0
	armor_stacks = 0
	armor_t = 0.0
	store = 0.0
	burrow_t = 0.0
	_end_dig()
	thorn_t = 0.0
	oc_t = 0.0
	jet_t = 0.0
	heal_t = 0.0
	lift_t = 0.0
	_clear_sats()
	gad_cd = 0.0
	haste_t = 0.0
	if model != null:
		model.position.y = 0.0


func _roll_dice(s: Dictionary, mult: float) -> void:
	var r = randi_range(1, 6)
	var pos = global_position
	arena.floating_text(pos + Vector3(0, 3.6, 0), "Würfel: %d" % r, Color(1.0, 0.95, 0.7), true)
	match r:
		1:
			hp = maxf(1.0, hp - 500.0)
			arena.floating_text(pos + Vector3(0, 3.0, 0), "Pech!", Color(1.0, 0.4, 0.4))
		2:
			arena.slam(self, pos, 3.5, float(s["dmg"]) * 0.6 * mult, 0.0)
		3:
			boost_t = maxf(boost_t, 5.0)
		4:
			shield_t = 5.0
			shield_reduce = 0.5
		5:
			for i in 8:
				var dd = Vector3(0, 0, -1).rotated(Vector3.UP, TAU * float(i) / 8.0)
				var pr = arena.spawn_projectile(self, pos + Vector3(0, 1.1, 0), dd, 18.0, float(s["dmg"]) * mult, 9.0, false, proj_col(), 0.34)
				_style_proj(pr, data)
		6:
			heal(1500.0)
			boost_t = maxf(boost_t, 4.0)
			arena.slam(self, pos, 4.5, float(s["dmg"]) * 1.4 * mult, 0.4)
	arena.burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.5), 12, 4.0)


func _volley_shot(dir: Vector3, mult: float) -> void:
	if not alive or stun > 0.0 or arena == null or arena.ended:
		return
	_spawn_shot(dir, mult)
	model.kick = 0.7
	arena.sfx_at(global_position, "shoot", -8.0)


func _spawn_shot(dir: Vector3, mult: float) -> void:
	if data.has("gamble"):
		var gm = data["gamble"]
		var roll = randf_range(float(gm["lo"]), float(gm["hi"]))
		mult *= roll
		if roll >= float(gm["hi"]) * 0.85:
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Jackpot!", Color(1.0, 0.85, 0.2), true)
		elif roll <= float(gm["lo"]) * 1.4:
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Niete", Color(0.7, 0.7, 0.8))
	var lanes = attack_lanes(dir)
	if atk_kind() == "boom":
		lanes = [lanes[0]]
	for lane in lanes:
		var pr = arena.spawn_projectile(self, lane["o"] + Vector3(0, 1.1, 0), lane["d"], float(data["pspeed"]), float(data["damage"]) * mult, float(lane["len"]), bool(data["pierce"]), proj_col(), float(data["psize"]))
		_style_proj(pr, data)
		if data.has("echo"):
			get_tree().create_timer(float(data["echo"]["delay"])).timeout.connect(_echo_shot.bind(Vector3(lane["o"]), Vector3(lane["d"]), float(lane["len"]), mult))
		if data.has("pull"):
			pr.pull = float(data["pull"])
		if atk_kind() == "boom":
			pr.boom_lat = float(data["boom_lat"])


func proj_col() -> Color:
	return Skins.proj_color(model.skin, data["proj_color"]) if model != null else data["proj_color"]


func _style_proj(pr, d: Dictionary) -> void:
	pr.shape = String(d.get("shape", "orb"))
	pr.bounces = int(d.get("bounce", 0))
	pr.ally_fx = String(d.get("ally_fx", ""))
	pr.trail_zone = bool(d.get("trail_zone", false))
	pr.fx = d.get("fx", {})
	if pr.fx.has("split") and star_key() == "hotcore":
		pr.fx = {"split": {"mult": 0.5}}
	if star_key() == "stink" and pr.fx.has("cheese"):
		pr.fx = pr.fx.duplicate(true)
		pr.fx["cheese"]["dps"] = 300.0
	if star_key() == "ricochet":
		pr.bounces += 1
	if star_key() == "suction" and pr.fx.has("knock"):
		pr.fx = pr.fx.duplicate()
		pr.fx["pullin"] = 1.5
		pr.fx.erase("knock")
	if oc_t > 0.0:
		pr.fx = {"chain": {"r": float(sup()["chain_r"]), "mult": 0.8}}
		pr.dmg *= float(sup()["dmg_mult"])


func _lob(dir: Vector3, dist: float, mult: float) -> void:
	var lb = data["lob"]
	var land = lob_land(dir, dist)
	var params = {"col": data["proj_color"], "dir": _norm_dir(dir), "max": int(lb.get("max", 3))}
	for k in lb:
		if k != "kind" and k != "r" and k != "life":
			params[k] = lb[k]
	for k in ["dmg"]:
		if params.has(k):
			params[k] = float(params[k]) * mult
	var kind = String(lb["kind"])
	var r = float(lb["r"])
	var life = float(lb["life"])
	var me = self
	arena.lob(self, global_position + Vector3(0, 1.4, 0), land, String(data.get("shape", "orb")), data["proj_color"],
		func(): arena.add_deploy(kind, me, land, r, life, params))


# Nahkampf: trifft sofort alle Gegner in den Vorschau-Bahnen, nicht durch Wände
func _melee(dir: Vector3, mult: float) -> void:
	var lanes = attack_lanes(dir)
	var hit = []
	for lane in lanes:
		var cl = arena.clip_lane(lane)
		for f in arena.fighters:
			if not f.alive or not is_enemy(f) or hit.has(f):
				continue
			var v = f.global_position - Vector3(cl["o"])
			v.y = 0.0
			var t = v.dot(cl["d"])
			if t < -0.5 or t > float(cl["len"]) + BODY_R * 0.5:
				continue
			var lat = (v - Vector3(cl["d"]) * t).length()
			if lat <= float(cl["w"]) * 0.5:
				hit.append(f)
	var style = String(data.get("melee_style", ""))
	if style == "quake":
		hit.clear()
		for f in arena.fighters:
			if not f.alive or not is_enemy(f):
				continue
			var qv = f.global_position - global_position
			qv.y = 0.0
			if qv.length() <= float(data["range"]) + BODY_R:
				hit.append(f)
	var finisher = atk_kind() == "combo" and combo_n >= 2
	var dm = float(data["damage"]) * mult * (float(data.get("dmg3", 1.0)) if finisher else 1.0)
	for f in hit:
		f.take_damage(dm, self)
		if finisher and f.alive:
			f.knock = dir * 9.0
		arena.burst(f.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.95, 0.9), 6, 3.5)
		arena.sfx_at(f.global_position, "hit")
		if f.alive:
			match style:
				"rake":
					f.dot_t = 2.0
					f.dot_dps = 150.0
				"quake":
					var away = f.global_position - global_position
					away.y = 0.0
					f.knock = away.normalized() * 7.0
				"snap":
					var toward = global_position - f.global_position
					toward.y = 0.0
					f.knock = toward.normalized() * 6.0
					f.stun = maxf(f.stun, 0.4)
	var spr = float(data["spread3"]) if finisher else float(data["spread"])
	if style != "":
		arena.melee_fx(style, global_position, dir, float(data["range"]), Color(data["proj_color"]))
	else:
		arena.slash_fx(global_position, dir, float(data["range"]), spr, Color(data["proj_color"]), 9 if finisher else 5)
	if atk_kind() == "combo":
		combo_n = (combo_n + 1) % 3
		combo_t = 1.6


func do_super(dir: Vector3, dist: float = 0.0) -> bool:
	if alive and dig_t > 0.0:
		_surface()
		return true
	if not alive or stun > 0.0 or charge < 100.0 or dash != null:
		return false
	var spec = make_super_spec(dir, dist)
	return fire_super(spec)


func fire_super(spec: Dictionary) -> bool:
	var s = sup()
	var dir = Vector3(spec["dir"])
	face_dir = dir
	charge = 0.0
	supers_used += 1
	var mult = damage_mult()
	match String(spec["type"]):
		"ring", "cone", "beam":
			var pcol = Color(1.0, 0.55, 1.0) if String(spec["type"]) == "beam" and id == "mira" else super_color()
			if String(spec["type"]) != "beam":
				pcol = data["proj_color"]
			for lane in spec["lanes"]:
				var spr = arena.spawn_projectile(self, lane["o"] + Vector3(0, 1.1, 0), lane["d"], float(s["speed"]), float(s["dmg"]) * mult, float(lane["len"]), String(spec["type"]) == "beam", pcol, float(s["psize"]))
				_style_proj(spr, data)
				if s.has("shape"):
					spr.shape = String(s["shape"])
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
		"nutstorm":
			var nc = Vector3(spec["circle"]["c"])
			var nr = float(spec["circle"]["r"])
			arena._flat_ring(nc, nr, Color(0.85, 0.6, 0.3), float(s["delay"]) + 1.5)
			for i in int(s["n"]):
				var ang = TAU * float(i) / float(s["n"]) + randf() * 0.6
				var rr = nr * 0.95 * sqrt(float(i) / float(s["n"]))
				var np = nc + Vector3(cos(ang), 0, sin(ang)) * rr
				arena.bomb(self, np, float(s["blast"]), float(s["dmg"]) * mult, float(s["delay"]) + float(i) * float(s["step"]), Color(0.85, 0.6, 0.3))
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Nussregen!", Color(0.95, 0.75, 0.4), true)
		"dam":
			_build_dam(s)
		"dig":
			_start_dig(s)
		"bomb":
			arena.bomb(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dmg"]) * mult, float(s["delay"]), data["proj_color"])
		"pull":
			arena.vortex(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dmg"]) * mult, float(s["delay"]))
		"shield":
			arena.shield_area(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dur"]), float(s["reduce"]))
		"ram":
			var rl = spec["lanes"][0]
			dash = {"dir": rl["d"], "left": float(rl["len"]), "speed": float(s["speed"]), "w": float(rl["w"]),
				"dmg": float(s["dmg"]) * mult, "stun": float(s["stun"]), "hit": [], "carry": true}
			arena.burst(global_position + Vector3(0, 0.5, 0), Color(1, 0.7, 0.3), 10, 5.0)
		"leap":
			var dd = float(spec["dist"])
			var lc = Vector3(spec["circle"]["c"])
			var ldir = Vector3(lc.x - global_position.x, 0, lc.z - global_position.z)
			if ldir.length() > 0.05:
				ldir = ldir.normalized()
			else:
				ldir = dir
			dash = {"dir": ldir, "left": dd, "total": dd, "speed": float(s["speed"]), "w": 0.0, "dmg": 0.0, "stun": 0.0, "hit": [],
				"hop": true, "dest": Vector3(lc.x, 0.0, lc.z),
				"land": {"r": float(s["radius"]), "dmg": float(s["dmg"]) * mult, "stun": float(s["stun"])}}
			if dd < 0.3:
				arena.slam(self, global_position, float(s["radius"]), float(s["dmg"]) * mult, float(s["stun"]))
				dash = null
		"vault":
			var vd = Vector3(spec["dest"])
			var vlen = Vector2(vd.x - global_position.x, vd.z - global_position.z).length()
			dash = {"dir": dir, "left": vlen, "total": vlen, "speed": float(s["speed"]), "w": float(s["width"]),
				"dmg": float(s["dmg"]) * mult, "stun": float(s["stun"]), "hit": [], "hop": true, "dest": vd}
			arena.burst(global_position + Vector3(0, 0.5, 0), Color(0.9, 0.9, 1.0), 10, 4.0)
		"strike":
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.6, 0.4, 1.0), 14, 5.0)
			var sc = Vector3(spec["circle"]["c"])
			global_position = Vector3(sc.x, 0.0, sc.z)
			hist.clear()
			var tgt = spec.get("target", null)
			if tgt != null and is_instance_valid(tgt) and tgt.alive:
				var fv = tgt.global_position - global_position
				fv.y = 0.0
				if fv.length() > 0.05:
					face_dir = fv.normalized()
			for e in arena.fighters:
				if e.alive and is_enemy(e) and Vector2(e.global_position.x - sc.x, e.global_position.z - sc.z).length() < float(s["radius"]) + BODY_R * 0.5:
					e.take_damage(float(s["dmg"]) * mult, self)
					arena.impact_fx(e.global_position + Vector3(0, 1.0, 0), "sickle", Color(0.7, 0.4, 1.0), face_dir)
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.6, 0.4, 1.0), 14, 5.0)
			cloak_t = float(s["cloak"])
		"tele":
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.95, 0.25, 0.35), 12, 5.0)
			global_position = Vector3(spec["circle"]["c"].x, 0.0, spec["circle"]["c"].z)
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.95, 0.25, 0.35), 12, 5.0)
			boost_t = maxf(boost_t, float(s["boost"]))
			hist.clear()
		"cover":
			arena.make_cover(self, spec["circle"]["c"], dir, float(s["life"]), float(s["hp"]))
		"pad":
			arena.add_deploy("pad", self, spec["circle"]["c"], float(s["radius"]), float(s["life"]),
				{"col": Color(0.5, 1.0, 0.7), "dir": dir, "dist": float(s["dist"]), "max": 1})
		"swap":
			var old = global_position
			arena.add_deploy("decoy", self, old, 1.0, float(s["life"]), {"id": id, "hp": float(s["hp"]), "yaw": model.rotation.y, "max": 1})
			arena.burst(old + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 12, 5.0)
			global_position = Vector3(spec["circle"]["c"].x, 0.0, spec["circle"]["c"].z)
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.8, 0.6, 1.0), 12, 5.0)
			hist.clear()
		"watch":
			arena.add_deploy("watch", self, spec["circle"]["c"], float(s["radius"]), float(s["life"]), {"col": Color(1.0, 0.8, 0.3), "max": 1})
		"relocate":
			arena.relocate_deploys(self, spec["circle"]["c"], float(s["radius"]))
		"wind":
			var lw = spec["lanes"][0]
			var cw2 = Vector3(lw["o"]) + Vector3(lw["d"]) * float(lw["len"]) * 0.5
			arena.add_deploy("wind", self, cw2, float(lw["w"]) * 0.5, float(s["life"]), {"col": Color(0.8, 0.95, 1.0), "dir": dir, "len": float(lw["len"]), "w": float(lw["w"]), "max": 1})
		"line":
			var ll = spec["lanes"][0]
			var pa = Vector3(ll["o"])
			var pb = pa + Vector3(ll["d"]) * float(ll["len"])
			var mine = self
			arena.warn_line(pa, pb, float(s["delay"]), Color(1.0, 0.4, 0.8), func():
				arena.add_deploy("line", mine, (pa + pb) * 0.5, 1.0, float(s["life"]), {"col": Color(1.0, 0.4, 0.8), "a": pa, "b": pb, "w": float(s["w"]), "dmg": float(s["dmg"]) * mult, "max": 1}))
		"jet":
			var jl = spec["lanes"][0]
			arena.jet_fx(global_position, dir, float(jl["len"]), float(jl["w"]))
			for f in arena.fighters:
				if f.alive and is_enemy(f):
					var v = f.global_position - global_position
					v.y = 0.0
					var along = v.dot(dir)
					if along > -0.4 and along < float(jl["len"]) and (v - dir * along).length() < float(jl["w"]) * 0.5 + 0.3 and arena.line_clear(global_position, f.global_position):
						f.take_damage(float(s["dmg"]) * mult, self)
						f.knock = dir * sqrt(72.0 * float(s["push"]))
		"split":
			for lane in spec["lanes"]:
				var sp = arena.spawn_projectile(self, lane["o"] + Vector3(0, 1.1, 0), lane["d"], float(s["speed"]), float(s["dmg"]) * mult, float(lane["len"]), false, data["proj_color"], float(s["psize"]))
				sp.shape = "ball"
				sp.bounces = int(s["bounce"])
		"parry":
			parry_t = float(s["dur"])
			parry_info = {"r": float(s["radius"]), "dmg": float(s["dmg"]) * mult, "stun": float(s["stun"])}
			arena.burst(global_position + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.4), 10, 4.0)
		"linkally":
			var best = null
			var bd = float(s["radius"])
			for f in arena.fighters:
				if f != self and f.alive and f.team == team and f.global_position.distance_to(global_position) < bd:
					bd = f.global_position.distance_to(global_position)
					best = f
			if best != null:
				link_t = float(s["dur"])
				link_partner = best
				best.link_t = float(s["dur"])
				best.link_partner = self
				arena.burst(best.global_position + Vector3(0, 1.0, 0), Color(0.7, 0.8, 1.0), 12, 4.0)
				arena.floating_text(global_position + Vector3(0, 3.0, 0), "Verbunden", Color(0.7, 0.8, 1.0))
			else:
				shield_t = float(s["dur"])
				shield_reduce = 0.3
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.7, 0.8, 1.0), 12, 4.0)
		"silence":
			arena.silence_area(self, global_position, float(s["radius"]), float(s["dmg"]) * mult, float(s["slow"]), float(s["slow_t"]))
		"cloak":
			cloak_t = float(s["dur"])
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.6, 0.4, 1.0), 14, 4.0)
		"focus":
			focus_t = float(s["dur"])
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.5), 12, 4.0)
		"swarm":
			_start_swarm()
		"fog":
			arena.fog_area(self, spec["circle"]["c"], float(spec["circle"]["r"]), float(s["dur"]), float(s["slow"]), float(s["dmg"]) * mult)
		"timebubble":
			arena.add_deploy("timebubble", self, spec["circle"]["c"], float(s["radius"]), float(s["life"]), {"col": Color(1.0, 0.85, 0.4), "slow": float(s["slow"]), "pslow": float(s["pslow"]), "max": 1})
		"clone":
			arena.add_deploy("decoy", self, global_position + dir * 1.6, 1.0, float(s["dur"]), {"id": id, "hp": float(s["hp"]), "yaw": model.rotation.y, "mimic": true, "max": 1})
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 12, 4.0)
		"stop":
			arena._flat_ring(global_position, float(s["radius"]), Color(1.0, 0.85, 0.4), 0.35)
			arena.add_shake(0.6)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < float(s["radius"]) + BODY_R * 0.5:
					e.stun = maxf(e.stun, float(s["dur"]))
					e.bank_t = float(s["dur"])
					e.bank = 0.0
					e.last_hit_by = self
					arena.burst(e.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.85, 0.4), 10, 3.0)
		"frostnova":
			arena._flat_ring(global_position, float(s["radius"]), Color(0.65, 0.92, 1.0), 0.35)
			arena.add_shake(0.5)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < float(s["radius"]) + BODY_R * 0.5:
					e.take_damage(float(s["dmg"]) * mult, self)
					e.add_chill(int(s["stacks"]), self)
		"portal":
			var pa = arena.add_deploy("portal", self, global_position, float(s["radius"]), float(s["life"]), {"col": Color(0.6, 0.9, 1.0), "max": 2})
			var pb = arena.add_deploy("portal", self, spec["circle"]["c"], float(s["radius"]), float(s["life"]), {"col": Color(1.0, 0.7, 0.4), "max": 2})
			pa.p["mate"] = pb
			pb.p["mate"] = pa
			pa.used[self] = 0.0
			pb.used[self] = 0.0
		"burst":
			var bdm = clampf(store * 0.9, float(s["min"]), float(s["cap"]))
			store = 0.0
			armor_stacks = 0
			arena._flat_ring(global_position, float(s["radius"]), Color(0.7, 0.95, 1.0), 0.3)
			arena.add_shake(1.0)
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.7, 0.95, 1.0), 24, 7.0)
			for e in arena.fighters:
				if e.alive and is_enemy(e):
					var off = e.global_position - global_position
					off.y = 0.0
					if off.length() < float(s["radius"]) + BODY_R * 0.5:
						e.take_damage(bdm, self)
						e.stun = maxf(e.stun, float(s["stun"]))
						e.knock = off.normalized() * 8.0
		"bloodmoon":
			leech_t = float(s["dur"])
			boost_t = maxf(boost_t, float(s["dur"]))
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.9, 0.2, 0.3), 16, 5.0)
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Blutmond!", Color(1.0, 0.3, 0.4), true)
		"jetpack":
			jet_t = float(s["dur"]) + (1.5 if star_key() == "tank" else 0.0)
			boost_t = maxf(boost_t, jet_t)
			arena.burst(global_position + Vector3(0, 0.4, 0), Color(1.0, 0.6, 0.2), 16, 6.0)
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Jetpack!", Color(1.0, 0.75, 0.3), true)
		"satshield":
			sat_n = int(s["sats"]) + (1 if star_key() == "fourth" else 0)
			sat_t = float(s["dur"])
			_make_sats(sat_n)
		"gravity":
			arena._flat_ring(global_position, float(s["radius"]), Color(0.7, 0.6, 0.9), 0.4)
			arena.add_shake(0.6)
			for e in arena.fighters:
				if e.alive and is_enemy(e) and e.global_position.distance_to(global_position) < float(s["radius"]) + BODY_R * 0.5:
					e.lift_t = float(s["dur"])
					e.lift_dmg = float(s["dmg"]) * mult
					e.lift_src = self
					e.stun = maxf(e.stun, float(s["dur"]))
					arena.burst(e.global_position + Vector3(0, 1.0, 0), Color(0.7, 0.6, 0.85), 10, 4.0)
		"dice":
			_roll_dice(s, mult)
		"thornaura":
			thorn_t = float(s["dur"])
			thorn_acc = 0.0
			boost_t = maxf(boost_t, float(s["dur"]))
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.5, 0.95, 0.4), 16, 5.0)
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Dornenkranz!", Color(0.6, 1.0, 0.5), true)
		"overcharge":
			oc_t = float(s["dur"])
			arena.burst(global_position + Vector3(0, 1.0, 0), Color(0.4, 0.9, 1.0), 16, 5.0)
			arena.floating_text(global_position + Vector3(0, 3.0, 0), "Überladen!", Color(0.5, 0.95, 1.0), true)
		"burrow":
			burrow_t = float(s["dur"])
			invuln = maxf(invuln, float(s["dur"]))
			cloak_t = float(s["dur"])
			boost_t = maxf(boost_t, float(s["dur"]))
			arena.burst(global_position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.35), 14, 5.0)
		"salvo":
			var ln = spec["lanes"][0]
			for i in int(s["n"]):
				var c = Vector3(ln["o"]) + Vector3(ln["d"]) * (float(s["start"]) + float(i) * float(s["spacing"]))
				if arena.block_at(c) != null:
					break
				arena.bomb(self, c, float(s["radius"]), float(s["dmg"]) * mult, float(s["delay"]) + float(i) * float(s["step"]), data["proj_color"])
	model.kick = 1.5
	model.play_cast()
	arena.sfx_at(global_position, "super", -2.0)
	return true


func add_charge(amount: float) -> void:
	charge = minf(100.0, charge + amount * (1.0 + star_val("charge")))


func heal(amount: float, show: bool = true) -> void:
	if not alive:
		return
	var before = hp
	hp = minf(max_hp, hp + amount)
	if show and hp > before:
		arena.floating_text(global_position + Vector3(0, 2.4, 0), "+" + str(int(hp - before)), Color(0.4, 1.0, 0.5))


func add_cube() -> void:
	arena.add_team_cube(self)


# Teamstand übernehmen (im Duo teilen beide Teammitglieder denselben Wert)
func set_power(p: int, mine: bool) -> void:
	var gain = p - power
	power = p
	max_hp = base_hp * (1.0 + 0.1 * float(power))
	if alive and gain > 0:
		hp = minf(max_hp, hp + base_hp * 0.1 * float(gain))
		arena.floating_text(global_position + Vector3(0, 2.6, 0), "+%d Team-Power" % gain if arena.mode == "duo" else "+1 Power", Color(0.5, 1.0, 0.55), mine)
		if mine:
			arena.sfx_at(global_position, "pickup", -2.0)


func take_damage(amount: float, source) -> void:
	if not alive or invuln > 0.0 or dig_t > 0.0:
		return
	if source != null and source != self and source.team == team:
		return
	if sat_n > 0:
		sat_n -= 1
		arena.burst(global_position + Vector3(0, 1.4, 0), Color(0.5, 0.9, 1.0), 8, 4.0)
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Abgefangen", Color(0.6, 0.95, 1.0))
		if star_key() == "feedback":
			heal(350.0, false)
		return
	if star_key() == "dense":
		amount *= 0.88
	amount *= 1.0 - star_val("dr")
	if bank_t > 0.0:
		bank += amount
		arena.burst(global_position + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.5), 2, 2.0)
		return
	if parry_t > 0.0:
		parry_t = 0.0
		var pi = parry_info
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Gekontert!", Color(1.0, 0.9, 0.3), true)
		arena.slam(self, global_position, float(pi["r"]), float(pi["dmg"]), float(pi["stun"]))
		return
	if shield_t > 0.0:
		amount *= (1.0 - shield_reduce)
	if mark_t > 0.0:
		amount *= 1.25
	if data.get("passive", "") == "armor":
		amount *= 1.0 - 0.06 * float(armor_stacks)
		armor_stacks = mini(5, armor_stacks + 1)
		armor_t = 4.0
		store = minf(4500.0, store + amount)
	if link_t > 0.0 and link_partner != null and is_instance_valid(link_partner) and link_partner.alive:
		var share = amount * 0.5
		amount -= share
		link_partner.link_hit(share, source)
	hp -= amount
	damage_taken += amount
	since_hit = 0.0
	regen_active = false
	if source != null and source != self:
		var lf = source.leech_frac()
		if lf > 0.0:
			source.heal(amount * lf, false)
		last_hit_by = source
		source.add_charge(amount / 38.0)
		source.damage_done += amount
	model.hit_flash()
	var col = Color(1.0, 0.9, 0.3)
	if is_player:
		col = Color(1.0, 0.4, 0.4)
		arena.add_shake(0.45)
		Sfx.play("hurt", -3.0)
	arena.floating_text(global_position + Vector3(0, 2.4, 0), str(int(amount)), col, amount >= 1500.0)
	if source != null and source != self:
		var kd = global_position - source.global_position
		kd.y = 0.0
		if kd.length() > 0.01:
			knock += kd.normalized() * minf(3.0, amount / 450.0)
		if source.is_player:
			arena.add_shake(0.35 if amount >= 1500.0 else 0.12)
	if hp <= 0.0:
		if source != null and source != self and source.is_player:
			arena.hit_stop(0.07)
		die(source if source != null else last_hit_by)


func link_hit(amount: float, source) -> void:
	if not alive:
		return
	hp -= amount
	since_hit = 0.0
	model.hit_flash()
	arena.floating_text(global_position + Vector3(0, 2.4, 0), str(int(amount)), Color(0.7, 0.8, 1.0))
	if hp <= 0.0:
		die(source if source != null else last_hit_by)


func apply_ally_fx(fx: String, dmg: float, src) -> void:
	if fx == "heal":
		heal(dmg * 0.9)
		return
	if fx == "mark":
		buff_t = 4.0
		heal(350.0)
		arena.floating_text(global_position + Vector3(0, 3.0, 0), "Stern +20%", Color(1.0, 0.9, 0.4))


func die(killer) -> void:
	if killer != null and is_instance_valid(killer) and killer != self and killer.has_method("star_val") and killer.alive:
		var kh = killer.star_val("killheal")
		if kh > 0.0:
			killer.heal(killer.max_hp * kh)
	alive = false
	hp = 0.0
	_reset_new()
	dot_t = 0.0
	dash = null
	collision_mask = 1
	model.position.y = 0.0
	cloak_t = 0.0
	focus_t = 0.0
	_clear_swarm()
	collision_layer = 0
	move_dir = Vector3.ZERO
	model.dead = true
	arena.on_fighter_died(self, killer)
	die_tween = create_tween()
	die_tween.set_parallel(true)
	die_tween.tween_property(model, "scale", Vector3(1.2, 0.05, 1.2), 0.3).set_delay(0.35)
	die_tween.chain().tween_callback(func(): visible = false)


func respawn(pos: Vector3, look: Vector3) -> void:
	if die_tween != null and die_tween.is_valid():
		die_tween.kill()
	alive = true
	model.dead = false
	hp = max_hp
	ammo = 3.0
	stun = 0.0
	knock = Vector3.ZERO
	boost_t = 0.0
	_reset_new()
	dot_t = 0.0
	dash = null
	collision_mask = 1
	model.position.y = 0.0
	since_hit = 0.0
	regen_active = false
	invuln = 2.0
	shield_t = 0.0
	cloak_t = 0.0
	focus_t = 0.0
	slow_t = 0.0
	reveal_t = 0.0
	root_t = 0.0
	mark_t = 0.0
	parry_t = 0.0
	link_t = 0.0
	link_partner = null
	buff_t = 0.0
	combo_n = 0
	_clear_swarm()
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
