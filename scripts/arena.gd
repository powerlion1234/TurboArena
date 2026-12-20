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
const BALL_GOALS = 2
const KNOCK_WIN = 2
const KNOCK_ROUND_T = 75.0
const BOUNTY_GOAL = 12
const ZONE_GOAL = 100.0
const ZONE_R = 4.5
const CAM_H = 23.5
const CAM_PITCH = 68.0
const CAM_LOOK = 2.4
const CAM_AHEAD = 1.2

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
var team_power = {}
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
var ball = null
var ball_vel = Vector3.ZERO
var ball_spin = null
var mode_score = [0.0, 0.0]
var kick_t = 0.0
var knock_next = 0.0
var round_t = 0.0
var zone_owner = -2
var zone_discs = []
var countdown = 0.0

# Zielzustand (Touch kommt vom HUD, Maus/Tastatur von hier)
var atk_active = false
var deploys = []
var atk_dir = Vector3(0, 0, -1)
var atk_dist = 0.0
var sup_active = false
var sup_dir = Vector3(0, 0, -1)
var sup_dist = 0.0
var sup_cancel = false
var mouse_atk = false
var mouse_sup = false
var autoplay = false
var training = false
var forced_ids = []
var elim_order = []
var theme_id = "dust"
var theme = {}
var look = Vector3.ZERO
var bush_nodes = []
var map_layout = {}


func _ready() -> void:
	rng.randomize()
	mode = Game.mode
	if training:
		mode = "solo"
	theme_id = Game.map_id
	if theme_id == "random" or not MapDefs.THEMES.has(theme_id):
		theme_id = MapDefs.IDS[rng.randi() % MapDefs.IDS.size()]
	Game.cur_map = theme_id
	theme = MapDefs.theme(theme_id)
	map_layout = MapDefs.layout(theme_id, mode)
	gas_active = (mode == "solo" or mode == "duo") and not training
	touch = DisplayServer.is_touchscreen_available()
	_build_world()
	_build_obstacles()
	_spawn_fighters()
	_build_hud()
	if training:
		_place_dummies()
	cam_pos = player.global_position
	follow = player
	if mode == "gems":
		for i in 4:
			spawn_gem(Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0)))
	elif mode == "ball":
		_setup_ball()
	elif mode == "zone":
		_setup_zone()


func team_mode() -> bool:
	return mode != "solo"


func respawn_mode() -> bool:
	return mode == "gems" or mode == "heist" or mode == "ball" or mode == "bounty" or mode == "zone"


func time_limit() -> float:
	return TEAM_TIME if respawn_mode() else 0.0


# ---------------- Aufbau ----------------

func _build_world() -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = theme["outer"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = 0.75
	# Farbkorrektur: kraeftigere Farben und etwas mehr Kontrast
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = 1.02
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -32, 0)
	sun.light_color = theme["sun"]
	sun.light_energy = 1.0
	add_child(sun)

	add_child(MapArt.make_ground(theme, half))

	var outer = MeshInstance3D.new()
	var om = PlaneMesh.new()
	om.size = Vector2(300, 300)
	outer.mesh = om
	outer.material_override = Style.toon(Color(theme["outer"]), 0.0)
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
	camera.fov = 38.0
	camera.near = 1.0
	camera.far = 240.0
	camera.rotation_degrees = Vector3(-CAM_PITCH, 0, 0)
	add_child(camera)
	camera.make_current()

	preview = Preview.new()
	add_child(preview)

	var srng = RandomNumberGenerator.new()
	srng.seed = hash(theme_id)
	MapArt.scenery(self, theme_id, theme, half, srng)


func _build_obstacles() -> void:
	spawn_points.clear()
	avoid_pts.clear()
	match mode:
		"solo", "duo":
			spawn_points = MapDefs.spawn_ring()
			if mode == "solo":
				spawn_points.shuffle()
			avoid_pts = spawn_points.duplicate()
		"gems":
			_team_spawns(20.5)
			avoid_pts = spawn_points.duplicate()
			avoid_pts.append(Vector3.ZERO)
		"heist", "knock":
			_team_spawns(16.5)
			avoid_pts = spawn_points.duplicate()
		"ball":
			_team_spawns(16.5)
			avoid_pts = spawn_points.duplicate()
			avoid_pts.append(Vector3.ZERO)
		"bounty", "zone":
			_team_spawns(20.5)
			avoid_pts = spawn_points.duplicate()
			avoid_pts.append(Vector3.ZERO)
	_build_border()
	if mode == "heist":
		for t in 2:
			var sx = -22.0 if t == 0 else 22.0
			avoid_pts.append(Vector3(sx, 0, 0))
			_add_safe(t, Vector3(sx, 0, 0))
			var gx = sx * 0.78
			for gz in [-5.5, 5.5]:
				_add_block(Vector3(gx, 0, gz), Vector3(1.3, 1.6, 4.0), _rock_color(), "rock")
	_build_layout()
	_add_weak_walls()


func _add_weak_walls() -> void:
	var cands = [Vector3(-8.5, 0, -8.5), Vector3(8.5, 0, 8.5), Vector3(-8.5, 0, 8.5), Vector3(8.5, 0, -8.5), Vector3(0, 0, -12.0), Vector3(0, 0, 12.0)]
	cands.shuffle()
	var placed = 0
	for c in cands:
		if placed >= 2:
			break
		var ok = true
		for ap in avoid_pts:
			if Vector2(ap.x - c.x, ap.z - c.z).length() < 5.0:
				ok = false
		for dx in [-1.8, 0.0, 1.8]:
			for dz in [-1.8, 0.0, 1.8]:
				if block_at(c + Vector3(dx, 0, dz)) != null:
					ok = false
		if not ok:
			continue
		var e = _add_block(c, Vector3(3.2, 1.7, 0.9), Color(0.68, 0.55, 0.45), "weak", 2000.0)
		e["max"] = 2000.0
		var stripe = Style.box(Vector3(3.3, 0.18, 1.0), Color(0.95, 0.5, 0.25), 0.03)
		stripe.position = Vector3(0, 0.75, 0)
		e["node"].add_child(stripe)
		for k in 4:
			var mark = Style.box(Vector3(0.28, 0.06, 1.0), Color(0.22, 0.14, 0.12), 0.0)
			mark.position = Vector3(-1.2 + 0.8 * k, 0.9, 0)
			mark.rotation_degrees.y = 18.0
			e["node"].add_child(mark)
		for k in 3:
			var crack = Style.box(Vector3(0.08, 1.1, 0.95), Color(0.25, 0.18, 0.15), 0.0)
			crack.position = Vector3(-0.9 + 0.9 * k, 0.0, 0)
			crack.rotation_degrees.z = 12.0 * (k - 1)
			e["node"].add_child(crack)
		placed += 1


func _team_spawns(x: float) -> void:
	for t in 2:
		var sx = -x if t == 0 else x
		for k in 3:
			spawn_points.append(Vector3(sx, 0, (float(k) - 1.0) * 6.0))


func _rock_color() -> Color:
	var cols = theme["rocks"]
	return Color(cols[rng.randi() % cols.size()])


func _build_layout() -> void:
	for r in map_layout["r"]:
		if _in_goal_zone(float(r[0]), float(r[1]), float(r[2]), float(r[3])):
			continue
		var h = 1.4
		_add_block(Vector3(float(r[0]), 0, float(r[1])), Vector3(float(r[2]), h, float(r[3])), _rock_color(), "rock")
	for c in map_layout["c"]:
		if _in_goal_zone(float(c[0]), float(c[1]), 3.0, 3.0):
			continue
		var offs = [Vector3(0, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(1.4, 0, 1.4)]
		var base = Vector3(float(c[0]), 0, float(c[1]))
		for i in int(c[2]):
			_add_block(base + offs[i], Vector3(1.3, 1.3, 1.3), Color(theme["crate"]), "crate", 2600.0)
	for b in map_layout["b"]:
		if _in_goal_zone(float(b[0]), float(b[1]), 2.0, 2.0):
			continue
		_add_bush(Vector3(float(b[0]), 0, float(b[1])))
	var dr = RandomNumberGenerator.new()
	dr.seed = hash(theme_id) + 7
	MapArt.ground_details(self, theme_id, theme, map_layout, half, dr, Callable(self, "_decor_taken"))


func _decor_taken(p: Vector3) -> bool:
	if block_at(p) != null:
		return true
	for b in bush_list:
		if Vector2(p.x - b["pos"].x, p.z - b["pos"].z).length() < 2.6:
			return true
	for w in map_layout["w"]:
		if Vector2((p.x - float(w[0])) / (float(w[2]) + 1.0), (p.z - float(w[1])) / (float(w[3]) + 1.0)).length() < 1.0:
			return true
	return false


func _build_border() -> void:
	var t = 2.0
	var h = 1.8
	var l = half * 2.0 + t * 2.0
	var col = Color(theme["border"])
	_add_block(Vector3(0, 0, -half - t * 0.5), Vector3(l, h, t), col, "border")
	_add_block(Vector3(0, 0, half + t * 0.5), Vector3(l, h, t), col, "border")
	_add_block(Vector3(-half - t * 0.5, 0, 0), Vector3(t, h, l), col, "border")
	_add_block(Vector3(half + t * 0.5, 0, 0), Vector3(t, h, l), col, "border")


func _add_block(pos: Vector3, size: Vector3, color: Color, kind: String, hp: float = 0.0):
	var body = StaticBody3D.new()
	body.position = pos + Vector3(0, size.y * 0.5, 0)
	var cs = CollisionShape3D.new()
	var shp = BoxShape3D.new()
	shp.size = size
	cs.shape = shp
	body.add_child(cs)
	var ol = Style.env_outline()
	var base_col = color if kind != "crate" else color
	body.add_child(Style.box(size, base_col, ol))
	if kind != "border":
		MapArt.block_shadow(body, size)
	if kind != "safe" and kind != "weak":
		MapArt.dress_block(body, size, kind, theme_id, base_col, theme, rng)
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
	var node = MapArt.make_bush(p, theme_id, theme, rng)
	add_child(node)
	bush_nodes.append(node)
	bush_list.append({"pos": p, "r": 2.4})


func _team_layout() -> Array:
	match mode:
		"duo":
			return [0, 0, 1, 1, 2, 2]
		"gems", "heist", "ball", "bounty", "zone", "knock":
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
		elif training:
			f.brain = null
			f.set_meta("dummy", true)
		else:
			f.brain.goal = Vector3.ZERO
		fighters.append(f)


func _place_dummies() -> void:
	var fwd = player.face_dir
	var side = Vector3(-fwd.z, 0, fwd.x)
	var k = 0
	for f in fighters:
		if f == player:
			continue
		if k < 3:
			f.position = player.position + fwd * (5.0 + 3.5 * k) + side * (2.2 if k % 2 == 0 else -2.2)
		else:
			f.position = Vector3(90 + k * 4, 0, 90)
		f.set_meta("spawn", f.position)
		k += 1


func _update_training() -> void:
	for f in fighters:
		if f.has_meta("dummy"):
			if not f.alive:
				continue
			f.hp = f.max_hp
		elif f == player:
			f.hp = f.max_hp
			f.charge = 100.0
			f.ammo = 3.0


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
	hud.gadget_pressed.connect(_on_gadget)
	hud.quit_match.connect(_on_quit)
	if training:
		hud.show_banner("TRAININGSGELÄNDE")
		hud.show_hint("Unendlich Munition und Super. Pause = Beenden")
	else:
		var foes = []
		for f in fighters:
			if f.team != player.team:
				foes.append(f)
		hud.show_intro(player, foes)
		hud.pending_banner = String(Game.MODES[mode]["name"]).to_upper() if respawn_mode() else "LOS GEHT'S!"


# ---------------- Abfragen ----------------

func block_at(p: Vector3):
	for b in blocks:
		var h = b["half"]
		var bp = b["pos"]
		if absf(p.x - bp.x) < h.x and absf(p.z - bp.z) < h.y:
			return b
	return null


# Frei stehbar: Mitte und vier Punkte im Koerperradius liegen in keinem Block
func spot_free(p: Vector3) -> bool:
	var r = Fighter.BODY_R * 0.85
	for o in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		if block_at(p + o) != null:
			return false
	return true


# Naechster freier Punkt (Landeplatz nach Sprung/Teleport ueber Waende)
func free_spot(p: Vector3) -> Vector3:
	var lim = half - 0.7
	p = Vector3(clampf(p.x, -lim, lim), 0.0, clampf(p.z, -lim, lim))
	if spot_free(p):
		return p
	for k in range(1, 16):
		var r = 0.4 * float(k)
		for i in 16:
			var ang = TAU * float(i) / 16.0
			var q = p + Vector3(cos(ang), 0, sin(ang)) * r
			q = Vector3(clampf(q.x, -lim, lim), 0.0, clampf(q.z, -lim, lim))
			if spot_free(q):
				return q
	return p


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
	if b.is_cloaked() and a.team != b.team and d > 3.0 and not b.is_revealed():
		return false
	if b.is_revealed() and a.team != b.team:
		return line_clear(a.global_position, b.global_position)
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

# Kurzer Stillstand beim Besiegen eines Gegners (Spielgefuehl)
func hit_stop(sec: float) -> void:
	if not Game.screen_shake or Game.reduce_flash:
		return
	Engine.time_scale = 0.08
	get_tree().create_timer(sec, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func add_shake(v: float) -> void:
	if not Game.screen_shake:
		return
	shake = maxf(shake, v)


func sfx_at(pos: Vector3, sname: String, base: float = -3.0) -> void:
	var ref = Vector3.ZERO
	if follow != null:
		ref = follow.global_position
	var d = pos.distance_to(ref)
	if d > 32.0:
		return
	Sfx.play(sname, base - d * 0.6, randf_range(0.93, 1.07))


func spawn_projectile(src, pos: Vector3, dir: Vector3, spd: float, dm: float, dist: float, prc: bool, c: Color, sz: float):
	var p = Projectile.new()
	p.setup(self, src, pos, dir, spd, dm, dist, prc, c, sz)
	add_child(p)
	_muzzle_flash(pos, dir, c, sz)
	return p


# Muendungsblitz: helle Kugel und kurze Strahlen in Schussrichtung
func _muzzle_flash(pos: Vector3, dir: Vector3, c: Color, sz: float) -> void:
	var d = Vector3(dir.x, 0.0, dir.z).normalized()
	var f = Style.sphere(0.28 + sz * 0.6, c.lightened(0.55), 1.0, 0.0)
	f.material_override.set_shader_parameter("flash", 0.9)
	f.position = pos + d * 0.7
	add_child(f)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(f, "scale", Vector3(0.2, 0.2, 0.2), 0.14)
	tw.chain().tween_callback(f.queue_free)
	for k in 3:
		var rd = d.rotated(Vector3.UP, deg_to_rad((float(k) - 1.0) * 28.0))
		var r = Style.box(Vector3(0.09, 0.09, 0.9), c.lightened(0.6), 0.0)
		r.position = pos + rd * 0.9
		r.rotation.y = atan2(rd.x, rd.z)
		add_child(r)
		var tr = create_tween()
		tr.tween_property(r, "scale", Vector3(0.1, 0.1, 0.1), 0.12)
		tr.tween_callback(r.queue_free)


# Nahkampf-Schlagbild: Bogen aus kurzen Streifen, gleiche Reichweite und Öffnung wie die Trefferbahnen
func slash_fx(pos: Vector3, dir: Vector3, reach: float, spread_deg: float, col: Color, n: int = 5) -> void:
	var half = deg_to_rad(spread_deg * 0.5 + (8.0 if n > 1 else 0.0))
	for i in n:
		var a = lerpf(-half, half, float(i) / float(maxi(n - 1, 1)))
		var d = dir.rotated(Vector3.UP, a)
		var m = Style.box(Vector3(0.12, 0.05, reach * 0.8), col.lightened(0.4), 0.0)
		m.position = pos + d * (reach * 0.5 + 0.4) + Vector3(0, 1.1, 0)
		m.rotation.y = atan2(-d.x, -d.z)
		add_child(m)
		var tw = create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "scale", Vector3(0.2, 1.0, 1.2), 0.18)
		tw.chain().tween_callback(m.queue_free)


# Eigene Nahkampf-Schlagbilder: rake = drei Krallenspuren, quake = Bodenwelle, snap = zuschnappende Schere, thrust = Stich
func melee_fx(style: String, pos: Vector3, dir: Vector3, reach: float, col: Color) -> void:
	var d = Vector3(dir.x, 0.0, dir.z).normalized()
	var side = Vector3(-d.z, 0.0, d.x)
	var base = pos + Vector3(0, 1.1, 0)
	match style:
		"rake":
			for k in 3:
				var off = (float(k) - 1.0) * 0.55
				var m = Style.box(Vector3(0.1, 0.05, reach * 0.9), col.lightened(0.5), 0.0)
				m.position = base + d * (reach * 0.55 + 0.3) + side * off
				m.rotation.y = atan2(-d.x, -d.z) + 0.35
				add_child(m)
				var tw = create_tween()
				tw.tween_property(m, "scale", Vector3(0.2, 1.0, 1.3), 0.2)
				tw.tween_callback(m.queue_free)
		"quake":
			_impact_ring(pos, col, reach * 2.4, 0.3)
			_impact_ring(pos, col.lightened(0.3), reach * 1.4, 0.2)
			burst(pos + Vector3(0, 0.4, 0), col, 10, 5.0)
		"snap":
			for sg in [-1.0, 1.0]:
				var j = Style.box(Vector3(0.22, 0.1, reach * 0.8), col.lightened(0.3), 0.02)
				j.position = base + d * (reach * 0.5 + 0.3) + side * sg * 0.7
				j.rotation.y = atan2(-d.x, -d.z) + sg * 0.5
				add_child(j)
				var tj = create_tween()
				tj.set_parallel(true)
				tj.tween_property(j, "position", base + d * (reach * 0.5 + 0.3), 0.14)
				tj.tween_property(j, "rotation:y", atan2(-d.x, -d.z), 0.14)
				tj.chain().tween_callback(j.queue_free)
		"thrust":
			var t = Style.box(Vector3(0.08, 0.08, reach * 1.1), col.lightened(0.5), 0.0)
			t.position = base + d * (reach * 0.6 + 0.2)
			t.rotation.y = atan2(-d.x, -d.z)
			add_child(t)
			var tt = create_tween()
			tt.tween_property(t, "scale", Vector3(0.3, 0.3, 1.5), 0.14)
			tt.tween_callback(t.queue_free)


# Nebelhorn: Schaden, Verlangsamung und Aufdeckung im Kreis
func fog_area(src, c: Vector3, radius: float, dur: float, slow: float, dmg: float) -> void:
	add_shake(0.5)
	Sfx.play("slam")
	_flat_ring(c, radius, Color(0.5, 0.85, 1.0), 0.4)
	burst(c + Vector3(0, 0.6, 0), Color(0.75, 0.9, 1.0), 16, 5.0)
	for f in fighters:
		if not f.alive or not src.is_enemy(f):
			continue
		var off = f.global_position - c
		off.y = 0.0
		if off.length() < radius:
			f.take_damage(dmg, src)
			f.apply_slow(dur, slow)
			f.reveal_t = maxf(f.reveal_t, dur)
			floating_text(f.global_position + Vector3(0, 3.0, 0), "Langsam", Color(0.5, 0.85, 1.0))


# Rammbock: zerstört Kisten entlang des Weges
func ram_blocks(src, pos: Vector3, radius: float, dmg: float) -> void:
	_hit_blocks_in(pos, radius, dmg, src)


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


const IMPACT_GROUP = {
	"gear": "heavy", "wrench": "heavy", "cannon": "heavy", "rocket": "heavy", "rock": "heavy", "ball": "heavy",
	"card": "slice", "shard": "slice", "kunai": "slice", "arrow": "slice", "lance": "slice", "sickle": "slice", "hook": "slice",
	"bubble": "splash", "wave": "splash", "ribbon": "splash", "boomerang": "splash",
	"spore": "puff", "claw": "slice", "blade": "slice", "thorn": "slice", "icicle": "slice", "prism": "slice", "bat": "slice",
	"plasma": "splash", "pulse": "spark", "asteroid": "heavy", "fist": "heavy", "drum": "heavy", "hexnut": "heavy", "clockhand": "heavy", "drill": "heavy", "urchin": "splash", "cheese": "splash", "acorn": "heavy", "log": "heavy",
}


func impact_group(shape: String) -> String:
	return String(IMPACT_GROUP.get(shape, "spark"))


func _impact_ring(pos: Vector3, col: Color, r: float, t: float) -> void:
	var m = Style.box(Vector3(1.0, 0.05, 1.0), col.lightened(0.3), 0.0)
	m.position = Vector3(pos.x, 0.15, pos.z)
	add_child(m)
	m.scale = Vector3(0.3, 1.0, 0.3)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(r, 1.0, r), t)
	tw.tween_property(m, "position:y", 0.05, t)
	tw.chain().tween_callback(m.queue_free)


func _impact_rays(pos: Vector3, dir: Vector3, col: Color, n: int, length: float, spread: float) -> void:
	for i in n:
		var ang = lerpf(-spread, spread, float(i) / float(maxi(n - 1, 1))) if spread < PI else TAU * float(i) / float(n)
		var d = (dir if spread < PI else Vector3(1, 0, 0)).rotated(Vector3.UP, ang)
		var m = Style.box(Vector3(0.1, 0.1, length), col.lightened(0.45), 0.0)
		m.position = pos + d * length * 0.6
		m.rotation.y = atan2(d.x, d.z)
		add_child(m)
		var tw = create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "position", pos + d * length * 1.6, 0.22)
		tw.tween_property(m, "scale", Vector3(0.05, 0.05, 0.2), 0.22)
		tw.chain().tween_callback(m.queue_free)


func impact_fx(pos: Vector3, shape: String, col: Color, dir: Vector3) -> void:
	var p = Vector3(pos.x, maxf(pos.y, 0.9), pos.z)
	var d = Vector3(dir.x, 0, dir.z)
	if d.length() < 0.01:
		d = Vector3(0, 0, 1)
	d = d.normalized()
	match impact_group(shape):
		"heavy":
			burst(p, col, 9, 4.0)
			_impact_ring(p, col, 3.0, 0.28)
		"slice":
			_impact_rays(p, d, col, 5, 0.9, 0.7)
			burst(p, col, 3, 2.0)
		"splash":
			_impact_ring(p, Color(0.8, 0.95, 1.0), 2.2, 0.32)
			burst(p, Color(0.8, 0.95, 1.0), 8, 2.5)
		"puff":
			for i in 5:
				var s = Style.sphere(0.3, Color(col.r, col.g, col.b, 0.6), 1.0, 0.0)
				s.position = p
				add_child(s)
				var a2 = randf() * TAU
				var tw = create_tween()
				tw.set_parallel(true)
				tw.tween_property(s, "position", p + Vector3(cos(a2), 0.5, sin(a2)) * 0.9, 0.4)
				tw.tween_property(s, "scale", Vector3(2.0, 2.0, 2.0), 0.4)
				tw.chain().tween_callback(s.queue_free)
		_:
			_impact_rays(p, d, col, 8, 0.7, PI * 2.0)
			burst(p, col, 4, 2.5)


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
		if (b["kind"] == "crate" or b["kind"] == "safe" or b["kind"] == "weak") and Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length() < radius:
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


func bomb(src, c: Vector3, radius: float, dmg: float, delay: float, col: Color = Color(0.6, 0.85, 1.0)) -> void:
	var mark = Style.cylinder(radius, radius, 0.06, col.lightened(0.2), 0.0)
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


# Sog-Strudel: nach kurzer Verzögerung Schaden und Zug zur Mitte (gleicher Kreis wie die Vorschau)
func vortex(src, c: Vector3, radius: float, dmg: float, delay: float) -> void:
	var col = Color(0.85, 0.5, 1.0)
	var mark = Style.cylinder(radius, radius, 0.06, col, 0.0)
	mark.position = c + Vector3(0, 0.1, 0)
	add_child(mark)
	var inner = Style.cylinder(radius, radius, 0.08, Color(1, 1, 1), 0.0)
	inner.scale = Vector3(0.1, 1.0, 0.1)
	mark.add_child(inner)
	var tw = create_tween()
	tw.tween_property(inner, "scale", Vector3(1, 1, 1), delay)
	tw.tween_callback(func(): _vortex_hit(src, c, radius, dmg, mark))


func _vortex_hit(src, c: Vector3, radius: float, dmg: float, mark) -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	add_shake(0.6)
	Sfx.play("slam")
	_flat_ring(c, radius, Color(0.85, 0.5, 1.0), 0.2)
	burst(c + Vector3(0, 0.6, 0), Color(0.9, 0.65, 1.0), 14, 6.0)
	if src == null or not is_instance_valid(src):
		return
	for f in fighters:
		if not f.alive or not src.is_enemy(f):
			continue
		var off = c - f.global_position
		off.y = 0.0
		if off.length() < radius:
			f.take_damage(dmg, src)
			if f.alive:
				# Geschwindigkeit so, dass der Gegner ungefähr in der Mitte landet (Abbremsung 36/s²)
				f.knock = off.normalized() * sqrt(72.0 * off.length())
				f.stun = maxf(f.stun, 0.3)
	_hit_blocks_in(c, radius, dmg, src)


func shield_area(src, c: Vector3, radius: float, dur: float, reduce: float) -> void:
	_flat_ring(c, radius, Color(0.45, 0.9, 1.0), 0.3)
	burst(c + Vector3(0, 0.6, 0), Color(0.6, 0.95, 1.0), 12, 6.0)
	Sfx.play("pickup", -2.0)
	for f in fighters:
		if not f.alive or f.team != src.team:
			continue
		var off = f.global_position - c
		off.y = 0.0
		if off.length() < radius:
			f.shield_t = maxf(f.shield_t, dur)
			f.shield_reduce = reduce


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
	if kind == "weak":
		if src == null:
			return
		b["hp"] -= dmg
		burst(b["pos"] + Vector3(0, 0.8, 0), Color(0.75, 0.6, 0.5), 8, 4.0)
		if b["hp"] <= 0.0:
			blocks.erase(b)
			b["node"].queue_free()
			burst(b["pos"] + Vector3(0, 0.8, 0), Color(0.75, 0.6, 0.5), 20, 8.0)
			add_shake(0.6)
			sfx_at(b["pos"], "crate")
		return
	if kind == "cover":
		b["hp"] -= dmg
		burst(b["pos"] + Vector3(0, 0.8, 0), Color(0.8, 0.7, 0.55), 4, 3.0)
		if b["hp"] <= 0.0:
			_drop_cover(b)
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


# ---------------- Aufgestellte Dinge ----------------

func add_deploy(kind: String, owner_f, pos: Vector3, r: float, life: float, params: Dictionary):
	var mx = int(params.get("max", 3))
	var mine = []
	for d in deploys:
		if d.kind == kind and d.owner_f == owner_f and not d.done:
			mine.append(d)
	while mine.size() >= mx:
		var old = mine.pop_front()
		old.done = true
		old._remove()
	var d2 = Deployable.new()
	d2.setup(self, kind, owner_f, pos, r, life, params)
	add_child(d2)
	deploys.append(d2)
	return d2


func add_zone(kind: String, owner_f, pos: Vector3, r: float, life: float, params: Dictionary):
	params["max"] = 40
	return add_deploy(kind, owner_f, pos, r, life, params)


# Wurf: Bogenflug zum Zielpunkt, danach Callback (z. B. Falle aufstellen)
func lob(src, from: Vector3, to: Vector3, shape: String, col: Color, on_land: Callable) -> void:
	var m = Node3D.new()
	m.add_child(Style.sphere(0.28, col, 1.0, 0.04))
	add_child(m)
	m.position = from
	var dur = clampf(from.distance_to(to) / 16.0, 0.25, 0.8)
	var tw = create_tween()
	tw.tween_method(_lob_step.bind(m, from, to), 0.0, 1.0, dur)
	tw.tween_callback(_lob_end.bind(m, on_land))


func _lob_step(t: float, m: Node3D, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(m):
		return
	var p = from.lerp(Vector3(to.x, 0.4, to.z), t)
	p.y += sin(t * PI) * 2.2
	m.position = p
	m.rotation.y += 0.4


func _lob_end(m: Node3D, on_land: Callable) -> void:
	if is_instance_valid(m):
		m.queue_free()
	on_land.call()


func make_cover(src, c: Vector3, dir: Vector3, life: float, hp: float) -> void:
	var side = Vector3(-dir.z, 0, dir.x)
	for i in [-1, 0, 1]:
		var pos = c + side * float(i) * 1.7
		pos.y = 0.0
		if block_at(pos) != null or block_at(pos + side * 0.8) != null or block_at(pos - side * 0.8) != null:
			continue
		var blocked = false
		for f in fighters:
			if f.alive and f.global_position.distance_to(pos) < 1.3:
				blocked = true
		if blocked or absf(pos.x) > half - 1.5 or absf(pos.z) > half - 1.5:
			continue
		var size = Vector3(1.7, 1.5, 0.9) if absf(dir.x) < absf(dir.z) else Vector3(0.9, 1.5, 1.7)
		var b = _add_block(pos, size, Color(0.62, 0.55, 0.5), "cover", hp)
		b["node"].scale = Vector3(1, 0.1, 1)
		var tw = create_tween()
		tw.tween_property(b["node"], "scale", Vector3.ONE, 0.18)
		var bb = b
		get_tree().create_timer(life).timeout.connect(func(): _drop_cover(bb))
	burst(c + Vector3(0, 0.6, 0), Color(0.8, 0.7, 0.55), 10, 4.0)
	sfx_at(c, "crate")


func _drop_cover(b) -> void:
	if not blocks.has(b):
		return
	blocks.erase(b)
	if is_instance_valid(b["node"]):
		burst(b["pos"] + Vector3(0, 0.7, 0), Color(0.8, 0.7, 0.55), 8, 4.0)
		b["node"].queue_free()


func relocate_deploys(src, c: Vector3, r: float) -> void:
	var mine = []
	for d in deploys:
		if d.owner_f == src and (d.kind == "shell" or d.kind == "trap") and not d.done:
			mine.append(d)
	var n = mine.size()
	for i in n:
		var a = TAU * float(i) / float(maxi(n, 1)) + 0.5
		var p = c + Vector3(cos(a), 0, sin(a)) * (r * 0.5 if n > 1 else 0.0)
		if block_at(p) != null:
			p = c
		burst(mine[i].global_position + Vector3(0, 0.5, 0), Color(0.6, 0.9, 1.0), 8, 4.0)
		mine[i].global_position = Vector3(p.x, 0, p.z)
		mine[i].age = 0.0
		mine[i].armed = 0.8
		burst(p + Vector3(0, 0.5, 0), Color(0.6, 0.9, 1.0), 8, 4.0)
	_flat_ring(c, r, Color(0.6, 0.9, 1.0), 0.4)


# Warnlinie, danach Callback
func warn_line(a: Vector3, b: Vector3, delay: float, col: Color, cb: Callable) -> void:
	var seg = b - a
	var bar = Style.box(Vector3(0.35, 0.05, seg.length()), col, 0.0)
	bar.material_override.set_shader_parameter("flash", 0.7)
	add_child(bar)
	bar.position = (a + b) * 0.5 + Vector3(0, 0.1, 0)
	bar.rotation.y = atan2(-seg.x, -seg.z)
	var tw = create_tween()
	tw.tween_property(bar, "scale", Vector3(3.0, 1.0, 1.0), delay)
	tw.tween_callback(func():
		bar.queue_free()
		cb.call())


func jet_fx(pos: Vector3, dir: Vector3, len: float, w: float) -> void:
	add_shake(0.6)
	Sfx.play("slam")
	for i in 7:
		var m = Style.sphere(0.5, Color(0.6, 0.9, 1.0), 0.8, 0.0)
		m.material_override.set_shader_parameter("flash", 0.5)
		add_child(m)
		m.position = pos + dir * 1.0 + Vector3(0, 1.0, 0)
		var tw = create_tween()
		tw.tween_property(m, "position", pos + dir * (1.0 + len * float(i + 1) / 7.0) + Vector3(0, 0.9, 0), 0.25)
		tw.tween_property(m, "scale", Vector3.ZERO, 0.15)
		tw.tween_callback(m.queue_free)


# Stoersender: zerstoert gegnerische aufgestellte Dinge, verlangsamt und schadet
func silence_area(src, c: Vector3, r: float, dmg: float, slow: float, slow_t: float) -> void:
	add_shake(0.5)
	Sfx.play("slam")
	_flat_ring(c, r, Color(0.9, 0.75, 0.4), 0.35)
	burst(c + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.5), 14, 5.0)
	for d in deploys.duplicate():
		if d.owner_f != null and is_instance_valid(d.owner_f) and d.owner_f.team != src.team and not d.done:
			if d.global_position.distance_to(c) < r + 0.5:
				d.done = true
				burst(d.global_position + Vector3(0, 0.5, 0), Color(1.0, 0.9, 0.5), 10, 4.0)
				d._remove()
	for f in fighters:
		if f.alive and src.is_enemy(f) and f.global_position.distance_to(c) < r:
			f.take_damage(dmg, src)
			f.apply_slow(slow_t, slow)


func add_team_cube(f) -> void:
	var t = int(f.team)
	team_power[t] = int(team_power.get(t, 0)) + 1
	for m in fighters:
		if m.team == t:
			m.set_power(int(team_power[t]), m == f)


func team_cube_drop(f) -> int:
	# Teamstand bleibt beim Team. Erst wenn das letzte Mitglied fällt, wird er fallen gelassen.
	for m in fighters:
		if m != f and m.team == f.team and m.alive:
			return 1
	return 1 + int(team_power.get(int(f.team), f.power))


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
		if mode != "knock":
			for i in team_cube_drop(f):
				spawn_cube(f.global_position)
	if f.gems > 0:
		for i in f.gems:
			spawn_gem(f.global_position + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5)))
		f.gems = 0
	if killer != null and killer != f:
		hud.add_feed("%s besiegt %s" % [killer.display_name, f.display_name], Color(1, 1, 1))
		killer.kills += 1
		if mode == "bounty" and killer.team != f.team and end_timer < 0.0:
			var reward = 1 + f.bounty
			mode_score[killer.team] += float(reward)
			killer.bounty = mini(killer.bounty + 1, 5)
			floating_text(killer.global_position + Vector3(0, 2.8, 0), "+%d Sterne" % reward if reward > 1 else "+1 Stern", Color(1.0, 0.85, 0.2))
			if mode_score[killer.team] >= float(BOUNTY_GOAL):
				_end_team_match(killer.team, "KOPFGELD KASSIERT!")
	else:
		hud.add_feed("%s hat das Gas erwischt" % f.display_name, Color(0.6, 1.0, 0.4))
	f.bounty = 0
	if respawn_mode():
		respawns.append({"f": f, "t": 4.0 if mode == "gems" else (3.0 if mode == "ball" else 5.0)})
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
		elif event.keycode == KEY_Q and event.pressed:
			_on_gadget()
		elif event.keycode == KEY_ESCAPE and event.pressed:
			if mouse_sup or mouse_atk:
				mouse_sup = false
				mouse_atk = false
			else:
				hud.toggle_pause()


func _start_mouse_super() -> void:
	if not player.alive or frozen:
		return
	if player.dig_t > 0.0:
		player.do_super(Vector3.ZERO, 0.0)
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
	var md = _mouse_attack_dir()
	player.shoot(md, _mouse_attack_dist())


func _mouse_attack_dir() -> Vector3:
	var hit = mouse_ground()
	if hit != null:
		var d = hit - player.global_position
		d.y = 0.0
		if d.length() > 0.05:
			return d.normalized()
	return player.face_dir


# Wurf-Brawler: Entfernung bis zum Mauszeiger (0 = volle Reichweite)
func _mouse_attack_dist() -> float:
	if player.atk_kind() != "lob":
		return 0.0
	var hit = mouse_ground()
	if hit != null:
		var d = hit - player.global_position
		d.y = 0.0
		return d.length()
	return 0.0


# Touch: Wurfweite aus der Zugweite des Daumens (Antippen = Auto-Ziel oder volle Reichweite)
func resolve_attack_dist(vec: Vector2, tapped: bool) -> float:
	if player.atk_kind() != "lob":
		return 0.0
	if tapped:
		var t = _auto_target(player) if Game.auto_aim else null
		if t != null:
			var off = t.global_position - player.global_position
			off.y = 0.0
			return off.length()
		return 0.0
	return clampf(vec.length(), 0.0, 1.0) * player.lob_range()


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
	player.shoot(resolve_attack_dir(vec, tapped), resolve_attack_dist(vec, tapped))


func _on_gadget() -> void:
	if player == null or not player.alive or frozen:
		return
	if not player.use_gadget():
		hud.show_hint("Gadget nicht bereit")


func _on_super_released(vec: Vector2, tapped: bool, cancelled: bool) -> void:
	if cancelled or player == null or not player.alive or frozen:
		return
	var aim = resolve_super_aim(vec, tapped)
	player.do_super(aim[0], aim[1])


func _on_quit() -> void:
	if ended:
		return
	ended = true
	if training:
		finished.emit({"training": true})
		return
	var place = alive_count() if mode == "solo" else 6
	finished.emit(_result(false, false, place, true))


func _result(won: bool, draw: bool, place: int, left: bool = false) -> Dictionary:
	var coll = collected
	return {"mode": mode, "won": won, "draw": draw, "place": place, "kills": player.kills,
		"damage": int(player.damage_done), "collected": coll, "difficulty": Game.difficulty,
		"brawler": player.id, "left": left, "taken": int(player.damage_taken), "supers": player.supers_used}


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
			atk_dir = resolve_attack_dir(hud.aim_vec, hud.aim_vec.length() < Hud.TAP_LIMIT)
			atk_dist = resolve_attack_dist(hud.aim_vec, hud.aim_vec.length() < Hud.TAP_LIMIT)
		if hud.sup_live:
			sup_active = true
			sup_cancel = hud.sup_cancel
			var aim = resolve_super_aim(hud.sup_vec, hud.sup_vec.length() < Hud.TAP_LIMIT)
			sup_dir = aim[0]
			sup_dist = aim[1]
	else:
		if mouse_atk:
			atk_active = true
			atk_dir = _mouse_attack_dir()
			atk_dist = _mouse_attack_dist()
		if mouse_sup:
			sup_active = true
			var a2 = _mouse_super_aim()
			sup_dir = a2[0]
			sup_dist = a2[1]
	player.aiming = atk_active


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
		for l in player.attack_lanes(atk_dir, atk_dist):
			if player.atk_kind() == "lob":
				lanes.append(l)
			else:
				lanes.append(clip_lane(l))
		var ac = player.attack_circle(atk_dir, atk_dist)
		if ac != null:
			circles.append(ac)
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


# ---------------- Neue Modi: Brawlball, Kopfgeld, Zonenkontrolle ----------------

func _in_goal_zone(x: float, z: float, w: float, h: float) -> bool:
	return mode == "ball" and absf(x) + w * 0.5 > 17.0 and absf(z) - h * 0.5 < 7.5


func _setup_ball() -> void:
	for t in 2:
		var sx = -(half - 1.3) if t == 0 else (half - 1.3)
		var col = Color(0.3, 0.55, 0.95) if t == 0 else Color(0.95, 0.35, 0.3)
		var pad = Style.box(Vector3(2.6, 0.05, 9.2), col, 0.0)
		pad.position = Vector3(sx, 0.03, 0)
		add_child(pad)
		for pz in [-4.7, 4.7]:
			var post = Style.box(Vector3(0.4, 2.2, 0.4), Color(0.95, 0.95, 1.0), 0.04)
			post.position = Vector3(sx, 1.1, pz)
			add_child(post)
	var mid = Style.cylinder(0.12, 0.12, 0.04, Color(1, 1, 1), 0.0)
	mid.scale = Vector3(1.0, 1.0, 1.0)
	mid.position = Vector3(0, 0.03, 0)
	add_child(mid)
	ball = Node3D.new()
	ball.position = Vector3(0, 0.8, 0)
	ball_spin = Node3D.new()
	ball.add_child(ball_spin)
	ball_spin.add_child(Style.sphere(0.75, Color(0.97, 0.97, 1.0), 1.0, 0.05))
	for i in 6:
		var dirs = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
		var patch = Style.sphere(0.26, Color(0.12, 0.12, 0.18), 1.0, 0.0)
		patch.position = dirs[i] * 0.62
		ball_spin.add_child(patch)
	var sh = Style.blob_shadow(0.8, 0.3)
	sh.position = Vector3(0, -0.76, 0)
	ball.add_child(sh)
	add_child(ball)


func _update_ball(delta: float) -> void:
	if ball == null or kick_t > 0.0:
		return
	var prev = ball.position
	for f in fighters:
		if not f.alive:
			continue
		var d = ball.position - f.global_position
		d.y = 0.0
		var dist = d.length()
		if dist < 1.5:
			var n = Vector3(f.face_dir.x, 0, f.face_dir.z).normalized()
			if dist > 0.05:
				n = d.normalized()
			var closing = Vector3(f.velocity.x, 0, f.velocity.z).dot(n)
			var want = maxf(closing * 1.5, 2.5)
			var cur = ball_vel.dot(n)
			if cur < want:
				ball_vel += n * (want - cur)
			ball.position = Vector3(f.global_position.x + n.x * 1.5, ball.position.y, f.global_position.z + n.z * 1.5)
	if block_at(Vector3(ball.position.x, 0, ball.position.z)) != null:
		ball.position = prev
	ball_vel.y = 0.0
	if ball_vel.length() > 20.0:
		ball_vel = ball_vel.normalized() * 20.0
	var nx = ball.position.x + ball_vel.x * delta
	if block_at(Vector3(nx + signf(ball_vel.x) * 0.6, 0, ball.position.z)) != null:
		ball_vel.x = -ball_vel.x * 0.6
		nx = ball.position.x
	var nz = ball.position.z + ball_vel.z * delta
	if block_at(Vector3(nx, 0, nz + signf(ball_vel.z) * 0.6)) != null:
		ball_vel.z = -ball_vel.z * 0.6
		nz = ball.position.z
	ball.position = Vector3(nx, 0.8, nz)
	ball_vel *= pow(0.35, delta)
	if ball_vel.length() < 0.2:
		ball_vel = Vector3.ZERO
	elif ball_spin != null:
		var axis = Vector3.UP.cross(ball_vel).normalized()
		ball_spin.global_rotate(axis, ball_vel.length() * delta / 0.75)
	if absf(ball.position.z) < 4.6 and absf(ball.position.x) > half - 2.6 and end_timer < 0.0:
		_ball_goal(0 if ball.position.x > 0.0 else 1)


func ball_hit_by(p: Vector3, d: Vector3, spd: float) -> bool:
	if ball == null or kick_t > 0.0:
		return false
	if Vector2(p.x - ball.position.x, p.z - ball.position.z).length() > 1.2:
		return false
	var dd = Vector3(d.x, 0, d.z).normalized()
	ball_vel = dd * clampf(spd * 0.8, 8.0, 18.0)
	burst(ball.position, Color(1, 1, 1), 6, 4.0)
	sfx_at(ball.position, "pickup", -4.0)
	return true


func _ball_goal(team: int) -> void:
	mode_score[team] += 1.0
	ball_vel = Vector3.ZERO
	burst(ball.position, Color(1.0, 0.9, 0.4), 24, 8.0)
	add_shake(0.8)
	var mine = team == player.team
	hud.show_banner("TOR!" if mine else "GEGENTOR!")
	Sfx.play("win" if mine else "lose")
	if mode_score[team] >= float(BALL_GOALS):
		_end_team_match(team, "TOR ZUM SIEG!")
		return
	kick_t = 2.2
	frozen = true


func _ball_kickoff() -> void:
	ball.position = Vector3(0, 0.8, 0)
	ball_vel = Vector3.ZERO
	respawns.clear()
	for f in fighters:
		var sp = Vector3(f.get_meta("spawn"))
		f.respawn(sp, (-sp).normalized())
		f.global_position = sp
	frozen = false
	hud.show_banner("LOS!")


func _setup_zone() -> void:
	var outer = Style.cylinder(ZONE_R, ZONE_R, 0.05, Color(0.7, 0.7, 0.8), 0.0)
	outer.position = Vector3(0, 0.03, 0)
	add_child(outer)
	var inner = Style.cylinder(ZONE_R - 0.5, ZONE_R - 0.5, 0.07, Color(0.45, 0.45, 0.55), 0.0)
	inner.position = Vector3(0, 0.035, 0)
	add_child(inner)
	zone_discs = [outer, inner]


func _update_zone(delta: float) -> void:
	var cnt = [0, 0]
	for f in fighters:
		if f.alive and Vector2(f.global_position.x, f.global_position.z).length() < ZONE_R:
			cnt[f.team] += 1
	var st = -1
	if cnt[0] > 0 and cnt[1] == 0:
		st = 0
	elif cnt[1] > 0 and cnt[0] == 0:
		st = 1
	elif cnt[0] > 0 and cnt[1] > 0:
		st = 2
	if st == 0 or st == 1:
		mode_score[st] += delta * 1.5
	if st != zone_owner:
		zone_owner = st
		var col = Color(0.7, 0.7, 0.8)
		if st == 0:
			col = Color(0.3, 0.6, 1.0)
		elif st == 1:
			col = Color(1.0, 0.4, 0.35)
		elif st == 2:
			col = Color(1.0, 0.85, 0.3)
		if zone_discs.size() == 2:
			zone_discs[0].material_override.set_shader_parameter("albedo", col.lightened(0.2))
			zone_discs[1].material_override.set_shader_parameter("albedo", col.darkened(0.3))
	for t in 2:
		if mode_score[t] >= ZONE_GOAL and end_timer < 0.0:
			_end_team_match(t, "ZONE GEHALTEN!")
			return


func _check_time() -> void:
	if end_timer >= 0.0 or time_limit() <= 0.0 or match_time < time_limit():
		return
	var a = 0.0
	var b = 0.0
	if mode == "gems":
		a = float(team_gems(0))
		b = float(team_gems(1))
	elif mode == "heist":
		a = safe_ratio(0)
		b = safe_ratio(1)
	else:
		a = mode_score[0]
		b = mode_score[1]
	if is_equal_approx(a, b):
		_end_team_match(-1, "UNENTSCHIEDEN")
	else:
		_end_team_match(0 if a > b else 1, "ZEIT ABGELAUFEN")


func _team_hp(t: int) -> float:
	var s = 0.0
	for f in fighters:
		if f.alive and f.team == t:
			s += f.hp
	return s


func _check_knock(delta: float) -> void:
	if knock_next > 0.0:
		knock_next -= delta
		if knock_next <= 0.0:
			_knock_new_round()
		return
	round_t += delta
	var a0 = team_alive(0)
	var a1 = team_alive(1)
	var win = -2
	if a0 == 0 and a1 == 0:
		win = -1
	elif a0 == 0:
		win = 1
	elif a1 == 0:
		win = 0
	elif round_t >= KNOCK_ROUND_T:
		var h0 = _team_hp(0)
		var h1 = _team_hp(1)
		win = -1 if is_equal_approx(h0, h1) else (0 if h0 > h1 else 1)
	if win == -2:
		return
	if win >= 0:
		mode_score[win] += 1.0
		if mode_score[win] >= float(KNOCK_WIN):
			_end_team_match(win, "K.O.-SIEG!")
			return
	var mine = win == player.team
	hud.show_banner("RUNDE GEWONNEN" if mine else ("UNENTSCHIEDEN" if win == -1 else "RUNDE VERLOREN"))
	frozen = true
	knock_next = 2.6


func _knock_new_round() -> void:
	round_t = 0.0
	respawns.clear()
	elim_order.clear()
	for f in fighters:
		var sp = Vector3(f.get_meta("spawn"))
		f.respawn(sp, (-sp).normalized())
		f.global_position = sp
	follow = player
	frozen = false
	hud.show_banner("LOS!")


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
		if f.team != viewer.team and in_bush(f.global_position) and f.global_position.distance_to(viewer.global_position) > 5.5 and not f.is_revealed():
			hidden = true
		if f.team != viewer.team and f.is_cloaked() and f.global_position.distance_to(viewer.global_position) > 3.0 and not f.is_revealed():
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
	if training:
		_update_training()
	if kick_t > 0.0:
		kick_t -= delta
		if kick_t <= 0.0 and end_timer < 0.0:
			_ball_kickoff()
	if not frozen:
		match_time += delta
		if gas_active:
			_update_gas(delta)
		if respawn_mode():
			_update_respawns(delta)
			_check_time()
		if mode == "gems":
			_update_gems(delta)
		elif mode == "ball":
			_update_ball(delta)
		elif mode == "zone":
			_update_zone(delta)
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
	if training:
		return
	if end_timer < 0.0:
		if mode == "knock":
			_check_knock(delta)
		elif autoplay and not respawn_mode():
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
	cam_pos = cam_pos.lerp(tgt, clampf(delta * 7.0, 0.0, 1.0))
	var mv = Vector3.ZERO
	if follow != null and follow.alive:
		mv = follow.move_dir
		mv.y = 0.0
	look = look.lerp(mv * CAM_LOOK, clampf(delta * 2.5, 0.0, 1.0))
	var cp = cam_pos + look
	cp.x = clampf(cp.x, -(half - 8.0), half - 8.0)
	cp.z = clampf(cp.z, -(half - 7.0), half - 7.0)
	cp += Vector3(0, 0, -CAM_AHEAD)
	shake = maxf(0.0, shake - delta * 2.5)
	var so = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake * 0.3
	var asp = get_viewport().get_visible_rect().size.aspect()
	var zoom = clampf(1.7778 / maxf(asp, 0.5), 1.0, 1.45)
	var ch = CAM_H * zoom
	camera.position = cp + Vector3(0, ch, ch / tan(deg_to_rad(CAM_PITCH))) + so
	for bn in bush_nodes:
		var k = 1.0 + sin(anim_t * 1.6 + bn.position.x * 0.7) * 0.025
		bn.scale = Vector3(k, 1.0 / k, k)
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
	_add_block(pos, size, _rock_color(), "rock")
