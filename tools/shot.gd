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
	elif kind == "arena" or kind == "map" or kind == "training":
		arena = Arena.new()
		if kind == "training":
			arena.training = true
			arena.forced_ids = [OS.get_environment("BRAWLER") if OS.get_environment("BRAWLER") != "" else "klink", "bolt", "bolt", "bolt", "bolt", "bolt"]
		add_child(arena)
		arena.touch = true
	elif kind == "lineup":
		RenderingServer.set_default_clear_color(Color(0.55, 0.7, 0.95))
		var ids = OS.get_environment("IDS").split(",")
		var per = 6
		var cam = Camera3D.new()
		add_child(cam)
		cam.fov = 30.0
		var rows = int(ceil(float(ids.size()) / float(per)))
		cam.position = Vector3(0, 1.6 + float(rows - 1) * 1.6, -15.5)
		cam.look_at(Vector3(0, 1.4 + float(rows - 1) * 1.6, 0), Vector3.UP)
		for i in ids.size():
			var m = BrawlerModel.new()
			add_child(m)
			m.build(ids[i])
			var r = i / per
			var c = i % per
			m.position = Vector3((float(c) - float(per - 1) * 0.5) * -2.5, float(rows - 1 - r) * 3.2, 0)
			m.rotation.y = 0.35
			m.name = "M%d" % i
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
		var order = ["brawler", "collection", "profile", "play", "quests", "settings"]
		var i = frames / 20
		if frames % 20 == 1 and i < order.size():
			if order[i] == "settings":
				lobby._open_settings()
				lobby.settings_panel._show_tab(OS.get_environment("TAB") if OS.get_environment("TAB") != "" else "Audio")
			elif order[i] == "skins":
				var bid = OS.get_environment("BRAWLER") if OS.get_environment("BRAWLER") != "" else "flare"
				Game.mastery[bid] = 4
				Game.coins = 2000
				Game.skins_owned[bid] = ["farbe"]
				Game.skin_sel[bid] = "farbe"
				lobby._goto("brawler", false)
				lobby._pick(bid)
				lobby._open_skins(bid)
			else:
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
		if frames == 20 and OS.get_environment("INTRO") == "1":
			_snap("intro")
			get_tree().quit()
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
	elif kind == "training" and arena.player != null:
		if frames == 20:
			var ds = []
			for f in arena.fighters:
				if f.has_meta("dummy"):
					ds.append(f)
			ds[0].slow_t = 5.0
			ds[0].mark_t = 5.0
			ds[1].cloak_t = 5.0
			ds[1].root_t = 5.0
			arena.player.buff_t = 5.0
			arena.player.link_t = 5.0
		if frames == 60:
			arena.hud.atk_id = 0
			arena.hud.aim_vec = Vector2(0.0, -0.9)
		if frames == 75:
			_snap("training")
			get_tree().quit()
	elif kind == "lineup":
		if OS.get_environment("POSES") == "1":
			var ms = []
			for ch in get_children():
				if ch is BrawlerModel:
					ms.append(ch)
			if frames == 5:
				ms[1].swing = 0.5
				ms[2].cast = 0.55
				ms[3].react = 0.8
				ms[4].stunned = true
				ms[5].dead = true
			if frames == 5 or frames == 6:
				for k in [1, 2, 3]:
					pass
		if frames == 12:
			_snap("lineup_" + OS.get_environment("NAME"))
			get_tree().quit()
	elif kind == "result":
		if frames == 40:
			_snap("result")
			get_tree().quit()
