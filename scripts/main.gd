extends Node
# Wechselt zwischen Lobby, Match und Ergebnis

var current = null


func _ready() -> void:
	show_lobby()


func _swap(n) -> void:
	get_tree().paused = false
	if current != null:
		remove_child(current)
		current.queue_free()
	current = n
	add_child(n)


func show_lobby() -> void:
	var l = Lobby.new()
	l.play_pressed.connect(start_match)
	l.train_pressed.connect(start_training)
	_swap(l)
	Sfx.start_music(-10.0)


func start_match() -> void:
	var a = Arena.new()
	a.finished.connect(_on_finished)
	_swap(a)
	Sfx.start_music(-18.0)


func start_training(id: String) -> void:
	var a = Arena.new()
	a.training = true
	a.forced_ids = [id, "bolt", "bolt", "bolt", "bolt", "bolt"]
	a.finished.connect(_on_finished)
	_swap(a)
	Sfx.start_music(-18.0)


func _on_finished(res: Dictionary) -> void:
	if res.get("training", false):
		show_lobby()
		return
	var rep = Game.apply_result(res)
	var r = ResultScreen.new()
	r.res = res
	r.rep = rep
	r.continue_pressed.connect(show_lobby)
	_swap(r)
	Sfx.start_music(-12.0)
