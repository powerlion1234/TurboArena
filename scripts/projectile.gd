class_name Projectile
extends Node3D
# Geschoss: bewegt sich in kleinen Schritten, prueft Hindernisse und Kaempfer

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
	var m = Style.sphere(psize, col, 1.0, 0.04)
	m.material_override.set_shader_parameter("flash", 0.18)
	add_child(m)
	var core = Style.sphere(psize * 0.55, Color(1, 1, 1), 1.0, 0.0)
	add_child(core)
	var tl = clampf(speed * 0.045, 0.5, 1.5)
	var trail = Style.cylinder(0.0, psize * 0.85, tl, col.lightened(0.15), 0.0)
	trail.material_override.set_shader_parameter("flash", 0.3)
	trail.rotation_degrees = Vector3(90, 0, 0)
	var pv = Node3D.new()
	pv.rotation.y = atan2(-dir.x, -dir.z)
	trail.position = Vector3(0, 0, tl * 0.5)
	pv.add_child(trail)
	add_child(pv)
	var sh = Style.blob_shadow(psize * 1.1, 0.25)
	sh.position = Vector3(0, -position.y + 0.04, 0)
	add_child(sh)


func _physics_process(delta: float) -> void:
	var step = dir * speed * delta
	var n = maxi(1, int(ceil(step.length() / 0.4)))
	var sub = step / float(n)
	for i in n:
		position += sub
		traveled += sub.length()
		var b = arena.block_at(position)
		if b != null:
			arena.hit_block(b, dmg, owner_f)
			arena.burst(position, col, 5, 2.5)
			queue_free()
			return
		for f in arena.fighters:
			if not f.alive or f == owner_f or hit_list.has(f):
				continue
			if owner_f != null and f.team == owner_f.team:
				continue
			var dx = f.global_position.x - position.x
			var dz = f.global_position.z - position.z
			if sqrt(dx * dx + dz * dz) < Fighter.BODY_R + psize:
				f.take_damage(dmg, owner_f)
				if pull > 0.0 and f.alive and owner_f != null and is_instance_valid(owner_f):
					var to_o = owner_f.global_position - f.global_position
					to_o.y = 0.0
					var pd = minf(pull, maxf(0.0, to_o.length() - 1.8))
					f.knock = to_o.normalized() * sqrt(72.0 * pd)
				hit_list.append(f)
				arena.burst(position, col, 7, 3.0)
				arena.sfx_at(position, "hit")
				if not pierce:
					queue_free()
					return
		if traveled >= max_dist:
			queue_free()
			return
