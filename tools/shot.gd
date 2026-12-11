extends Node
# Screenshots: SHOT_DIR=/pfad xvfb-run godot --path . --rendering-driver opengl3 res://tools/shot.tscn

var frames = 0
var arena = null
var lobby = null
var dir = ""


func _ready() -> void:
	dir = OS.get_environment("SHOT_DIR")
	lobby = Lobby.new()
	add_child(lobby)


func _snap(name: String) -> void:
	var img = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + name + ".png")
	print("shot ", name, " ", img.get_size())


func _process(delta: float) -> void:
	frames += 1
	if frames == 45:
		_snap("lobby_bolt")
		lobby._select("mira", false)
	if frames == 90:
		_snap("lobby_mira")
		lobby._select("rocko", false)
	if frames == 135:
		_snap("lobby_rocko")
		lobby._select("dorn", false)
	if frames == 180:
		_snap("lobby_dorn")
		lobby.queue_free()
		Game.selected = "bolt"
		arena = Arena.new()
		add_child(arena)
	if arena != null and is_instance_valid(arena) and arena.player != null:
		var a = float(frames) * 0.02
		arena.hud.move_vec = Vector2(0.6, -0.3)
		if frames == 330:
			arena.hud.aiming = true
			arena.hud.aim_vec = Vector2(0.8, -0.4)
			arena.player.charge = 100.0
		if frames == 345:
			_snap("arena_aim")
			arena.hud.aiming = false
			arena._on_attack(Vector2(0.8, -0.4), false)
		if frames == 400:
			arena.player.charge = 100.0
			arena._on_super()
		if frames == 415:
			_snap("arena_action")
		if frames == 500:
			arena.player.take_damage(1500.0, null)
			arena.player.power = 2
		if frames == 520:
			_snap("arena_hurt")
			arena.queue_free()
			var r = ResultScreen.new()
			r.place = 1
			r.kills = 3
			r.delta_t = 10
			r.total = 42
			r.brawler_id = "bolt"
			add_child(r)
		if frames == 545:
			_snap("result_win")
			get_tree().quit()
