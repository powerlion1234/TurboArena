extends Node
# Screenshots (echtes OpenGL nötig):
#   SHOT_DIR=/pfad SHOT=menu|arena|result [BRAWLER=nyx] [GMODE=gems] [SUP=1]
#   xvfb-run godot --path . --rendering-driver opengl3 res://tools/shot.tscn

var frames = 0
var arena = null
var lobby = null
var dir = ""
var kind = ""


func _ready() -> void:
	dir = OS.get_environment("SHOT_DIR")
	kind = OS.get_environment("SHOT")
	if OS.get_environment("GMODE") != "":
		Game.mode = OS.get_environment("GMODE")
	if OS.get_environment("MAP") != "":
		Game.map_id = OS.get_environment("MAP")
	if OS.get_environment("BRAWLER") != "":
		Game.owned[OS.get_environment("BRAWLER")] = true
		Game.selected = OS.get_environment("BRAWLER")
	if OS.get_environment("ALL") != "":
		for id in Game.order:
			Game.owned[id] = true
	Game.coins = 1200
	Game.level = 4
	if kind == "menu":
		lobby = Lobby.new()
		add_child(lobby)
	elif kind == "arena" or kind == "map":
		arena = Arena.new()
		add_child(arena)
		arena.touch = true
	elif kind == "result":
		var res = {"mode": "solo", "won": true, "draw": false, "place": 1, "kills": 3, "damage": 5200, "collected": 4, "brawler": Game.selected, "difficulty": "normal"}
		var rep = Game.apply_result(res)
		var r = ResultScreen.new()
		r.res = res
		r.rep = rep
		add_child(r)


func _snap(name: String) -> void:
	var img = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + name + ".png")
	print("shot ", name, " ", img.get_size())


func _process(_delta: float) -> void:
	frames += 1
	if kind == "menu":
		var order = ["play", "brawler", "shop", "quests", "collection"]
		var i = frames / 20
		if frames % 20 == 1 and i < order.size():
			lobby._goto(order[i], false)
			if order[i] == "brawler":
				lobby._pick(OS.get_environment("BRAWLER") if OS.get_environment("BRAWLER") != "" else "flare")
		if frames % 20 == 19 and i < order.size():
			_snap("menu_" + order[i])
		if frames > 20 * order.size():
			get_tree().quit()
	elif kind == "map" and arena.player != null:
		if frames == 5:
			arena.set_process(false)
			arena.frozen = true
			arena.camera.rotation_degrees = Vector3(-90, 0, 0)
			arena.camera.position = Vector3(0, 70, 0)
			arena.hud.visible = false
		if frames == 12:
			_snap("map_" + arena.theme_id + "_" + arena.mode)
			get_tree().quit()
	elif kind == "arena" and arena.player != null:
		arena.hud.move_vec = Vector2(0.0, 0.0)
		if frames == 30:
			arena.player.position = Vector3(0, 0, 8)
			for f in arena.fighters:
				if f != arena.player:
					f.position = Vector3(f.position.x * 0.4, 0, f.position.z * 0.4 - 2.0)
		if frames == 45:
			arena.hud.atk_id = 0
			arena.hud.aim_vec = Vector2(0.15, -0.9)
		if frames == 60:
			_snap("arena_" + arena.theme_id + "_attack")
			arena.hud.atk_id = -1
			arena.hud.aim_vec = Vector2.ZERO
			arena.player.charge = 100.0
		if frames == 70:
			arena.hud.sup_live = true
			arena.hud.sup_id = 1
			arena.hud.sup_vec = Vector2(0.1, -0.7)
		if frames == 90:
			_snap("arena_" + arena.theme_id + "_super")
			arena.hud.sup_live = false
			arena.hud.sup_id = -1
			arena.player.take_damage(1500.0, null)
		if frames == 100:
			arena.player.since_hit = 3.5
		if frames == 130:
			_snap("arena_regen")
			get_tree().quit()
	elif kind == "result":
		if frames == 40:
			_snap("result")
			get_tree().quit()
