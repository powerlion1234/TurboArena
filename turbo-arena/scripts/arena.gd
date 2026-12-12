class_name Arena
extends Node3D
# Spielfeld für alle Modi: Solo-Showdown, Duo-Showdown, Juwelenjagd, Tresorraub.
# Enthält Welt, Teams, Zielvorschau, Eingabe-Auswertung, Effekte und Siegbedingungen.

signal finished(result)

const SAFE_HP = 26000.0
const SAFE_MULT = 0.6
const GEM_GOAL = 10
const GEM_COUNTDOWN = 15.0
const TEAM_TIME = 180.0

var mode = "solo"
var half = 25.0
var fighters = []
var player = null
var camera = null
var hud = null
var preview = null
var blocks = []
var bush_list = []
var cubes = []
var gems = []
var safes = []
var respawns = []
var gas_mat = null
var gas_node = null
var gas_radius = 40.0
var gas_active = false
var match_time = 0.0
var frozen = false
var ended = false
var end_timer = -1.0
var end_won = false
var end_draw = false
var end_place = 0
var collected = 0
var shake = 0.0
var cam_pos = Vector3.ZERO
var follow = null
var vis_t = 0.0
var gas_tick = 0.0
var touch = false
var spawn_points = []
var avoid_pts = []
var warned_gas = false
var warned_final = false
var rng = RandomNumberGenerator.new()
var anim_t = 0.0
var gem_t = 2.0
var countdown_team = -1
var countdown = 0.0

# Zielzustand (Touch kommt vom HUD, Maus/Tastatur von hier)
var atk_active = false
var atk_dir = Vector3(0, 0, -1)
var sup_active = false
var sup_dir = Vector3(0, 0, -1)
var sup_dist = 0.0
var sup_cancel = false
var mouse_atk = false
var mouse_sup = false
var autoplay = false
var forced_ids = []
var elim_order = []


func _ready() -> void:
	rng.randomize()
	mode = Game.mode
	gas_active = (mode == "solo" or mode == "duo")
	touch = DisplayServer.is_touchscreen_available()
	_build_world()
	_build_obstacles()
	_spawn_fighters()
	_build_hud()
	cam_pos = player.global_position
	follow = player
	if mode == "gems":
		for i in 4:
			spawn_gem(Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0)))


func team_mode() -> bool:
	return mode != "solo"


func respawn_mode() -> bool:
	return mode == "gems" or mode == "heist"


func time_limit() -> float:
	return TEAM_TIME if respawn_mode() else 0.0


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

	gas_node = MeshInstance3D.new()
	var gp = PlaneMesh.new()
	gp.size = Vector2(300, 300)
	gas_node.mesh = gp
	gas_mat = ShaderMaterial.new()
	gas_mat.shader = load("res://shaders/gas.gdshader")
	gas_mat.set_shader_parameter("radius", 40.0)
	gas_node.material_override = gas_mat
	gas_node.position = Vector3(0, 0.08, 0)
	gas_node.visible = gas_active
	add_child(gas_node)

	camera = Camera3D.new()
	camera.fov = 40.0
	camera.far = 220.0
	camera.rotation_degrees = Vector3(-54.9, 0, 0)
	add_child(camera)
	camera.make_current()

	preview = Preview.new()
	add_child(preview)


func _build_obstacles() -> void:
	spawn_points.clear()
	avoid_pts.clear()
	match mode:
		"solo", "duo":
			var a0 = rng.randf() * TAU
			for i in 6:
				var a = a0 + TAU * float(i) / 6.0
				spawn_points.append(Vector3(cos(a), 0, sin(a)) * 19.0)
			avoid_pts = spawn_points.duplicate()
			_build_border()
			_build_random_map()
		"gems":
			_team_spawns(20.5)
			avoid_pts = spawn_points.duplicate()
			avoid_pts.append(Vector3.ZERO)
			_build_border()
			_build_mirror_map(false)
		"heist":
			_team_spawns(16.5)
			avoid_pts = spawn_points.duplicate()
			_build_border()
			for t in 2:
				var sx = -22.0 if t == 0 else 22.0
				avoid_pts.append(Vector3(sx, 0, 0))
				_add_safe(t, Vector3(sx, 0, 0))
			_build_mirror_map(true)


func _team_spawns(x: float) -> void:
	for t in 2:
		var sx = -x if t == 0 else x
		for k in 3:
			spawn_points.append(Vector3(sx, 0, (float(k) - 1.0) * 6.0))


func _build_random_map() -> void:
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


# Symmetrische Karte für Teammodi: jede Deckung wird an der Mittellinie gespiegelt
func _build_mirror_map(with_guards: bool) -> void:
	var rock = Color(0.56, 0.5, 0.66)
	var made = 0
	var tries = 0
	while made < 7 and tries < 300:
		tries += 1
		var p = Vector3(rng.randf_range(3.5, half - 9.0), 0, rng.randf_range(-half + 4.0, half - 4.0))
		var horizontal = rng.randf() < 0.5
		var size = Vector3(4.0, 1.6, 1.3) if horizontal else Vector3(1.3, 1.6, 4.0)
		var m = Vector3(-p.x, 0, p.z)
		if not _spot_free(p, size.x * 0.5 + 1.2, size.z * 0.5 + 1.2) or not _spot_free(m, size.x * 0.5 + 1.2, size.z * 0.5 + 1.2):
			continue
		_add_block(p, size, rock, "rock")
		_add_block(m, size, rock, "rock")
		made += 1
	if with_guards:
		for t in 2:
			var sx = -22.0 if t == 0 else 22.0
			var gx = sx * 0.78
			for gz in [-5.5, 5.5]:
				_add_block(Vector3(gx, 0, gz), Vector3(1.3, 1.6, 4.0), rock, "rock")
	made = 0
	tries = 0
	while made < 5 and tries < 300:
		tries += 1
		var p = Vector3(rng.randf_range(3.0, half - 8.0), 0, rng.randf_range(-half + 4.0, half - 4.0))
		var m = Vector3(-p.x, 0, p.z)
		if not _spot_free(p, 2.8, 2.8) or not _spot_free(m, 2.8, 2.8):
			continue
		var too_close = false
		for b in bush_list:
			if b["pos"].distance_to(p) < 5.5 or b["pos"].distance_to(m) < 5.5:
				too_close = true
		if too_close:
			continue
		_add_bush(p)
		_add_bush(m)
		made += 1


func _rand_pos() -> Vector3:
	var lim = half - 4.0
	return Vector3(rng.randf_range(-lim, lim), 0, rng.randf_range(-lim, lim))


func _spot_free(p: Vector3, hx: float, hz: float) -> bool:
	for s in avoid_pts:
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


func _add_safe(team: int, pos: Vector3) -> void:
	var tcol = Color(0.3, 0.55, 1.0) if team == 0 else Color(1.0, 0.35, 0.35)
	var e = _add_block(pos, Vector3(2.8, 2.0, 2.8), Color(0.45, 0.48, 0.55), "safe", SAFE_HP)
	e["team"] = team
	e["max"] = SAFE_HP
	var body = e["node"]
	var top = Style.box(Vector3(2.9, 0.3, 2.9), tcol, 0.03)
	top.position = Vector3(0, 1.05, 0)
	body.add_child(top)
	var dial = Style.cylinder(0.5, 0.5, 0.12, Color(0.9, 0.8, 0.3), 0.02)
	dial.rotation_degrees = Vector3(90, 0, 0)
	dial.position = Vector3(0, 0.1, 1.42)
	body.add_child(dial)
	var dial2 = Style.cylinder(0.5, 0.5, 0.12, Color(0.9, 0.8, 0.3), 0.02)
	dial2.rotation_degrees = Vector3(90, 0, 0)
	dial2.position = Vector3(0, 0.1, -1.42)
	body.add_child(dial2)
	safes.append(e)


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


func _team_layout() -> Array:
	match mode:
		"duo":
			return [0, 0, 1, 1, 2, 2]
		"gems", "heist":
			return [0, 0, 0, 1, 1, 1]
	return [0, 1, 2, 3, 4, 5]


func _spawn_fighters() -> void:
	var names = ["Blitz", "Nova", "Kuro", "Fenn", "Tiko", "Rex", "Luna", "Pico"]
	names.shuffle()
	var layout = _team_layout()
	for i in 6:
		var f = Fighter.new()
		var is_p = (i == 0)
		var bid = Game.selected if is_p else Game.order[rng.randi() % Game.order.size()]
		if forced_ids.size() > i:
			bid = forced_ids[i]
		add_child(f)
		f.setup(self, bid, is_p, "Du" if is_p else names[i], layout[i])
		var sp = spawn_points[i]
		f.position = sp
		f.set_meta("spawn", sp)
		f.face_dir = (-sp).normalized()
		f.model.rotation.y = atan2(-f.face_dir.x, -f.face_dir.z)
		f.hrole = "def" if (i % 3) == 2 else "att"
		if is_p:
			player = f
		else:
			f.brain.goal = Vector3.ZERO
		fighters.append(f)


func _build_hud() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	hud.arena = self
	hud.camera = camera
	layer.add_child(hud)
	hud.attack_released.connect(_on_attack)
	hud.super_released.connect(_on_super_released)
	hud.quit_match.connect(_on_quit)
	hud.show_banner(String(Game.MODES[mode]["name"]).to_upper() if respawn_mode() else "LOS GEHT'S!")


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


# Sichtlinie zu einem Block: die letzten `margin` Einheiten vor dem Ziel werden nicht geprüft
func line_clear_to(a: Vector3, b: Vector3, margin: float) -> bool:
	var d = a.distance_to(b) - margin
	var n = int(d / 0.6)
	for i in range(1, n + 1):
		var p = a.lerp(b, (float(i) / float(maxi(n, 1))) * (d / maxf(a.distance_to(b), 0.01)))
		if block_at(p) != null:
			return false
	return true


# Kürzt eine Bahn beim ersten Hindernis (wie das Geschoss selbst)
func clip_lane(lane: Dictionary) -> Dictionary:
	var out = lane.duplicate()
	var step = 0.2
	var n = int(float(lane["len"]) / step)
	var o = Vector3(lane["o"])
	var dd = Vector3(lane["d"])
	for i in range(1, n + 1):
		if block_at(o + dd * (step * float(i))) != null:
			out["len"] = step * float(i - 1)
			break
	return out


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


func team_alive(t: int) -> int:
	var n = 0
	for f in fighters:
		if f.alive and f.team == t:
			n += 1
	return n


func teams_alive_except(t: int) -> int:
	var seen = {}
	for f in fighters:
		if f.alive and f.team != t:
			seen[f.team] = true
	return seen.size()


func team_gems(t: int) -> int:
	var n = 0
	for f in fighters:
		if f.team == t:
			n += f.gems
	return n


func safe_of(t: int):
	for s in safes:
		if int(s["team"]) == t and float(s["hp"]) > 0.0:
			return s
	return null


func safe_ratio(t: int) -> float:
	for s in safes:
		if int(s["team"]) == t:
			return clampf(float(s["hp"]) / float(s["max"]), 0.0, 1.0)
	return 0.0


func nearest_cube(pos: Vector3, maxd: float):
	var best = null
	var bd = maxd
	for c in cubes:
		var d = Vector2(c.position.x - pos.x, c.position.z - pos.z).length()
		if d < bd:
			bd = d
			best = c.position
	return best


func nearest_gem(pos: Vector3, maxd: float):
	var best = null
	var bd = maxd
	for c in gems:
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


func _auto_target(src, reach: float = -1.0):
	var best = null
	var bd = (float(src.data["range"]) + 3.0) if reach < 0.0 else reach
	for f in fighters:
		if not src.is_enemy(f) or not f.alive or not f.visible:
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


func _flat_ring(pos: Vector3, radius: float, color: Color, dur: float) -> void:
	var ring = Style.cylinder(radius, radius, 0.1, color, 0.0)
	ring.position = pos + Vector3(0, 0.12, 0)
	ring.scale = Vector3(0.2, 1, 0.2)
	add_child(ring)
	var tw = create_tween()
	tw.tween_property(ring, "scale", Vector3(1, 1, 1), dur)
	tw.tween_property(ring, "scale", Vector3(1.1, 0.01, 1.1), 0.15)
	tw.finished.connect(ring.queue_free)


func slam(src, pos: Vector3, radius: float, dmg: float, stun: float = 0.35) -> void:
	add_shake(0.9)
	Sfx.play("slam")
	_flat_ring(pos, radius, Color(1.0, 0.75, 0.3), 0.25)
	burst(pos + Vector3(0, 0.5, 0), Color(0.85, 0.7, 0.45), 14, 7.0)
	for f in fighters:
		if not f.alive or not src.is_enemy(f):
			continue
		var off = f.global_position - pos
		off.y = 0.0
		if off.length() < radius:
			f.take_damage(dmg, src)
			if f.alive:
				f.knock = off.normalized() * 14.0
				f.stun = maxf(f.stun, stun)
	_hit_blocks_in(pos, radius, dmg, src)


func _hit_blocks_in(pos: Vector3, radius: float, dmg: float, src) -> void:
	for b in blocks.duplicate():
		if (b["kind"] == "crate" or b["kind"] == "safe") and Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length() < radius:
			hit_block(b, dmg, src)


func heal_area(src, c: Vector3, radius: float, amount: float) -> void:
	_flat_ring(c, radius, Color(0.4, 1.0, 0.55), 0.3)
	burst(c + Vector3(0, 0.6, 0), Color(0.5, 1.0, 0.6), 12, 6.0)
	Sfx.play("pickup", -2.0)
	for f in fighters:
		if not f.alive or f.team != src.team:
			continue
		var off = f.global_position - c
		off.y = 0.0
		if off.length() < radius:
			f.heal(amount)


func buff_area(src, c: Vector3, radius: float, dur: float, heal_amt: float) -> void:
	_flat_ring(c, radius, Color(1.0, 0.6, 0.8), 0.3)
	burst(c + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.8), 12, 6.0)
	for f in fighters:
		if not f.alive or f.team != src.team:
			continue
		var off = f.global_position - c
		off.y = 0.0
		if off.length() < radius:
			f.boost_t = maxf(f.boost_t, dur)
			f.ammo = 3.0
	src.heal(heal_amt)


func bomb(src, c: Vector3, radius: float, dmg: float, delay: float) -> void:
	var mark = Style.cylinder(radius, radius, 0.06, Color(0.6, 0.85, 1.0, 1.0), 0.0)
	mark.position = c + Vector3(0, 0.1, 0)
	add_child(mark)
	var inner = Style.cylinder(radius, radius, 0.08, Color(1, 1, 1), 0.0)
	inner.position = Vector3.ZERO
	inner.scale = Vector3(0.1, 1.0, 0.1)
	mark.add_child(inner)
	var tw = create_tween()
	tw.tween_property(inner, "scale", Vector3(1, 1, 1), delay)
	tw.tween_callback(func(): _bomb_hit(src, c, radius, dmg, mark))


func _bomb_hit(src, c: Vector3, radius: float, dmg: float, mark) -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	add_shake(0.8)
	Sfx.play("slam")
	_flat_ring(c, radius, Color(0.6, 0.85, 1.0), 0.15)
	burst(c + Vector3(0, 0.6, 0), Color(0.7, 0.9, 1.0), 16, 7.0)
	if src == null or not is_instance_valid(src):
		return
	for f in fighters:
		if not f.alive or not src.is_enemy(f):
			continue
		var off = f.global_position - c
		off.y = 0.0
		if off.length() < radius:
			f.take_damage(dmg, src)
	_hit_blocks_in(c, radius, dmg, src)


func hit_block(b, dmg: float, src) -> void:
	var kind = String(b["kind"])
	if kind == "safe":
		if src == null or int(src.team) == int(b["team"]) or float(b["hp"]) <= 0.0 or ended or end_timer >= 0.0:
			return
		b["hp"] = float(b["hp"]) - dmg * SAFE_MULT
		src.damage_done += dmg * SAFE_MULT
		var n = b["node"]
		var old = b.get("tw")
		if old != null and old.is_valid():
			old.kill()
		var tw = create_tween()
		tw.tween_property(n, "scale", Vector3(1.04, 0.97, 1.04), 0.04)
		tw.tween_property(n, "scale", Vector3.ONE, 0.07)
		b["tw"] = tw
		if float(b["hp"]) <= 0.0:
			b["hp"] = 0.0
			burst(b["pos"] + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.3), 24, 9.0)
			add_shake(1.0)
			Sfx.play("crate")
			_end_team_match(int(src.team), "TRESOR GEKNACKT!")
		return
	if kind != "crate":
		return
	b["hp"] -= dmg
	if b["hp"] <= 0.0:
		_destroy_crate(b)
		return
	var n2 = b["node"]
	var old2 = b.get("tw")
	if old2 != null and old2.is_valid():
		old2.kill()
	var tw2 = create_tween()
	tw2.tween_property(n2, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
	tw2.tween_property(n2, "scale", Vector3.ONE, 0.08)
	b["tw"] = tw2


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


func spawn_gem(pos: Vector3) -> void:
	var n = Node3D.new()
	n.position = Vector3(clampf(pos.x, -half + 2.0, half - 2.0), 0, clampf(pos.z, -half + 2.0, half - 2.0))
	var vis = Style.box(Vector3(0.5, 0.5, 0.5), Color(0.85, 0.4, 1.0), 0.035)
	vis.rotation_degrees = Vector3(45, 0, 45)
	vis.position = Vector3(0, 0.9, 0)
	n.add_child(vis)
	var sh = Style.blob_shadow(0.4, 0.25)
	sh.position = Vector3(0, 0.04, 0)
	n.add_child(sh)
	n.set_meta("vis", vis)
	add_child(n)
	gems.append(n)


func on_fighter_died(f, killer) -> void:
	burst(f.global_position + Vector3(0, 1.0, 0), f.data["color"], 14, 6.0)
	if not respawn_mode():
		elim_order.append(f)
		for i in 1 + f.power:
			spawn_cube(f.global_position)
	if f.gems > 0:
		for i in f.gems:
			spawn_gem(f.global_position + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)))
		f.gems = 0
	if killer != null and killer != f:
		hud.add_feed("%s besiegt %s" % [killer.display_name, f.display_name], Color(1, 1, 1))
		killer.kills += 1
	else:
		hud.add_feed("%s hat das Gas erwischt" % f.display_name, Color(0.6, 1.0, 0.4))
	if respawn_mode():
		respawns.append({"f": f, "t": 4.0 if mode == "gems" else 5.0})
		if f == player:
			Sfx.play("lose")
			hud.show_banner("BESIEGT")
		return
	if f == player:
		Sfx.play("lose")
		hud.show_banner("BESIEGT")
		var ally = _living_ally()
		if ally != null:
			follow = ally
		elif killer != null and killer.alive:
			follow = killer
		else:
			follow = _any_alive()
	elif follow == f:
		follow = _living_ally() if not player.alive else player
		if follow == null:
			follow = _any_alive()


func _living_ally():
	for f in fighters:
		if f != player and f.alive and f.team == player.team:
			return f
	return null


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


func mouse_ground():
	var mp = get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mp)
	var dn = camera.project_ray_normal(mp)
	return Plane(Vector3.UP, 0.0).intersects_ray(from, dn)


func _unhandled_input(event) -> void:
	if touch or player == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_atk = player.alive and not frozen
			elif mouse_atk:
				mouse_atk = false
				_fire_mouse_attack()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_start_mouse_super()
			elif mouse_sup:
				_release_mouse_super()
	elif event is InputEventKey and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_E:
			if event.pressed:
				_start_mouse_super()
			elif mouse_sup:
				_release_mouse_super()
		elif event.keycode == KEY_ESCAPE and event.pressed:
			if mouse_sup or mouse_atk:
				mouse_sup = false
				mouse_atk = false
			else:
				hud.toggle_pause()


func _start_mouse_super() -> void:
	if not player.alive or frozen:
		return
	if player.charge < 100.0:
		hud.show_hint("Super lädt noch")
		return
	mouse_sup = true


func _release_mouse_super() -> void:
	mouse_sup = false
	if not player.alive or frozen:
		return
	var aim = _mouse_super_aim()
	player.do_super(aim[0], aim[1])


func _fire_mouse_attack() -> void:
	if not player.alive or frozen:
		return
	player.shoot(_mouse_attack_dir())


func _mouse_attack_dir() -> Vector3:
	var hit = mouse_ground()
	if hit != null:
		var d = hit - player.global_position
		d.y = 0.0
		if d.length() > 0.05:
			return d.normalized()
	return player.face_dir


func _mouse_super_aim() -> Array:
	var hit = mouse_ground()
	if hit != null:
		var d = hit - player.global_position
		d.y = 0.0
		if d.length() > 0.05:
			return [d.normalized(), d.length()]
	return [player.face_dir, 0.0]


# Touch: Zielrichtung für Angriff (gleiche Logik für Vorschau und Schuss)
func resolve_attack_dir(vec: Vector2, tapped: bool) -> Vector3:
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
	return dir.normalized()


# Touch: Super-Ziel. Rückgabe [Richtung, Entfernung]
func resolve_super_aim(vec: Vector2, tapped: bool) -> Array:
	var rg = float(player.sup().get("range", 8.0))
	if not tapped:
		var d = Vector3(vec.x, 0, vec.y)
		return [d.normalized(), clampf(vec.length(), 0.0, 1.0) * rg]
	var reach = rg + 2.0 if player.super_needs_aim_point() else 16.0
	var t = _auto_target(player, reach)
	if t != null:
		var off = t.global_position - player.global_position
		off.y = 0.0
		return [off.normalized(), off.length()]
	return [player.face_dir, rg * 0.6]


func _on_attack(vec: Vector2, tapped: bool) -> void:
	if player == null or not player.alive or frozen:
		return
	player.shoot(resolve_attack_dir(vec, tapped))


func _on_super_released(vec: Vector2, tapped: bool, cancelled: bool) -> void:
	if cancelled or player == null or not player.alive or frozen:
		return
	var aim = resolve_super_aim(vec, tapped)
	player.do_super(aim[0], aim[1])


func _on_quit() -> void:
	if ended:
		return
	ended = true
	var place = alive_count() if mode == "solo" else 6
	finished.emit(_result(false, false, place, true))


func _result(won: bool, draw: bool, place: int, left: bool = false) -> Dictionary:
	var coll = collected
	return {"mode": mode, "won": won, "draw": draw, "place": place, "kills": player.kills,
		"damage": int(player.damage_done), "collected": coll, "difficulty": Game.difficulty,
		"brawler": player.id, "left": left}


# ---------------- Zielzustand und Vorschau ----------------

func _update_aim() -> void:
	atk_active = false
	sup_active = false
	sup_cancel = false
	if player == null or not player.alive or frozen:
		return
	if touch:
		if hud.atk_id != -1:
			atk_active = true
			atk_dir = resolve_attack_dir(hud.aim_vec, hud.aim_vec.length() < 0.25)
		if hud.sup_live:
			sup_active = true
			sup_cancel = hud.sup_cancel
			var aim = resolve_super_aim(hud.sup_vec, hud.sup_vec.length() < 0.25)
			sup_dir = aim[0]
			sup_dist = aim[1]
	else:
		if mouse_atk:
			atk_active = true
			atk_dir = _mouse_attack_dir()
		if mouse_sup:
			sup_active = true
			var a2 = _mouse_super_aim()
			sup_dir = a2[0]
			sup_dist = a2[1]


func _update_preview() -> void:
	if not (atk_active or sup_active) or player == null or not player.alive:
		preview.hide_all()
		return
	var lanes = []
	var circles = []
	var rings = []
	if sup_active:
		if sup_cancel:
			preview.hide_all()
			return
		var spec = player.make_super_spec(sup_dir, sup_dist)
		for l in spec["lanes"]:
			lanes.append(clip_lane(l))
		if spec["circle"] != null:
			circles.append(spec["circle"])
		if spec["ring"] != null:
			rings.append(spec["ring"])
		preview.show_shapes(lanes, circles, rings, player.super_color(), 0.26)
	else:
		for l in player.attack_lanes(atk_dir):
			lanes.append(clip_lane(l))
		preview.show_shapes(lanes, circles, rings, Color(player.data["proj_color"]).lerp(Color.WHITE, 0.35), 0.26)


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


func _update_respawns(delta: float) -> void:
	for i in range(respawns.size() - 1, -1, -1):
		var r = respawns[i]
		r["t"] -= delta
		if r["t"] <= 0.0:
			var f = r["f"]
			var sp = Vector3(f.get_meta("spawn"))
			sp.z += rng.randf_range(-2.0, 2.0)
			f.respawn(sp, (-sp).normalized())
			respawns.remove_at(i)
			if f == player:
				hud.show_banner("LOS!")


func respawn_left() -> float:
	for r in respawns:
		if r["f"] == player:
			return float(r["t"])
	return 0.0


func _update_gems(delta: float) -> void:
	gem_t -= delta
	if gem_t <= 0.0:
		gem_t = 3.2
		if gems.size() < 14:
			spawn_gem(Vector3(rng.randf_range(-1.8, 1.8), 0, rng.randf_range(-2.5, 2.5)))
	if countdown_team == -1:
		for t in 2:
			if team_gems(t) >= GEM_GOAL:
				countdown_team = t
				countdown = GEM_COUNTDOWN
				hud.show_banner("COUNTDOWN!")
				break
	else:
		if team_gems(countdown_team) < GEM_GOAL:
			countdown_team = -1
		else:
			countdown -= delta
			if countdown <= 0.0:
				_end_team_match(countdown_team, "JUWELEN GESICHERT!")


func _check_time() -> void:
	if end_timer >= 0.0 or time_limit() <= 0.0 or match_time < time_limit():
		return
	var a = 0.0
	var b = 0.0
	if mode == "gems":
		a = float(team_gems(0))
		b = float(team_gems(1))
	else:
		a = safe_ratio(0)
		b = safe_ratio(1)
	if is_equal_approx(a, b):
		_end_team_match(-1, "UNENTSCHIEDEN")
	else:
		_end_team_match(0 if a > b else 1, "ZEIT ABGELAUFEN")


func _end_team_match(winner: int, text: String) -> void:
	if end_timer >= 0.0:
		return
	var won = winner == player.team
	var draw = winner == -1
	_begin_end(won, draw, 1 if won else 2, text if not draw else "UNENTSCHIEDEN", true)


func _begin_end(won: bool, draw: bool, place: int, text: String, freeze: bool) -> void:
	end_won = won
	end_draw = draw
	end_place = place
	end_timer = 3.0 if freeze else 2.4
	frozen = freeze
	preview.hide_all()
	if won:
		hud.show_banner("SIEG!" if mode == "solo" or mode == "duo" else text)
		Sfx.play("win")
	elif draw:
		hud.show_banner(text)
	else:
		hud.show_banner(text if freeze else "BESIEGT")


func _update_visibility() -> void:
	var viewer = player
	if not player.alive and follow != null:
		viewer = follow
	for f in fighters:
		if f == viewer or not f.alive:
			continue
		var hidden = false
		if f.team != viewer.team and in_bush(f.global_position) and f.global_position.distance_to(viewer.global_position) > 5.5:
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
				if f == player:
					collected += 1
				c.queue_free()
				cubes.remove_at(i)
				break


func _collect_gems() -> void:
	for i in range(gems.size() - 1, -1, -1):
		var c = gems[i]
		for f in fighters:
			if not f.alive:
				continue
			if Vector2(f.global_position.x - c.position.x, f.global_position.z - c.position.z).length() < 1.3:
				f.gems += 1
				f.arena.floating_text(f.global_position + Vector3(0, 2.6, 0), "+1 Juwel", Color(0.85, 0.5, 1.0))
				f.arena.sfx_at(f.global_position, "pickup", -2.0)
				if f == player:
					collected += 1
				c.queue_free()
				gems.remove_at(i)
				break


func _physics_process(delta: float) -> void:
	if ended:
		return
	if not frozen:
		match_time += delta
		if gas_active:
			_update_gas(delta)
		if respawn_mode():
			_update_respawns(delta)
			_check_time()
		if mode == "gems":
			_update_gems(delta)
	_collect_cubes()
	_collect_gems()
	vis_t -= delta
	if vis_t <= 0.0:
		vis_t = 0.1
		_update_visibility()
	_update_aim()
	if autoplay:
		pass
	elif player.alive and not frozen:
		var v = hud.move_vec + _key_vec()
		if v.length() > 1.0:
			v = v.normalized()
		player.move_dir = Vector3(v.x, 0, v.y)
		if atk_active:
			player.face_dir = atk_dir
		elif sup_active and not sup_cancel:
			player.face_dir = sup_dir
		elif v.length() > 0.15:
			player.face_dir = Vector3(v.x, 0, v.y).normalized()
	else:
		player.move_dir = Vector3.ZERO
	_check_end(delta)


func _check_end(delta: float) -> void:
	if end_timer < 0.0:
		if autoplay and not respawn_mode():
			if teams_alive_except(-1) <= 1:
				var w = _any_alive()
				_begin_end(w != null and w.team == player.team, false, 1, "SIEG!", true)
		elif not respawn_mode():
			var mine = team_alive(player.team)
			var others = teams_alive_except(player.team)
			if mine == 0:
				_begin_end(false, false, others + 1, "BESIEGT", false)
			elif others == 0:
				_begin_end(true, false, 1, "SIEG!", true)
			elif others == 1 and mine > 0 and not warned_final and alive_count() <= 3:
				warned_final = true
				hud.show_banner("FINALE!")
	else:
		end_timer -= delta
		if end_timer <= 0.0 and not ended:
			ended = true
			finished.emit(_result(end_won, end_draw, end_place))


func _process(delta: float) -> void:
	anim_t += delta
	if follow != null and not follow.alive and not player.alive and not respawn_mode():
		var nf = _living_ally()
		if nf == null:
			nf = _any_alive()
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
	for c in gems:
		var v2 = c.get_meta("vis")
		v2.rotation.y += delta * 2.6
		v2.position.y = 0.9 + sin(anim_t * 3.0 + c.position.z) * 0.15
	_update_preview()


# Für Selbsttests: zusätzlicher Felsblock
func add_block_for_test(pos: Vector3, size: Vector3) -> void:
	_add_block(pos, size, Color(0.56, 0.5, 0.66), "rock")
