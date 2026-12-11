extends Node
# Headless-Test: godot --headless --path . --fixed-fps 60 res://tools/autotest.tscn

var frames = 0
var arena = null
var lobby = null
var phase = 0


func _ready() -> void:
	lobby = Lobby.new()
	add_child(lobby)
	print("LOBBY gebaut")


func _process(delta: float) -> void:
	frames += 1
	if phase == 0 and frames == 30:
		for id in Game.order:
			lobby._select(id, false)
		lobby.queue_free()
		arena = Arena.new()
		add_child(arena)
		arena.finished.connect(_on_finished)
		phase = 1
		print("ARENA gebaut, Bloecke: ", arena.blocks.size(), " Kaempfer: ", arena.fighters.size())
	if phase == 1 and arena != null and arena.player != null:
		var a = float(frames) * 0.03
		arena.hud.move_vec = Vector2(sin(a), cos(a * 0.7))
		if frames % 25 == 0:
			arena._on_attack(Vector2.ZERO, true)
		if frames % 400 == 0:
			arena.player.charge = 100.0
			arena._on_super()
		if frames % 600 == 0:
			print("t=", int(arena.match_time), " alive=", arena.alive_count(), " hp=", int(arena.player.hp), " cubes=", arena.cubes.size())
	if frames > 9000:
		print("TIMEOUT ohne Ende")
		get_tree().quit()


func _on_finished(place, kills) -> void:
	print("FINISHED place=", place, " kills=", kills)
	var r = ResultScreen.new()
	r.place = place
	r.kills = kills
	r.delta_t = 3
	r.total = 10
	r.brawler_id = "mira"
	add_child(r)
	print("RESULT gebaut")
	get_tree().quit()
