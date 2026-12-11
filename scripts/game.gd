extends Node
# Globale Daten: Brawler-Werte, Pokale, Einstellungen, Speicherstand

const SAVE_PATH = "user://turbo_arena.cfg"

var order = ["bolt", "rocko", "mira", "dorn"]
var selected = "bolt"
var trophies = {}
var sound_on = true
var music_on = true
var auto_aim = true
var low_quality = false

var BRAWLERS = {
	"bolt": {
		"name": "Bolt",
		"role": "Allrounder",
		"hp": 3400.0, "speed": 5.4, "damage": 820.0, "count": 1, "spread": 0.0,
		"range": 11.5, "pspeed": 24.0, "psize": 0.32, "pierce": false, "reload": 1.25,
		"color": Color(0.27, 0.56, 0.96), "accent": Color(1.0, 0.82, 0.2),
		"proj_color": Color(0.4, 0.9, 1.0),
		"super": "ring", "super_name": "Strom-Salve", "super_range": 9.0,
		"super_desc": "Feuert zwölf Blitze in alle Richtungen."
	},
	"rocko": {
		"name": "Rocko",
		"role": "Tank",
		"hp": 5600.0, "speed": 4.3, "damage": 470.0, "count": 5, "spread": 34.0,
		"range": 7.0, "pspeed": 17.0, "psize": 0.28, "pierce": false, "reload": 1.55,
		"color": Color(0.64, 0.52, 0.42), "accent": Color(0.45, 0.78, 0.3),
		"proj_color": Color(0.85, 0.7, 0.45),
		"super": "slam", "super_name": "Erdbeben", "super_range": 4.5,
		"super_desc": "Schlägt auf den Boden und schleudert Gegner weg."
	},
	"mira": {
		"name": "Mira",
		"role": "Scharfschützin",
		"hp": 2600.0, "speed": 4.9, "damage": 1150.0, "count": 1, "spread": 0.0,
		"range": 14.5, "pspeed": 15.0, "psize": 0.38, "pierce": true, "reload": 1.7,
		"color": Color(0.58, 0.32, 0.85), "accent": Color(1.0, 0.8, 0.25),
		"proj_color": Color(0.9, 0.5, 1.0),
		"super": "beam", "super_name": "Sternenstrahl", "super_range": 16.0,
		"super_desc": "Ein riesiger Strahl, der alle Gegner auf der Linie trifft."
	},
	"dorn": {
		"name": "Dorn",
		"role": "Nahkämpfer",
		"hp": 3100.0, "speed": 5.7, "damage": 330.0, "count": 3, "spread": 14.0,
		"range": 8.5, "pspeed": 21.0, "psize": 0.24, "pierce": false, "reload": 0.9,
		"color": Color(0.3, 0.7, 0.34), "accent": Color(1.0, 0.45, 0.65),
		"proj_color": Color(1.0, 0.95, 0.75),
		"super": "boost", "super_name": "Turbo-Blüte", "super_range": 10.0,
		"super_desc": "Rennt schneller, lädt blitzschnell nach und heilt sich."
	}
}


func _ready() -> void:
	for id in order:
		trophies[id] = 0
	load_data()


func total_trophies() -> int:
	var t = 0
	for id in order:
		t += int(trophies.get(id, 0))
	return t


func apply_result(place: int) -> int:
	var table = {1: 10, 2: 6, 3: 3, 4: 0, 5: -3, 6: -5}
	var delta = int(table.get(place, -5))
	var old = int(trophies.get(selected, 0))
	var nv = maxi(0, old + delta)
	trophies[selected] = nv
	save_data()
	return nv - old


func save_data() -> void:
	var cf = ConfigFile.new()
	for id in order:
		cf.set_value("trophies", id, int(trophies.get(id, 0)))
	cf.set_value("settings", "selected", selected)
	cf.set_value("settings", "sound_on", sound_on)
	cf.set_value("settings", "music_on", music_on)
	cf.set_value("settings", "auto_aim", auto_aim)
	cf.set_value("settings", "low_quality", low_quality)
	cf.save(SAVE_PATH)


func load_data() -> void:
	var cf = ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	for id in order:
		trophies[id] = int(cf.get_value("trophies", id, 0))
	var sel = str(cf.get_value("settings", "selected", "bolt"))
	if order.has(sel):
		selected = sel
	sound_on = bool(cf.get_value("settings", "sound_on", true))
	music_on = bool(cf.get_value("settings", "music_on", true))
	auto_aim = bool(cf.get_value("settings", "auto_aim", true))
	low_quality = bool(cf.get_value("settings", "low_quality", false))
