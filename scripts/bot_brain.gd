class_name BotBrain
extends RefCounted
# Bot-Verhalten. Bots sehen nur Gegner mit freier Sicht (keine versteckten Ziele), reagieren verzögert,
# zielen auf eine veraltete Position mit Zielfehler und setzen den Super nur ein, wenn er laut eigener
# (verzögerter) Wahrnehmung treffen würde. Schwierigkeiten unterscheiden sich nur in Wahrnehmung und Genauigkeit.

var f = null
var arena = null
var d = {}
var think_t = 0.0
var target = null
var goal = Vector3.ZERO
var strafe = 1.0
var react_t = 0.0
var shoot_cd = 1.0
var super_cd = 5.0
var aim_err = 0.0
var aim_err_t = 0.0
var low_hp = false
var crate_t = null
var wp = null
var safe_goal = false


func _init(p_f, p_arena, p_d) -> void:
	f = p_f
	arena = p_arena
	d = p_d
	reset()


func reset() -> void:
	think_t = randf() * 0.3
	shoot_cd = 0.8 + randf()
	super_cd = 3.0 + randf() * 4.0
	target = null
	react_t = 0.0
	crate_t = null
	wp = null
	goal = Vector3.ZERO


# ---------------- Hauptschleife ----------------

func update(delta: float) -> void:
	think_t -= delta
	shoot_cd -= delta
	super_cd -= delta
	aim_err_t -= delta
	if target != null:
		react_t = maxf(0.0, react_t - delta)
	if think_t <= 0.0:
		think_t = float(d["think"]) * randf_range(0.8, 1.2)
		_think()
	if aim_err_t <= 0.0:
		aim_err_t = float(d["aim_int"]) * randf_range(0.8, 1.3)
		_new_aim_error()
	_act()


func _new_aim_error() -> void:
	var dist = 8.0
	if target != null:
		dist = f.global_position.distance_to(target.global_position)
	var deg = randf_range(-1.0, 1.0) * (float(d["err"]) + float(d["err_d"]) * dist)
	if randf() < float(d["miss"]):
		deg += (1.0 if randf() < 0.5 else -1.0) * randf_range(9.0, 18.0)
	aim_err = deg_to_rad(deg)


func _think() -> void:
	low_hp = f.hp < f.max_hp * 0.3
	if randf() < 0.3:
		strafe = -strafe
	var best = null
	var bs = 9999.0
	for e in arena.fighters:
		if not f.is_enemy(e) or not e.alive or not e.visible:
			continue
		var dist = e.global_position.distance_to(f.global_position)
		if dist > 17.0 or not arena.can_see(f, e):
			continue
		var score = dist - float(e.gems) * 1.5 - float(e.bounty) * 1.5
		if arena.team_mode():
			score -= (1.0 - e.hp / e.max_hp) * 3.0
			for al in arena.fighters:
				if al != f and al.alive and not f.is_enemy(al) and al.brain != null and al.brain.target == e:
					score -= 3.0
		if score < bs:
			bs = score
			best = e
	if best != target:
		if best != null:
			react_t = float(d["react"]) * randf_range(0.8, 1.3)
		target = best
	_pick_goal()
	_try_super()


func _pick_goal_ball(pos: Vector3) -> void:
	if arena.ball == null:
		return
	if target != null and not low_hp and target.global_position.distance_to(pos) < float(f.data["range"]) * 0.7:
		return
	var bp = arena.ball.position
	bp.y = 0.0
	var side = -1.0 if f.team == 0 else 1.0
	var own_goal = Vector3(side * (arena.half - 1.5), 0, 0)
	var foe_goal = -own_goal
	if low_hp:
		goal = Vector3(f.get_meta("spawn"))
		return
	var to_goal = (foe_goal - bp)
	to_goal.y = 0.0
	to_goal = to_goal.normalized()
	if f.hrole == "def" and (bp.x * side) < 0.0:
		# Ball in der Gegnerhälfte: zwischen Ball und eigenem Tor bleiben
		goal = Vector3((own_goal.x + bp.x) * 0.5, 0, bp.z * 0.5)
		return
	var rel = pos - bp
	rel.y = 0.0
	if rel.dot(to_goal) > -0.5:
		goal = bp - to_goal * 2.2
	else:
		goal = bp + to_goal * 4.0


func _pick_goal() -> void:
	crate_t = null
	safe_goal = false
	var pos = f.global_position
	if arena.gas_active and Vector2(pos.x, pos.z).length() > arena.gas_radius - 4.0:
		goal = Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
		return
	var role = String(f.data["ai"])
	match arena.mode:
		"ball":
			_pick_goal_ball(pos)
			return
		"bounty", "knock":
			if target != null and not low_hp:
				return
			if low_hp:
				goal = Vector3(f.get_meta("spawn"))
				return
			var prey = null
			var bd = 9999.0
			for e in arena.fighters:
				if not f.is_enemy(e) or not e.alive:
					continue
				var sc = e.global_position.distance_to(pos) - float(e.bounty) * 3.0
				if sc < bd:
					bd = sc
					prey = e
			if prey != null:
				goal = prey.global_position
			return
		"zone":
			if target != null and not low_hp and target.global_position.distance_to(pos) < float(f.data["range"]):
				return
			if low_hp:
				goal = Vector3(f.get_meta("spawn"))
			elif goal.length() > 3.5 or randf() < 0.1:
				goal = Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
			return
		"gems":
			if target != null and not low_hp:
				return
			var g = arena.nearest_gem(pos, 30.0)
			if g != null:
				goal = g
			elif goal.distance_to(pos) < 2.0 or randf() < 0.15:
				goal = Vector3(randf_range(-5.0, 5.0), 0, randf_range(-8.0, 8.0))
			return
		"heist":
			if target != null and target.global_position.distance_to(pos) < float(f.data["range"]) * 1.1:
				return
			var own = arena.safe_of(f.team)
			var foe = arena.safe_of(1 - f.team)
			if low_hp and own != null:
				goal = own["pos"] + Vector3(signf(-own["pos"].x) * 4.0, 0, 0)
			elif f.hrole == "def" and own != null:
				if goal.distance_to(own["pos"]) > 8.0 or randf() < 0.2:
					goal = own["pos"] + Vector3(signf(-own["pos"].x) * randf_range(3.0, 7.0), 0, randf_range(-6.0, 6.0))
			elif foe != null:
				goal = foe["pos"]
				safe_goal = true
			return
	if target != null and not low_hp:
		return
	if low_hp and target == null:
		var bp = _nearest_bush(pos, 15.0)
		if bp != null:
			goal = bp
			return
	var cube = arena.nearest_cube(pos, 18.0)
	if cube != null:
		goal = cube
		return
	if target != null:
		return
	if arena.team_mode():
		var al2 = _nearest_ally()
		if al2 != null:
			var dal = al2.global_position.distance_to(pos)
			if (role == "support" and dal > 4.5) or dal > 11.0 or (low_hp and dal > 3.0):
				goal = al2.global_position
				return
	var cr = arena.nearest_crate(pos, 16.0)
	if cr != null:
		crate_t = cr
		goal = cr
		return
	if goal.distance_to(pos) < 2.0 or randf() < 0.1:
		var a = randf() * TAU
		var safe = arena.gas_radius if arena.gas_active else 30.0
		var r = randf_range(2.0, maxf(3.0, safe - 5.0))
		goal = Vector3(cos(a), 0, sin(a)) * minf(r, arena.half - 3.0)


func _nearest_bush(pos: Vector3, maxd: float):
	var best = null
	var bd = maxd
	for b in arena.bush_list:
		var dist = Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length()
		if dist < bd:
			bd = dist
			best = b["pos"]
	return best


func _nearest_ally():
	var best = null
	var bd = 9999.0
	for a in arena.fighters:
		if a == f or a.team != f.team or not a.alive:
			continue
		var dist = a.global_position.distance_to(f.global_position)
		if dist < bd:
			bd = dist
			best = a
	return best


# ---------------- Bewegung und Schießen ----------------

func _avoid(desired: Vector3) -> Vector3:
	if desired.length() < 0.05:
		return desired
	var dn = desired.normalized()
	var p = f.global_position
	if arena.block_at(p + dn * 1.5) == null and arena.block_at(p + dn * 0.8) == null:
		return dn
	for a in [0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		var nd = dn.rotated(Vector3.UP, a)
		if arena.block_at(p + nd * 1.5) == null:
			return nd
	return dn.rotated(Vector3.UP, 1.6)


func _ideal_dist() -> float:
	var rng_d = float(f.data["range"])
	match String(f.data["ai"]):
		"tank":
			return rng_d * 0.45
		"sniper":
			return rng_d * 0.8
		"ranged":
			return rng_d * 0.75
		"assassin":
			return rng_d * 0.4
		"support":
			return rng_d * 0.7
	return rng_d * 0.62


func _act() -> void:
	var pos = f.global_position
	var desired = Vector3.ZERO
	var rng_d = float(f.data["range"])
	var role = String(f.data["ai"])
	var push = false
	if arena.mode == "heist" and f.hrole == "att" and not low_hp and arena.safe_of(1 - f.team) != null:
		push = target == null or pos.distance_to(target.global_position) > 5.5
	if target != null and target.alive and not push:
		var to_t = target.global_position - pos
		to_t.y = 0.0
		var dist = to_t.length()
		var dirt = to_t / maxf(dist, 0.01)
		var ideal = _ideal_dist()
		var side = Vector3(-dirt.z, 0, dirt.x) * strafe
		if low_hp:
			desired = -dirt * 0.8 + side * 0.5
		elif role == "assassin" and dist > 5.5:
			desired = dirt + side * 0.2
			var bp = _nearest_bush_toward(target.global_position, pos)
			if bp != null and not arena.in_bush(pos):
				desired = (bp - pos).normalized()
		elif dist > ideal + 1.5:
			desired = dirt + side * 0.35
		elif dist < ideal - 2.0:
			desired = -dirt * 0.8 + side * 0.6
		else:
			desired = side
		if role == "support" and not low_hp:
			var al = _nearest_ally()
			if al != null and al.global_position.distance_to(pos) > 7.0:
				desired += (al.global_position - pos).normalized() * 0.9
		f.face_dir = dirt
		_try_shoot_target(dist)
	elif (safe_goal or push) and arena.mode == "heist":
		if target != null and target.alive:
			_try_shoot_target(pos.distance_to(target.global_position))
		var foe = arena.safe_of(1 - f.team)
		if foe != null:
			var to_s = foe["pos"] - pos
			to_s.y = 0.0
			var ds = to_s.length()
			f.face_dir = to_s / maxf(ds, 0.01)
			if ds <= rng_d * 0.9 and arena.line_clear_to(pos, foe["pos"], 1.6):
				desired = Vector3(-f.face_dir.z, 0, f.face_dir.x) * strafe * 0.5
				if shoot_cd <= 0.0 and f.ammo >= 1.0 and f.stun <= 0.0:
					f.shoot(f.face_dir.rotated(Vector3.UP, aim_err * 0.4))
					shoot_cd = 0.4 + randf() * 0.3
				_try_super_safe(foe)
			else:
				desired = f.face_dir
	elif _enemy_decoy() != null:
		var dd = _enemy_decoy()
		var to_d = dd.global_position - pos
		to_d.y = 0.0
		var ddist = to_d.length()
		if ddist > 0.01:
			f.face_dir = to_d / ddist
		if ddist < rng_d * 0.9:
			desired = Vector3(-f.face_dir.z, 0, f.face_dir.x) * strafe * 0.4
			if shoot_cd <= 0.0 and f.ammo >= 1.0 and f.stun <= 0.0 and f.dash == null and react_t <= 0.0:
				f.shoot(f.face_dir.rotated(Vector3.UP, aim_err * 0.5), ddist)
				shoot_cd = 0.5 + randf() * 0.3
		else:
			desired = f.face_dir
	elif crate_t != null:
		var to_c = crate_t - pos
		to_c.y = 0.0
		var dc = to_c.length()
		if dc > 0.01:
			f.face_dir = to_c / dc
		if dc < rng_d * 0.8:
			if shoot_cd <= 0.0 and f.ammo >= 1.0 and arena.line_clear_to(pos, crate_t, 1.0):
				f.shoot(f.face_dir)
				shoot_cd = 0.6
		else:
			desired = f.face_dir
	else:
		var to_g = goal - pos
		to_g.y = 0.0
		if to_g.length() > 1.0:
			desired = to_g.normalized()
			f.face_dir = desired
	if arena.gas_active and Vector2(pos.x, pos.z).length() > arena.gas_radius - 0.5:
		var back = -pos
		back.y = 0.0
		desired = back.normalized()
	desired = _avoid(desired)
	f.move_dir = desired.normalized() if desired.length() > 0.05 else Vector3.ZERO


func _enemy_decoy():
	var best = null
	var bd = float(f.data["range"]) * 1.4
	var pos = f.global_position
	for d in arena.deploys:
		if not is_instance_valid(d) or d.done or d.kind != "decoy":
			continue
		if d.owner_f == null or not is_instance_valid(d.owner_f) or d.owner_f.team == f.team:
			continue
		var dd = pos.distance_to(d.global_position)
		if dd < bd and arena.line_clear(pos, d.global_position):
			bd = dd
			best = d
	return best


func _nearest_bush_toward(tpos: Vector3, pos: Vector3):
	var best = null
	var bd = 9999.0
	var dt = pos.distance_to(tpos)
	for b in arena.bush_list:
		var bp = b["pos"]
		var to_me = Vector2(bp.x - pos.x, bp.z - pos.z).length()
		var to_t = Vector2(bp.x - tpos.x, bp.z - tpos.z).length()
		if to_me < 9.0 and to_t < dt - 2.0 and to_t < bd:
			bd = to_t
			best = bp
	return best


func _aim_point(e) -> Vector3:
	# veraltete Position plus teilweises Vorhalten
	var p = e.pos_ago(float(d["lag"]))
	var dist = f.global_position.distance_to(p)
	var spd = float(f.data["pspeed"])
	p += e.vel_est() * (dist / spd) * float(d["lead"])
	return p


func _try_shoot_target(_dist: float) -> void:
	if react_t > 0.0 or shoot_cd > 0.0 or f.ammo < 1.0 or f.stun > 0.0 or f.dash != null:
		return
	if not arena.can_see(f, target):
		return
	var pos = f.global_position
	var ap = _aim_point(target)
	var da = pos.distance_to(ap)
	if da > float(f.data["range"]) * 0.97:
		return
	if not arena.line_clear(pos, ap) or not arena.line_clear(pos, target.global_position):
		return
	var dir = ap - pos
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	f.shoot(dir.normalized().rotated(Vector3.UP, aim_err), da)
	shoot_cd = 0.35 + randf() * 0.4 + (0.25 if Game.difficulty == "easy" else 0.0)


# ---------------- Super ----------------

func _lane_hits(lane: Dictionary, p: Vector3) -> bool:
	var v = p - lane["o"]
	v.y = 0.0
	var t = v.dot(lane["d"])
	if t < 0.0 or t > float(lane["len"]) + 0.3:
		return false
	var lat = (v - lane["d"] * t).length()
	return lat <= float(lane["w"]) * 0.5


func _visible_enemies() -> Array:
	var out = []
	for e in arena.fighters:
		if f.is_enemy(e) and e.alive and e.visible and arena.can_see(f, e):
			out.append(e)
	return out


func _try_super_safe(foe) -> void:
	if f.charge < 100.0 or super_cd > 0.0 or f.stun > 0.0:
		return
	var s = f.sup()
	if String(s["type"]) == "slam" and f.global_position.distance_to(foe["pos"]) < float(s["radius"]) + 1.0:
		f.fire_super(f.make_super_spec(f.face_dir))
		super_cd = float(d["super_cd"])


func _try_super() -> void:
	if f.charge < 100.0 or super_cd > 0.0 or f.stun > 0.0 or f.dash != null or not f.alive:
		return
	var s = f.sup()
	var pos = f.global_position
	var enemies = _visible_enemies()
	var spec = null
	match String(s["type"]):
		"slam":
			var r = float(s["radius"]) * 0.92
			var n = 0
			for e in enemies:
				if e.pos_ago(float(d["lag"])).distance_to(pos) < r:
					n += 1
			if n >= 1 and react_t <= 0.0:
				spec = f.make_super_spec(f.face_dir)
		"heal":
			var need = f.hp < f.max_hp * 0.6
			for a in arena.fighters:
				if a != f and a.team == f.team and a.alive and a.global_position.distance_to(pos) < float(s["radius"]) * 0.9 and a.hp < a.max_hp * 0.55:
					need = true
			if need:
				spec = f.make_super_spec(f.face_dir)
		"boost", "shield":
			var close = false
			for e in enemies:
				if e.global_position.distance_to(pos) < float(f.data["range"]) * 1.3:
					close = true
			if close and (f.ammo < 2.0 or f.hp < f.max_hp * 0.75):
				spec = f.make_super_spec(f.face_dir)
		"cover", "pad", "swap", "watch", "relocate", "wind":
			if target != null and enemies.has(target):
				var tp2 = target.pos_ago(float(d["lag"]))
				var dd2 = pos.distance_to(tp2)
				var dir2 = (tp2 - pos)
				dir2.y = 0.0
				if dir2.length() > 0.1:
					dir2 = dir2.normalized()
					var ty = String(s["type"])
					if ty == "cover" and dd2 < 8.0 and (low_hp or dd2 < 6.0):
						spec = f.make_super_spec(dir2, minf(3.2, dd2 - 1.0))
					elif ty == "pad" and dd2 > 7.0 and dd2 < 13.0:
						spec = f.make_super_spec(dir2, 1.5)
					elif ty == "swap" and dd2 < float(s["range"]) + 3.0:
						if low_hp:
							spec = f.make_super_spec(-dir2, float(s["range"]))
						else:
							spec = f.make_super_spec(dir2, minf(dd2 - 1.5, float(s["range"])))
					elif (ty == "watch" or ty == "relocate") and dd2 < float(s["range"]) + float(s["radius"]) * 0.5:
						spec = f.make_super_spec(dir2, minf(dd2, float(s["range"])))
					elif ty == "wind" and dd2 < float(s["range"]) + 3.0:
						spec = f.make_super_spec(dir2, clampf(dd2, 3.0, float(s["range"])))
		"timebubble", "portal":
			if target != null and enemies.has(target) and react_t <= 0.0:
				var tp3 = target.pos_ago(float(d["lag"]))
				var dd3 = pos.distance_to(tp3)
				if dd3 < float(s["range"]) + 2.0 and dd3 > 3.0:
					var dr3 = (tp3 - pos).normalized()
					if String(s["type"]) == "timebubble":
						spec = f.make_super_spec(dr3, minf(dd3, float(s["range"])))
					elif low_hp:
						spec = f.make_super_spec(-dr3, float(s["range"]))
		"clone", "dice", "bloodmoon", "overcharge", "jetpack", "satshield", "dig":
			for e in enemies:
				if e.global_position.distance_to(pos) < float(f.data["range"]) * 1.1:
					spec = f.make_super_spec(f.face_dir)
					break
		"stop", "frostnova", "burst", "burrow", "thornaura", "gravity", "dam":
			var rr2 = float(s["radius"]) * 0.9
			var cnt = 0
			for e in enemies:
				if e.pos_ago(float(d["lag"])).distance_to(pos) < rr2:
					cnt += 1
			if cnt >= 1 and react_t <= 0.0 and (String(s["type"]) != "burst" or f.store > 900.0):
				spec = f.make_super_spec(f.face_dir)
		"parry":
			for e in enemies:
				if e.global_position.distance_to(pos) < 3.6:
					spec = f.make_super_spec(f.face_dir)
					break
		"linkally":
			var has_ally = false
			for a2 in arena.fighters:
				if a2 != f and a2.alive and a2.team == f.team and a2.global_position.distance_to(pos) < float(s["radius"]):
					has_ally = true
			if (has_ally and enemies.size() > 0) or (low_hp and enemies.size() > 0):
				spec = f.make_super_spec(f.face_dir)
		"silence":
			var near_dep = false
			for dp in arena.deploys:
				if dp.owner_f != null and dp.owner_f.team != f.team and dp.global_position.distance_to(pos) < float(s["radius"]):
					near_dep = true
			for e in enemies:
				if e.global_position.distance_to(pos) < float(s["radius"]) * 0.9:
					near_dep = true
			if near_dep:
				spec = f.make_super_spec(f.face_dir)
		"cloak":
			if low_hp or (target != null and enemies.has(target) and pos.distance_to(target.global_position) > 5.0):
				if enemies.size() > 0 and not f.is_cloaked():
					spec = f.make_super_spec(f.face_dir)
		"focus":
			if target != null and enemies.has(target) and pos.distance_to(target.global_position) < float(f.data["range"]) * 1.2:
				spec = f.make_super_spec(f.face_dir)
		"swarm", "fog":
			var rr = float(s["radius"]) * 0.9
			for e in enemies:
				if e.pos_ago(float(d["lag"])).distance_to(pos) < rr:
					spec = f.make_super_spec(f.face_dir)
					break
		"leap", "tele":
			if String(s["type"]) == "tele" and low_hp and target != null:
				var away = pos - target.global_position
				away.y = 0.0
				spec = f.make_super_spec(away.normalized(), float(s["range"]))
			elif String(s["type"]) == "leap" and target != null and react_t <= 0.0 and enemies.has(target):
				var tp = target.pos_ago(float(d["lag"]))
				var dl = pos.distance_to(tp)
				if dl <= float(s["range"]) + float(s["radius"]) * 0.5 and dl > 2.0:
					spec = f.make_super_spec((tp - pos).normalized(), minf(dl, float(s["range"])))
		"strike":
			if target != null and react_t <= 0.0 and enemies.has(target):
				var tpv = target.pos_ago(float(d["lag"]))
				var dsv = pos.distance_to(tpv)
				if dsv < float(s["range"]) * 0.95 and dsv > 2.5:
					spec = f.make_super_spec((tpv - pos).normalized())
		"bomb", "pull", "nutstorm":
			if target != null and react_t <= 0.0 and enemies.has(target):
				var vel = target.vel_est()
				var ap = target.pos_ago(float(d["lag"])) + vel * (float(s["delay"]) + 0.15) * float(d["lead"])
				ap += Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)) * float(s["radius"]) * (0.2 + float(d["sloppy"]))
				var dist = pos.distance_to(ap)
				if dist <= float(s["range"]):
					var n2 = 0
					for e in enemies:
						if e.pos_ago(float(d["lag"])).distance_to(ap) < float(s["radius"]) * 0.9:
							n2 += 1
					if n2 >= 1:
						spec = f.make_super_spec((ap - pos).normalized(), dist)
		_:
			# Richtungs-Supers: ring, cone, beam, dash
			if target != null and react_t <= 0.0 and enemies.has(target):
				var ap2 = _aim_point(target)
				var dir = ap2 - pos
				dir.y = 0.0
				if dir.length() > 0.1:
					var sp = f.make_super_spec(dir.normalized().rotated(Vector3.UP, aim_err * (1.0 + float(d["sloppy"]))))
					var hits = 0
					for e in enemies:
						var ep = e.pos_ago(float(d["lag"]))
						for lane in sp["lanes"]:
							if _lane_hits(lane if String(s["type"]) == "vault" else arena.clip_lane(lane), ep):
								hits += 1
								break
					if hits >= 1:
						spec = sp
	if spec != null:
		f.fire_super(spec)
		super_cd = float(d["super_cd"]) * randf_range(0.8, 1.25)
