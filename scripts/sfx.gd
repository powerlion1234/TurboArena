extends Node
# Sound-Manager: Effekte aus einem Pool, Musik als Schleife

var sounds = {}
var pool = []
var pool_i = 0
var music = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["shoot", "hit", "hurt", "super", "pickup", "click", "win", "lose", "crate", "slam"]:
		var path = "res://audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sounds[n] = load(path)
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	if ResourceLoader.exists("res://audio/music.wav"):
		music.stream = load("res://audio/music.wav")
		music.finished.connect(_on_music_finished)


func play(sname: String, vol: float = 0.0, pitch: float = 1.0) -> void:
	if not Game.sound_on or Game.sfx_vol <= 0.01:
		return
	if not sounds.has(sname):
		return
	var p = pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = sounds[sname]
	p.volume_db = vol + linear_to_db(Game.sfx_vol)
	p.pitch_scale = pitch
	p.play()


var music_base = -10.0


func apply_music_vol() -> void:
	music.volume_db = music_base + linear_to_db(maxf(Game.music_vol, 0.001))


func start_music(vol: float = -10.0) -> void:
	music_base = vol
	music.volume_db = vol + linear_to_db(maxf(Game.music_vol, 0.001))
	if not Game.music_on or music.stream == null:
		music.stop()
		return
	if not music.playing:
		music.play()


func stop_music() -> void:
	music.stop()


func _on_music_finished() -> void:
	if Game.music_on:
		music.play()
