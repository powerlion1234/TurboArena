extends Node
# Globale Daten: Brawler-Werte, Modi, Schwierigkeit, Fortschritt (XP, Level, Münzen, Quests), Speicherstand

const SAVE_PATH = "user://turbo_arena.cfg"

var order = ["bolt", "rocko", "mira", "dorn", "flare", "brutus", "vex", "moss", "riko", "nyx", "pip", "tika", "bruno", "gus", "lumi", "kaz", "marlo", "sumi", "rivet", "pogo", "torque", "morrow", "klink", "velvet", "skiff", "mica", "rumble", "nori", "brine", "astra", "tempus", "echo", "kronos", "frost", "prisma", "geode", "vesper", "joker", "mull", "nova", "orbit", "kosmo", "mike", "nuss", "bibo"]
var selected = "bolt"
var trophies = {}
var owned = {}
var sound_on = true
var music_on = true
var auto_aim = true
var low_quality = false
var sfx_vol = 1.0
var music_vol = 1.0
var left_hand = false
var stick_scale = 1.0
var colorblind = false
var screen_shake = true
var reduce_flash = false
var big_text = false
var difficulty = "normal"
var mode = "solo"
var map_id = "random"
var cur_map = "dust"

var level = 1
var xp = 0
var coins = 0
var quests = []
var quest_date = ""
var gift_date = ""
var stats = {"matches": 0, "wins": 0, "kills": 0, "damage": 0, "collected": 0}

const DIFFS = {
	"easy": {
		"name": "Leicht", "react": 0.9, "lag": 0.5, "lead": 0.0, "err": 12.0, "err_d": 1.2,
		"miss": 0.30, "think": 0.45, "aim_int": 0.5, "super_cd": 14.0, "sloppy": 0.35
	},
	"normal": {
		"name": "Normal", "react": 0.55, "lag": 0.3, "lead": 0.35, "err": 7.0, "err_d": 0.8,
		"miss": 0.18, "think": 0.3, "aim_int": 0.35, "super_cd": 10.0, "sloppy": 0.15
	},
	"hard": {
		"name": "Schwer", "react": 0.3, "lag": 0.15, "lead": 0.6, "err": 4.0, "err_d": 0.5,
		"miss": 0.10, "think": 0.2, "aim_int": 0.22, "super_cd": 7.0, "sloppy": 0.0
	}
}

const MODES = {
	"solo": {
		"name": "Solo-Showdown", "short": "Solo", "teams": 6, "color": Color(0.95, 0.6, 0.15),
		"goal": "Überlebe als Letzter",
		"desc": "Sechs Kämpfer, jeder gegen jeden. Sammle Power-Würfel aus Kisten, nutze Büsche als Deckung und bleib vor dem Gas. Wer als Letzter steht, gewinnt."
	},
	"duo": {
		"name": "Duo-Showdown", "short": "Duo", "teams": 3, "color": Color(0.3, 0.75, 0.95),
		"goal": "Dein Team überlebt als Letztes",
		"desc": "Drei Teams zu je zwei Kämpfern. Du kämpfst mit einem Bot-Partner, Treffer unter Teamkollegen gibt es nicht. Das letzte Team am Leben gewinnt."
	},
	"gems": {
		"name": "Juwelenjagd", "short": "Juwelen", "teams": 2, "color": Color(0.8, 0.4, 0.95),
		"goal": "Halte 10 Juwelen bis der Countdown endet",
		"desc": "3 gegen 3. Sammle Juwelen aus der Mitte. Hat dein Team 10 Stück, läuft ein Countdown von 15 Sekunden. Wer Juwelen trägt und fällt, verliert sie. Respawn nach wenigen Sekunden."
	},
	"heist": {
		"name": "Tresorraub", "short": "Tresor", "teams": 2, "color": Color(0.95, 0.35, 0.35),
		"goal": "Zerstöre den gegnerischen Tresor",
		"desc": "3 gegen 3. Beschütze deinen Tresor und knacke den der Gegner. Tresore halten viel aus. Nach 3 Minuten gewinnt der Tresor mit mehr Leben."
	},
	"ball": {
		"name": "Brawlball", "short": "Ball", "teams": 2, "color": Color(0.3, 0.85, 0.45),
		"goal": "Schieße zuerst 2 Tore",
		"desc": "3 gegen 3. Bring den Ball ins gegnerische Tor: lauf gegen ihn oder triff ihn mit Angriffen. Wer zuerst 2 Tore hat oder nach 3 Minuten vorn liegt, gewinnt. Nach jedem Tor geht es von vorn los."
	},
	"bounty": {
		"name": "Kopfgeld", "short": "Kopfgeld", "teams": 2, "color": Color(1.0, 0.8, 0.2),
		"goal": "Sammle mehr Sterne als die Gegner",
		"desc": "3 gegen 3. Jeder Abschuss bringt einen Stern. Wer mehrere Abschüsse am Stück schafft, trägt ein Kopfgeld: Besiegst du ihn, gibt es Extra-Sterne. Wer zuerst 12 Sterne hat oder nach 3 Minuten vorn liegt, gewinnt."
	},
	"knock": {
		"name": "Knockout", "short": "Knockout", "teams": 2, "color": Color(0.9, 0.3, 0.75),
		"goal": "Gewinne 2 Runden",
		"desc": "3 gegen 3 in Runden, ohne Respawn. Ist ein ganzes Team besiegt, gewinnt das andere die Runde. Nach 75 Sekunden entscheidet das Leben der Überlebenden. Wer zuerst 2 Runden gewinnt, siegt."
	},
	"zone": {
		"name": "Zonenkontrolle", "short": "Zone", "teams": 2, "color": Color(0.35, 0.75, 1.0),
		"goal": "Halte die Zone in der Mitte",
		"desc": "3 gegen 3. Steht nur dein Team in der Zone, sammelst du Punkte. Stehen beide Teams drin, zählt nichts. Wer zuerst 100 Punkte hat oder nach 3 Minuten vorn liegt, gewinnt."
	}
}

const RARITY_COL = {
	"Start": Color(0.6, 0.72, 0.9), "Selten": Color(0.4, 0.85, 0.4), "Episch": Color(0.75, 0.45, 1.0),
	"Mythisch": Color(1.0, 0.4, 0.4), "Legendär": Color(1.0, 0.82, 0.25), "Eigener": Color(0.4, 1.0, 0.9)
}


const TRIOS = {
	"wildwuchs": {"name": "Wildwuchs", "emblem": "leaf", "color": Color(0.35, 0.8, 0.35), "members": ["dorn", "moss", "pip"],
		"story": "Im Wildwuchs-Wald wacht eine Gemeinschaft aus Pflanzen- und Pilzwesen über den letzten grünen Hain."},
	"eisenherz": {"name": "Eisenherz-Garde", "emblem": "shield", "color": Color(0.5, 0.6, 0.85), "members": ["bolt", "rocko", "brutus"],
		"story": "Die Eisenherz-Garde verteidigt die Arena-Tore: ein Blitzschütze, ein Steinriese und ein Panzerbrecher."},
	"nachtzirkel": {"name": "Nachtzirkel", "emblem": "moon", "color": Color(0.62, 0.4, 0.95), "members": ["mira", "vex", "nyx"],
		"story": "Der Nachtzirkel jagt bei Mondlicht. Wer ihn spürt, hat meist schon verloren."},
	"funkenflug": {"name": "Funkenflug", "emblem": "flame", "color": Color(1.0, 0.55, 0.2), "members": ["flare", "riko", "lumi"],
		"story": "Funkenflug ist eine Truppe von Feuerkünstlern, die jede Schlacht in ein Spektakel verwandelt."},
	"hafenbande": {"name": "Hafenbande", "emblem": "anchor", "color": Color(0.2, 0.65, 0.8), "members": ["gus", "bruno", "marlo"],
		"story": "Die Hafenbande hält den alten Hafen zusammen: Kanonen, Muskeln und Enterhaken."},
	"schrott": {"name": "Schrottplatz-Crew", "emblem": "gearwheel", "color": Color(0.95, 0.6, 0.2), "members": ["rivet", "pogo", "torque"],
		"story": "Die Schrottplatz-Crew baut aus Altmetall Waffen, Fallen und Helfer, und lässt jede Mauer wackeln."},
	"nebel": {"name": "Nebelzirkus", "emblem": "mask", "color": Color(0.75, 0.4, 0.9), "members": ["morrow", "klink", "velvet"],
		"story": "Der Nebelzirkus zieht durch die Arenen: Wo er auftritt, ist nichts so, wie es scheint."},
	"wolken": {"name": "Wolkenbahn", "emblem": "cloud", "color": Color(0.5, 0.78, 1.0), "members": ["skiff", "mica", "rumble"],
		"story": "Die Wolkenbahn-Besatzung fährt hoch über der Arena und lässt von dort Bumerangs, Kugeln und Blicke fallen."},
	"tiefsee": {"name": "Tiefsee-Expedition", "emblem": "wave", "color": Color(0.2, 0.55, 0.85), "members": ["nori", "brine", "astra"],
		"story": "Die Tiefsee-Expedition ist aus dem Meer aufgetaucht und kämpft mit Scheren, Muscheln und Sternenlicht."},
	"chronos": {"name": "Chronos-Orden", "emblem": "gear", "color": Color(0.92, 0.75, 0.3), "members": ["tempus", "echo", "kronos"],
		"story": "Der Chronos-Orden bewacht die Uhrenhalle zwischen den Sekunden. Seine Wächter biegen die Zeit: Sie bremsen, wiederholen und stoppen sie."},
	"kristall": {"name": "Kristallkrone", "emblem": "diamond", "color": Color(0.55, 0.85, 0.95), "members": ["frost", "prisma", "geode"],
		"story": "Die Kristallkrone wächst tief im Eisgebirge. Ihre Wesen frieren, brechen Licht und speichern jeden Schlag in ihrem Panzer."},
	"sterne": {"name": "Sternenjäger", "emblem": "star", "color": Color(0.35, 0.55, 1.0), "members": ["nova", "orbit", "kosmo"],
		"story": "Die Sternenjäger reisen zwischen den Planeten. Sie haben Düsen, Satelliten und die Schwerkraft selbst an ihrer Seite."},
	"nachtmarkt": {"name": "Nachtmarkt", "emblem": "moon", "color": Color(0.78, 0.35, 0.78), "members": ["vesper", "joker", "mull"],
		"story": "Der Nachtmarkt öffnet nur bei Mondschein. Händler handeln mit Blut, Glück und Verstecken unter der Erde."},
	"nagerbande": {"name": "Nagerbande", "emblem": "leaf", "color": Color(0.9, 0.62, 0.25), "members": ["mike", "nuss", "bibo"],
		"story": "Die Nagerbande haust unter der Käsefabrik. Mike gräbt Tunnel, Nuss wirft mit Eicheln und Bibo baut Dämme, wo keiner sie braucht."},
	"schattenpfad": {"name": "Schattenpfad", "emblem": "shuriken", "color": Color(0.85, 0.3, 0.55), "members": ["tika", "kaz", "sumi"],
		"story": "Der Schattenpfad ist ein Orden lautloser Jäger, die nur im Verborgenen kämpfen."}
}

# Rollenmodell: Tank, Assassine, Schadensverursacher, Scharfschütze, Artillerie, Unterstützer, Kontrolleur, Wandbrecher
const ROLE_OF = {
	"bolt": "Schadensverursacher", "rocko": "Tank", "mira": "Scharfschütze", "dorn": "Tank",
	"flare": "Schadensverursacher", "brutus": "Wandbrecher", "vex": "Assassine", "moss": "Unterstützer",
	"riko": "Assassine", "nyx": "Artillerie", "pip": "Schadensverursacher", "tika": "Assassine",
	"bruno": "Tank", "gus": "Artillerie", "lumi": "Kontrolleur", "kaz": "Scharfschütze",
	"marlo": "Kontrolleur", "sumi": "Schadensverursacher",
	"rivet": "Wandbrecher", "pogo": "Kontrolleur", "torque": "Unterstützer", "morrow": "Assassine", "klink": "Tank", "velvet": "Kontrolleur",
	"skiff": "Schadensverursacher", "mica": "Scharfschütze", "rumble": "Tank", "nori": "Assassine", "brine": "Kontrolleur", "astra": "Unterstützer",
	"tempus": "Kontrolleur", "echo": "Scharfschütze", "kronos": "Tank", "frost": "Kontrolleur", "prisma": "Unterstützer", "geode": "Tank",
	"vesper": "Assassine", "joker": "Schadensverursacher", "mull": "Kontrolleur",
	"nova": "Schadensverursacher", "orbit": "Unterstützer", "kosmo": "Tank",
	"mike": "Schadensverursacher", "nuss": "Artillerie", "bibo": "Tank"
}
var tut_seen = {}
var loadout = {}


func gadgets_of(id: String) -> Array:
	return BRAWLERS[id].get("gadgets", [])


func stars_of(id: String) -> Array:
	return BRAWLERS[id].get("stars", [])


func sel_g(id: String) -> int:
	var n = gadgets_of(id).size()
	return clampi(int(loadout.get(id, {}).get("g", 0)), 0, maxi(0, n - 1))


func sel_s(id: String) -> int:
	var n = stars_of(id).size()
	return clampi(int(loadout.get(id, {}).get("s", 0)), 0, maxi(0, n - 1))


func cycle_loadout(id: String, kind: String) -> void:
	var cur = loadout.get(id, {"g": 0, "s": 0}).duplicate()
	var n = gadgets_of(id).size() if kind == "g" else stars_of(id).size()
	if n > 0:
		cur[kind] = (int(cur.get(kind, 0)) + 1) % n
	loadout[id] = cur
	save_data()
var event = {}
var favorites = []
var mastery = {}
var skins_owned = {}
var skin_sel = {}


# ---- Skins (nur Optik) ----
func skin_owned(bid: String, sid: String) -> bool:
	return sid == "basis" or (skins_owned.has(bid) and skins_owned[bid].has(sid))


func skin_for(bid: String) -> Dictionary:
	var sid = String(skin_sel.get(bid, "basis"))
	if not skin_owned(bid, sid):
		sid = "basis"
	return Skins.get_skin(bid, sid)


# Gibt "" zurück, wenn freischaltbar, sonst den Grund
func skin_block_reason(bid: String, sid: String) -> String:
	var sk = Skins.get_skin(bid, sid)
	if skin_owned(bid, sid):
		return "Bereits freigeschaltet"
	if not is_owned(bid):
		return "Zuerst den Brawler freischalten"
	var matches = int(mastery.get(bid, 0))
	if matches < int(sk["need_matches"]):
		return "Noch %d Matches mit diesem Brawler" % (int(sk["need_matches"]) - matches)
	if coins < int(sk["cost"]):
		return "Es fehlen %d Münzen" % (int(sk["cost"]) - coins)
	return ""


func unlock_skin(bid: String, sid: String) -> bool:
	if skin_block_reason(bid, sid) != "":
		return false
	coins -= int(Skins.get_skin(bid, sid)["cost"])
	if not skins_owned.has(bid):
		skins_owned[bid] = []
	skins_owned[bid].append(sid)
	save_data()
	return true


func equip_skin(bid: String, sid: String) -> bool:
	if not skin_owned(bid, sid):
		return false
	skin_sel[bid] = sid
	save_data()
	return true

const ROLE_GLYPH = {"Tank": "shield", "Assassine": "shuriken", "Schadensverursacher": "dmg", "Scharfschütze": "target",
	"Artillerie": "bomb", "Unterstützer": "heart", "Kontrolleur": "swirl", "Wandbrecher": "brick"}


func trio_of(id: String) -> String:
	for k in TRIOS:
		if TRIOS[k]["members"].has(id):
			return k
	return ""


func role_of(id: String) -> String:
	if BRAWLERS.has(id) and BRAWLERS[id].has("role_type"):
		return String(BRAWLERS[id]["role_type"])
	return String(ROLE_OF.get(id, "Schadensverursacher"))


func toggle_fav(id: String) -> void:
	if favorites.has(id):
		favorites.erase(id)
	else:
		favorites.append(id)
	save_data()

var BRAWLERS = {
	"bolt": {
		"name": "Bolt", "role": "Allrounder", "rarity": "Start", "cost": 0, "min_level": 1, "ai": "all",
		"desc": "Zuverlässiger Alleskönner mit einem präzisen Blitzstrahl.",
		"hp": 3400.0, "speed": 5.4, "damage": 820.0, "count": 1, "spread": 0.0,
		"range": 11.5, "pspeed": 24.0, "psize": 0.32, "pierce": false, "reload": 1.25,
		"color": Color(0.27, 0.56, 0.96), "accent": Color(1.0, 0.82, 0.2), "proj_color": Color(0.4, 0.9, 1.0),
		"shape": "bolt", "recoil": 3.5, "sup": {"type": "overcharge", "name": "Überladung", "desc": "5 s lang springen deine Blitze auf einen zweiten Gegner über und machen 20% mehr Schaden.",
			"radius": 1.6, "dur": 5.0, "chain_r": 5.0, "dmg_mult": 1.2},
		"gadgets": [
			{"key": "sprint", "name": "Funkenlauf", "type": "haste", "dur": 3.0, "f": 0.4, "desc": "Du bist 3 s lang 40% schneller."},
			{"key": "storm", "name": "Blitzgewitter", "type": "storm", "n": 14, "dmg": 260.0, "desc": "Feuert 14 Blitze in zufällige Richtungen (je 260 Schaden)."}],
		"stars": [
			{"key": "hv", "name": "Hochspannung", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "akku", "name": "Blitzakku", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"rocko": {
		"name": "Rocko", "role": "Tank", "rarity": "Start", "cost": 0, "min_level": 1, "ai": "tank",
		"desc": "Zäher Steinriese, der auf kurze Distanz mit Splittern austeilt.",
		"hp": 4500.0, "speed": 4.3, "damage": 483.0, "count": 5, "spread": 34.0,
		"range": 7.0, "pspeed": 17.0, "psize": 0.28, "pierce": false, "reload": 1.55,
		"color": Color(0.64, 0.52, 0.42), "accent": Color(0.45, 0.78, 0.3), "proj_color": Color(0.85, 0.7, 0.45),
		"shape": "rock", "fx": {"aoe": {"r": 1.5, "mult": 0.5}, "far": -0.45}, "sup": {"type": "slam", "name": "Erdbeben", "desc": "Schlägt auf den Boden und schleudert Gegner weg.",
			"radius": 5.2, "dmg": 2000.0, "stun": 0.35},
		"gadgets": [
			{"key": "skin", "name": "Steinhaut", "type": "armorgad", "dur": 3.0, "reduce": 0.5, "desc": "3 s lang 50% weniger Schaden."},
			{"key": "bul", "name": "Felsenschutz", "type": "bulwark", "heal": 900.0, "dur": 2.5, "reduce": 0.4, "desc": "Heilt 900 Leben und schützt 2,5 s mit 40% weniger Schaden."}],
		"stars": [
			{"key": "heart", "name": "Felsenherz", "eff": "dr", "v": 0.1, "desc": "Du nimmst dauerhaft 10% weniger Schaden."},
			{"key": "quake", "name": "Bergbeben", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."}]
	},
	"mira": {
		"name": "Mira", "role": "Scharfschützin", "rarity": "Start", "cost": 0, "min_level": 1, "ai": "sniper",
		"desc": "Trifft aus großer Entfernung, braucht aber Abstand.",
		"hp": 2800.0, "speed": 4.9, "damage": 1062.5, "count": 1, "spread": 0.0,
		"range": 14.5, "pspeed": 15.0, "psize": 0.38, "pierce": true, "reload": 1.7,
		"color": Color(0.58, 0.32, 0.85), "accent": Color(1.0, 0.8, 0.25), "proj_color": Color(0.9, 0.5, 1.0),
		"shape": "star", "charge": 1.0, "charge_t": 1.1, "fx": {"far": 0.5}, "sup": {"type": "beam", "name": "Sternenstrahl", "desc": "Ein riesiger Strahl, der alle Gegner auf der Linie trifft.",
			"range": 22.0, "speed": 34.0, "psize": 0.7, "dmg": 2300.0},
		"gadgets": [
			{"key": "shoot", "name": "Sternschnuppe", "type": "backstep", "dist": 5.5, "desc": "Schleudert dich 5,5 Felder nach hinten."},
			{"key": "chill", "name": "Sternenfrost", "type": "chill", "radius": 5.0, "dur": 2.5, "amount": 0.6, "dmg": 300.0, "desc": "Gegner im Radius 5 verlieren 300 Leben und sind 2,5 s um 60% langsamer."}],
		"stars": [
			{"key": "sharp", "name": "Scharfer Blick", "eff": "dmg", "v": 0.1, "desc": "Deine Angriffe machen dauerhaft 10% mehr Schaden."},
			{"key": "watch", "name": "Nachtwache", "eff": "reload", "v": 0.12, "desc": "Du lädst 12% schneller nach."}]
	},
	"dorn": {
		"name": "Dorn", "role": "Nahkämpfer", "rarity": "Start", "cost": 0, "min_level": 1, "ai": "assassin",
		"desc": "Schnell, wendig und gefährlich, wenn er nah rankommt.",
		"hp": 3500.0, "speed": 5.7, "damage": 380.0, "count": 1, "spread": 0.0,
		"range": 8.5, "pspeed": 21.0, "psize": 0.24, "pierce": false, "reload": 0.9,
		"color": Color(0.3, 0.7, 0.34), "accent": Color(1.0, 0.45, 0.65), "proj_color": Color(1.0, 0.95, 0.75),
		"shape": "thorn", "fx": {"dot": [140.0, 2.0]}, "volley": 3, "volley_gap": 0.13, "sup": {"type": "thornaura", "name": "Dornenkranz", "desc": "4,5 s lang wachsen Dornen um dich: Gegner in der Nähe nehmen Schaden und werden langsamer. Du bist schneller.",
			"radius": 3.2, "dur": 4.5, "dps": 900.0, "slow": 0.35},
		"gadgets": [
			{"key": "leap", "name": "Dornensprung", "type": "fwddash", "dist": 4.5, "dmg": 700.0, "desc": "Stürmt 4,5 Felder nach vorn und verursacht 700 Schaden."},
			{"key": "sip", "name": "Blutdurst", "type": "siphon", "radius": 3.6, "dmg": 700.0, "leech": 0.7, "desc": "Verletzt Gegner im Radius 3,6 (700) und heilt dich um 70% des Schadens."}],
		"stars": [
			{"key": "spike", "name": "Stachelhaut", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."},
			{"key": "blood", "name": "Blutdorn", "eff": "leech", "v": 0.12, "desc": "Du heilst dich um 12% des verursachten Schadens."}]
	},
	"flare": {
		"name": "Flare", "role": "Mittlere Distanz", "rarity": "Selten", "cost": 400, "min_level": 2, "ai": "all",
		"desc": "Allrounderin mit Doppelschuss, gut auf mittlere Entfernung.",
		"hp": 3600.0, "speed": 5.1, "damage": 640.0, "count": 2, "spread": 9.0,
		"range": 10.5, "pspeed": 22.0, "psize": 0.30, "pierce": false, "reload": 1.35,
		"color": Color(0.95, 0.38, 0.16), "accent": Color(1.0, 0.65, 0.2), "proj_color": Color(1.0, 0.7, 0.4),
		"shape": "rocket", "recoil": 4.5, "fx": {"accel": 16.0, "aoe": {"r": 1.8, "mult": 0.5}, "zone": {"r": 1.5, "life": 2.5, "dps": 260.0}}, "sup": {"type": "cone", "name": "Feuerfächer", "desc": "Schleudert einen breiten Fächer aus neun Feuerbällen.",
			"n": 9, "angle": 70.0, "range": 9.0, "speed": 21.0, "psize": 0.28, "dmg": 380.0},
		"gadgets": [
			{"key": "wave", "name": "Glutwelle", "type": "blast", "radius": 3.4, "dmg": 600.0, "stun": 0.4, "desc": "Schlägt im Radius 3,4 zu: 600 Schaden, Rückstoß und 0,4 s Betäubung."},
			{"key": "od", "name": "Überdrehen", "type": "overdrive", "dur": 4.0, "f": 0.3, "desc": "4 s lang 30% schneller und sofort volle Munition."}],
		"stars": [
			{"key": "hot", "name": "Heißer Kopf", "eff": "lowhp", "v": 0.2, "desc": "Unter 50% Leben machst du 20% mehr Schaden."},
			{"key": "fuel", "name": "Zündstoff", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."}]
	},
	"brutus": {
		"name": "Brutus", "role": "Schwerer Tank", "rarity": "Selten", "cost": 400, "min_level": 3, "ai": "tank",
		"desc": "Panzerung ohne Ende, aber langsam und mit kurzer Reichweite.",
		"hp": 6200.0, "speed": 3.9, "damage": 520.0, "count": 3, "spread": 22.0,
		"range": 6.8, "pspeed": 16.0, "psize": 0.34, "pierce": false, "reload": 1.65,
		"color": Color(0.42, 0.5, 0.64), "accent": Color(1.0, 0.85, 0.2), "proj_color": Color(0.95, 0.92, 0.6),
		"shape": "gear", "fx": {"stun": 0.3}, "sup": {"type": "ram", "name": "Rammbock", "desc": "Rammt vorwärts, schiebt Gegner vor sich her, zerstört Kisten und betäubt kurz.",
			"range": 7.5, "speed": 20.0, "width": 2.6, "dmg": 1200.0, "stun": 0.5},
		"gadgets": [
			{"key": "plate", "name": "Panzerplatte", "type": "armorgad", "dur": 3.5, "reduce": 0.6, "desc": "3,5 s lang 60% weniger Schaden."},
			{"key": "bul", "name": "Eisenwall", "type": "bulwark", "heal": 700.0, "dur": 3.0, "reduce": 0.5, "desc": "Heilt 700 Leben und schützt 3 s mit 50% weniger Schaden."}],
		"stars": [
			{"key": "iron", "name": "Eisenfleisch", "eff": "dr", "v": 0.12, "desc": "Du nimmst dauerhaft 12% weniger Schaden."},
			{"key": "rush", "name": "Rausch", "eff": "killheal", "v": 0.25, "desc": "Besiegst du einen Gegner, heilst du 25% deines Lebens."}]
	},
	"vex": {
		"name": "Vex", "role": "Schneller Fernkämpfer", "rarity": "Episch", "cost": 900, "min_level": 5, "ai": "ranged",
		"desc": "Flink und tödlich auf Abstand, aber sehr zerbrechlich.",
		"hp": 2800.0, "speed": 5.5, "damage": 900.0, "count": 1, "spread": 0.0,
		"range": 13.2, "pspeed": 27.0, "psize": 0.25, "pierce": false, "reload": 1.55,
		"color": Color(0.38, 0.2, 0.6), "accent": Color(0.3, 0.95, 1.0), "proj_color": Color(0.65, 0.4, 1.0),
		"shape": "sickle", "fx": {"wobble": [1.3, 1.1]}, "ambush": 1.5, "sup": {"type": "strike", "name": "Dolchsprung", "desc": "Teleportiert dich durch Wände hinter den Gegner in Zielrichtung (max. 9 Felder), sticht zu und macht dich 2,5 s unsichtbar.",
			"range": 9.0, "radius": 1.8, "dmg": 1300.0, "cloak": 2.5},
		"gadgets": [
			{"key": "step", "name": "Schattenschritt", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."},
			{"key": "chill", "name": "Frostschatten", "type": "chill", "radius": 4.5, "dur": 2.0, "amount": 0.5, "dmg": 250.0, "desc": "Gegner im Radius 4,5 verlieren 250 Leben und sind 2 s um 50% langsamer."}],
		"stars": [
			{"key": "night", "name": "Nachtjäger", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "fingers", "name": "Flinke Finger", "eff": "reload", "v": 0.15, "desc": "Du lädst 15% schneller nach."}]
	},
	"moss": {
		"name": "Moss", "role": "Unterstützer", "rarity": "Episch", "cost": 900, "min_level": 6, "ai": "support",
		"desc": "Hält das Team am Leben und trifft mit drei Ranken.",
		"hp": 3900.0, "speed": 4.7, "damage": 460.0, "count": 3, "spread": 18.0,
		"range": 9.0, "pspeed": 19.0, "psize": 0.29, "pierce": false, "reload": 1.4,
		"color": Color(0.22, 0.62, 0.34), "accent": Color(0.3, 0.95, 0.8), "proj_color": Color(0.4, 0.9, 0.7),
		"shape": "bubble", "fx": {"wobble": [0.7, 1.4], "slow": [0.5, 1.3]}, "sup": {"type": "heal", "name": "Heilquelle", "desc": "Heilt dich und Teamkollegen im Kreis.",
			"radius": 5.0, "heal": 2600.0},
		"gadgets": [
			{"key": "bandage", "name": "Moosverband", "type": "hot", "heal": 1800.0, "desc": "Heilt dich 3 s lang um insgesamt 1800."},
			{"key": "sip", "name": "Wurzelsog", "type": "siphon", "radius": 4.0, "dmg": 500.0, "leech": 1.0, "desc": "Verletzt Gegner im Radius 4 (500) und heilt dich um den ganzen Schaden."}],
		"stars": [
			{"key": "thumb", "name": "Grüner Daumen", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."},
			{"key": "root", "name": "Wurzelkraft", "eff": "dr", "v": 0.1, "desc": "Du nimmst dauerhaft 10% weniger Schaden."}]
	},
	"riko": {
		"name": "Riko", "role": "Nahkämpfer", "rarity": "Mythisch", "cost": 1800, "min_level": 8, "ai": "assassin",
		"desc": "Winziger Sprinter mit Streuschuss, der sich auf Gegner stürzt.",
		"hp": 3300.0, "speed": 6.0, "damage": 380.0, "count": 4, "spread": 30.0,
		"range": 7.2, "pspeed": 20.0, "psize": 0.23, "pierce": true, "reload": 1.15,
		"color": Color(0.96, 0.96, 0.98), "accent": Color(0.9, 0.15, 0.2), "proj_color": Color(1.0, 0.35, 0.35),
		"shape": "blade", "bounce": 2, "sup": {"type": "vault", "name": "Hechtsprung", "desc": "Springt in gerader Linie über Wände und Gegner hinweg und trifft alle unter der Flugbahn.",
			"range": 9.0, "speed": 26.0, "width": 3.0, "dmg": 1700.0, "stun": 0.5},
		"gadgets": [
			{"key": "surge", "name": "Wasserschub", "type": "fwddash", "dist": 5.0, "dmg": 600.0, "desc": "Stürmt 5 Felder nach vorn und verursacht 600 Schaden."},
			{"key": "storm", "name": "Funkenregen", "type": "storm", "n": 12, "dmg": 300.0, "desc": "Feuert 12 Geschosse in zufällige Richtungen (je 300 Schaden)."}],
		"stars": [
			{"key": "slick", "name": "Glatte Haut", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."},
			{"key": "greed", "name": "Beutegier", "eff": "killheal", "v": 0.25, "desc": "Besiegst du einen Gegner, heilst du 25% deines Lebens."}]
	},
	"nyx": {
		"name": "Nyx", "role": "Präzisionsschützin", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "sniper",
		"desc": "Langsamer, durchschlagender Schuss. Jeder Treffer zählt.",
		"hp": 2500.0, "speed": 4.6, "damage": 1350.0, "count": 1, "spread": 0.0,
		"range": 15.0, "pspeed": 18.0, "psize": 0.36, "pierce": true, "reload": 1.9,
		"color": Color(0.12, 0.2, 0.5), "accent": Color(0.75, 0.82, 0.95), "proj_color": Color(0.6, 0.85, 1.0),
		"shape": "wave", "fx": {"wobble": [1.6, 0.8], "grow": 1.7, "knock": 2.0}, "sup": {"type": "bomb", "name": "Sternenfall", "desc": "Ruft nach kurzer Verzögerung einen Sternenschlag auf ein Zielgebiet herab.",
			"range": 12.0, "radius": 3.2, "delay": 0.7, "dmg": 3300.0},
		"gadgets": [
			{"key": "dust", "name": "Sternenstaub", "type": "pool", "radius": 2.4, "slow": 0.45, "life": 4.0, "desc": "Legt 4 s lang eine Pfütze (Radius 2,4), die Gegner um 45% verlangsamt."},
			{"key": "od", "name": "Nachtrausch", "type": "overdrive", "dur": 3.5, "f": 0.35, "desc": "3,5 s lang 35% schneller und sofort volle Munition."}],
		"stars": [
			{"key": "light", "name": "Sternenlicht", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."},
			{"key": "glass", "name": "Glasauge", "eff": "dmg", "v": 0.1, "desc": "Deine Angriffe machen dauerhaft 10% mehr Schaden."}]
	}	,
	"pip": {
		"name": "Pip", "role": "Schnellfeuer", "rarity": "Selten", "cost": 600, "min_level": 4, "ai": "ranged",
		"desc": "Winziger Pilz mit Sporenwerfer. Schießt schnell, hält aber wenig aus.",
		"hp": 3700.0, "speed": 5.3, "damage": 323.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 26.0, "psize": 0.22, "pierce": false, "reload": 0.55,
		"color": Color(0.9, 0.25, 0.3), "accent": Color(1.0, 0.93, 0.7), "proj_color": Color(1.0, 0.7, 0.75),
		"shape": "spore", "fx": {"wobble": [0.45, 3.2], "dot": [260.0, 3.0]}, "sup": {"type": "pull", "name": "Sporen-Strudel", "desc": "Wirft einen Strudel, der Gegner zur Mitte zieht und verletzt.",
			"range": 10.0, "radius": 3.0, "delay": 0.5, "dmg": 900.0},
		"gadgets": [
			{"key": "cloud", "name": "Sporenwolke", "type": "pool", "radius": 2.6, "slow": 0.4, "life": 5.0, "desc": "Legt 5 s lang eine Pfütze (Radius 2,6), die Gegner um 40% verlangsamt."},
			{"key": "ring", "name": "Pilzring", "type": "ring", "n": 8, "dmg": 350.0, "desc": "Feuert 8 Geschosse in alle Richtungen (je 350 Schaden)."}],
		"stars": [
			{"key": "ferment", "name": "Gärung", "eff": "leech", "v": 0.1, "desc": "Du heilst dich um 10% des verursachten Schadens."},
			{"key": "mold", "name": "Schimmelfell", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."}]
	},
	"tika": {
		"name": "Tika", "role": "Nahkampf-Jägerin", "rarity": "Episch", "cost": 900, "min_level": 7, "ai": "assassin",
		"desc": "Flinke Katze mit echten Krallenhieben im Nahkampf. Der Hieb trifft sofort, aber nur aus nächster Nähe.",
		"hp": 3600.0, "speed": 6.1, "damage": 860.0, "count": 3, "spread": 64.0, "melee": true, "melee_style": "rake",
		"range": 3.7, "pspeed": 19.0, "psize": 0.3, "pierce": false, "reload": 0.8,
		"color": Color(0.55, 0.85, 0.9), "accent": Color(1.0, 0.55, 0.7), "proj_color": Color(1.0, 0.95, 0.9),
		"shape": "claw", "sup": {"type": "leap", "name": "Beutesprung", "desc": "Springt über Wände zum Zielpunkt und landet mit Wucht. Der Landekreis wird vorher angezeigt.",
			"range": 8.0, "radius": 2.7, "speed": 26.0, "dmg": 1100.0, "stun": 0.4},
		"gadgets": [
			{"key": "stalk", "name": "Pirschsprung", "type": "fwddash", "dist": 5.0, "dmg": 650.0, "desc": "Stürmt 5 Felder nach vorn und verursacht 650 Schaden."},
			{"key": "fur", "name": "Tarnfell", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."}],
		"stars": [
			{"key": "cat", "name": "Raubkatze", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."},
			{"key": "frenzy", "name": "Blutrausch", "eff": "lowhp", "v": 0.2, "desc": "Unter 50% Leben machst du 20% mehr Schaden."}]
	},
	"bruno": {
		"name": "Bruno", "role": "Beschützer", "rarity": "Episch", "cost": 900, "min_level": 8, "ai": "tank",
		"desc": "Gemütlicher Bär mit Schild. Hält die Front und schützt das Team.",
		"hp": 4400.0, "speed": 4.6, "damage": 620.0, "count": 2, "spread": 12.0,
		"range": 8.5, "pspeed": 19.0, "psize": 0.3, "pierce": false, "reload": 1.45,
		"color": Color(0.58, 0.38, 0.24), "accent": Color(0.3, 0.8, 0.85), "proj_color": Color(0.5, 0.95, 1.0),
		"shape": "fist", "charge": 0.7, "charge_t": 0.8, "fx": {"knock": 4.0}, "sup": {"type": "shield", "name": "Schutzkuppel", "desc": "Du und Teamkollegen im Kreis nehmen kurz deutlich weniger Schaden.",
			"radius": 4.2, "dur": 4.0, "reduce": 0.55},
		"gadgets": [
			{"key": "guard", "name": "Wachhaltung", "type": "armorgad", "dur": 4.0, "reduce": 0.5, "desc": "4 s lang 50% weniger Schaden."},
			{"key": "shove", "name": "Schildstoß", "type": "push", "radius": 3.8, "desc": "Stößt alle Gegner im Radius 3,8 weg."}],
		"stars": [
			{"key": "firm", "name": "Standhaft", "eff": "dr", "v": 0.12, "desc": "Du nimmst dauerhaft 12% weniger Schaden."},
			{"key": "loyal", "name": "Treuer Beschützer", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."}]
	},
	"gus": {
		"name": "Gus", "role": "Kanonier", "rarity": "Mythisch", "cost": 1800, "min_level": 9, "ai": "ranged",
		"desc": "Alter Seebär mit riesiger Kanonenkugel. Langsam, aber jeder Treffer sitzt.",
		"hp": 3700.0, "speed": 4.8, "damage": 1100.0, "count": 1, "spread": 0.0,
		"range": 10.0, "pspeed": 12.0, "psize": 0.6, "pierce": false, "reload": 1.9,
		"color": Color(0.15, 0.5, 0.55), "accent": Color(1.0, 0.85, 0.3), "proj_color": Color(0.35, 0.38, 0.45),
		"shape": "cannon", "atk": "lob", "lob": {"kind": "charge", "r": 2.0, "life": 1.5, "fuse": 0.05, "dmg": 1100.0, "block_mult": 2.0, "max": 3}, "sup": {"type": "salvo", "name": "Breitseite", "desc": "Fünf Einschläge nacheinander in einer geraden Linie.",
			"n": 5, "spacing": 2.4, "start": 2.2, "radius": 1.9, "delay": 0.8, "step": 0.22, "dmg": 1000.0},
		"gadgets": [
			{"key": "barrel", "name": "Pulverfass", "type": "blast", "radius": 3.0, "dmg": 750.0, "stun": 0.3, "desc": "Schlägt im Radius 3 zu: 750 Schaden, Rückstoß und 0,3 s Betäubung."},
			{"key": "reload", "name": "Nachladen!", "type": "reload", "desc": "Lädt sofort alle Schüsse nach."}],
		"stars": [
			{"key": "powder", "name": "Schwarzpulver", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "sea", "name": "Seebär", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."}]
	},
	"lumi": {
		"name": "Lumi", "role": "Flatterer", "rarity": "Mythisch", "cost": 1800, "min_level": 11, "ai": "all",
		"desc": "Leuchtkäfer-Fee mit Doppelschuss. Springt als Lichtblitz aus Gefahr oder auf Beute.",
		"hp": 3300.0, "speed": 5.6, "damage": 640.0, "count": 2, "spread": 6.0,
		"range": 11.0, "pspeed": 22.0, "psize": 0.24, "pierce": false, "reload": 1.3,
		"color": Color(0.92, 0.93, 0.35), "accent": Color(1.0, 0.95, 0.5), "proj_color": Color(1.0, 1.0, 0.6),
		"shape": "firefly", "fx": {"homing": 2.4}, "sup": {"type": "swarm", "name": "Leuchtschwarm", "desc": "Vier Leuchtkäfer kreisen 4,5 s um dich und verletzen Gegner in der Nähe.",
			"radius": 2.3, "dur": 4.5, "tick": 0.45, "dmg": 200.0},
		"gadgets": [
			{"key": "swarm", "name": "Glühwürmchenschwarm", "type": "haste", "dur": 3.5, "f": 0.35, "desc": "Du bist 3,5 s lang 35% schneller."},
			{"key": "flash", "name": "Leuchtblitz", "type": "emp", "radius": 3.0, "dur": 0.8, "desc": "Betäubt alle Gegner im Radius 3 für 0,8 s."}],
		"stars": [
			{"key": "glow", "name": "Lichtschein", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."},
			{"key": "flutter", "name": "Flatterherz", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."}]
	},
	"marlo": {
		"name": "Marlo", "role": "Haken-Kontrolleur", "rarity": "Selten", "cost": 500, "min_level": 4, "ai": "ranged",
		"desc": "Hafenarbeiter mit Enterhaken. Zieht Gegner zu sich und bremst ganze Gruppen.",
		"hp": 4300.0, "speed": 5.1, "damage": 780.0, "count": 1, "spread": 0.0, "pull": 3.5,
		"range": 9.5, "pspeed": 18.0, "psize": 0.32, "pierce": false, "reload": 1.45,
		"color": Color(0.9, 0.62, 0.15), "accent": Color(0.2, 0.55, 0.85), "proj_color": Color(0.85, 0.85, 0.9),
		"shape": "hook", "sup": {"type": "fog", "name": "Nebelhorn", "desc": "Ein Hornsignal: Gegner im Kreis werden 3 s langsamer (45%) und sind sichtbar, auch im Busch.",
			"radius": 5.0, "dur": 3.0, "slow": 0.45, "dmg": 350.0},
		"gadgets": [
			{"key": "net", "name": "Seilnetz", "type": "traps", "n": 3, "dmg": 400.0, "desc": "Legt 3 Fallen um dich: 400 Schaden, kurze Betäubung und Verlangsamung."},
			{"key": "horn", "name": "Nebelhorn-Stoß", "type": "push", "radius": 4.0, "desc": "Stößt alle Gegner im Radius 4 weg."}],
		"stars": [
			{"key": "salt", "name": "Salzige Luft", "eff": "reload", "v": 0.15, "desc": "Du lädst 15% schneller nach."},
			{"key": "yarn", "name": "Seemannsgarn", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."}]
	},
	"sumi": {
		"name": "Sumi", "role": "Dreierschuss-Jägerin", "rarity": "Episch", "cost": 900, "min_level": 6, "ai": "ranged",
		"desc": "Flinke Schattenschützin mit engem Dreierschuss und plötzlichen Positionswechseln.",
		"hp": 2900.0, "speed": 5.8, "damage": 280.0, "count": 3, "spread": 10.0,
		"range": 9.5, "pspeed": 25.0, "psize": 0.2, "pierce": false, "reload": 1.25,
		"color": Color(0.22, 0.24, 0.32), "accent": Color(0.95, 0.25, 0.35), "proj_color": Color(1.0, 0.35, 0.45),
		"shape": "kunai", "volley": 3, "volley_gap": 0.09, "fx": {"reveal": 3.0}, "sup": {"type": "tele", "name": "Schattensprung", "desc": "Verschwindet und taucht durch Wände hindurch am Zielpunkt wieder auf (max. 8 Felder). Danach 2 s schneller.",
			"range": 8.0, "radius": 1.3, "boost": 2.0},
		"gadgets": [
			{"key": "veil", "name": "Schleier", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."},
			{"key": "stars", "name": "Wurfsterne", "type": "ring", "n": 8, "dmg": 380.0, "desc": "Feuert 8 Geschosse in alle Richtungen (je 380 Schaden)."}],
		"stars": [
			{"key": "blade", "name": "Stille Klinge", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "shade", "name": "Schattenlauf", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."}]
	},
	"rivet": {
		"name": "Rivet", "role": "Wandbrecher", "rarity": "Selten", "cost": 600, "min_level": 5, "ai": "tank",
		"desc": "Schrottplatz-Sprengmeister. Wirft Ladungen, die nach kurzer Zeit zünden und Kisten sprengen.",
		"hp": 4700.0, "speed": 4.9, "damage": 1000.0, "count": 1, "spread": 0.0,
		"range": 7.5, "pspeed": 16.0, "psize": 0.40, "pierce": false, "reload": 2.20,
		"color": Color(0.9, 0.5, 0.2), "accent": Color(1.0, 0.85, 0.2), "proj_color": Color(1.0, 0.45, 0.2),
		"atk": "lob", "shape": "hexnut", "lob": {"kind": "charge", "r": 2.6, "life": 4.0, "fuse": 1.0, "dmg": 1700.0, "block_mult": 4.0, "max": 2},
		"sup": {"type": "cover", "name": "Schrottdeckung", "desc": "Baut drei Schrottwände am Zielpunkt, die 6 s Schüsse blocken. Gegner können sie zerschießen.",
			"range": 7.0, "radius": 2.7, "life": 6.0, "hp": 2500.0},
		"gadgets": [
			{"key": "scrap", "name": "Schrottpanzer", "type": "armorgad", "dur": 3.0, "reduce": 0.5, "desc": "3 s lang 50% weniger Schaden."},
			{"key": "weld", "name": "Schweißfunken", "type": "blast", "radius": 3.0, "dmg": 650.0, "stun": 0.4, "desc": "Schlägt im Radius 3 zu: 650 Schaden, Rückstoß und 0,4 s Betäubung."}],
		"stars": [
			{"key": "steel", "name": "Hartstahl", "eff": "dr", "v": 0.1, "desc": "Du nimmst dauerhaft 10% weniger Schaden."},
			{"key": "shop", "name": "Werkstatt", "eff": "gcd", "v": 0.35, "desc": "Dein Gadget lädt 35% schneller (etwa 10 s statt 16 s)."}]
	},
	"pogo": {
		"name": "Pogo", "role": "Kontrolleur", "rarity": "Selten", "cost": 600, "min_level": 5, "ai": "ranged",
		"desc": "Federbeiniger Frosch. Legt Sprungfedern-Fallen, die Gegner stark bremsen.",
		"hp": 3700.0, "speed": 5.5, "damage": 600.0, "count": 1, "spread": 0.0,
		"range": 6.5, "pspeed": 16.0, "psize": 0.40, "pierce": false, "reload": 2.00,
		"color": Color(0.4, 0.85, 0.35), "accent": Color(1.0, 0.8, 0.2), "proj_color": Color(0.6, 1.0, 0.5),
		"atk": "lob", "shape": "coil", "lob": {"kind": "trap", "r": 1.7, "life": 9.0, "dmg": 700.0, "slow": 0.5, "slow_t": 2.5, "arm": 0.5, "max": 3},
		"sup": {"type": "pad", "name": "Sprungfeld", "desc": "Stellt ein Sprungfeld auf: Verbündete (und du) werden 7 Felder in Pfeilrichtung über Wände katapultiert.",
			"range": 7.0, "radius": 1.6, "life": 6.0, "dist": 7.0},
		"gadgets": [
			{"key": "spring", "name": "Sprungfeder", "type": "backstep", "dist": 6.0, "desc": "Schleudert dich 6 Felder nach hinten."},
			{"key": "field", "name": "Federfeld", "type": "pool", "radius": 2.6, "slow": 0.5, "life": 4.0, "desc": "Legt 4 s lang eine Pfütze (Radius 2,6), die Gegner um 50% verlangsamt."}],
		"stars": [
			{"key": "light", "name": "Federleicht", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."},
			{"key": "double", "name": "Doppelfeder", "eff": "gcd", "v": 0.35, "desc": "Dein Gadget lädt 35% schneller (etwa 10 s statt 16 s)."}]
	},
	"torque": {
		"name": "Torque", "role": "Unterstützer", "rarity": "Episch", "cost": 900, "min_level": 6, "ai": "support",
		"desc": "Kleiner Reparaturroboter. Seine Schraube verletzt Gegner und repariert Verbündete im Flug.",
		"hp": 3700.0, "speed": 5.2, "damage": 780.0, "count": 1, "spread": 0.0,
		"range": 9.0, "pspeed": 17.0, "psize": 0.35, "pierce": true, "reload": 1.30,
		"color": Color(0.6, 0.65, 0.75), "accent": Color(0.3, 0.9, 0.85), "proj_color": Color(0.85, 0.87, 0.95),
		"shape": "wrench", "fx": {"grow": 2.0}, "ally_fx": "heal",
		"sup": {"type": "silence", "name": "Störsender", "desc": "Zerstört gegnerische Fallen, Köder und Zonen im Kreis, verlangsamt und verletzt Gegner.",
			"radius": 5.5, "dmg": 300.0, "slow": 0.3, "slow_t": 2.0},
		"gadgets": [
			{"key": "repair", "name": "Notreparatur", "type": "hot", "heal": 1800.0, "desc": "Heilt dich 3 s lang um insgesamt 1800."},
			{"key": "pulse", "name": "Störimpuls", "type": "emp", "radius": 3.2, "dur": 0.9, "desc": "Betäubt alle Gegner im Radius 3,2 für 0,9 s."}],
		"stars": [
			{"key": "tune", "name": "Feinabstimmung", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."},
			{"key": "surge", "name": "Überspannung", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"morrow": {
		"name": "Morrow", "role": "Assassine", "rarity": "Episch", "cost": 1000, "min_level": 7, "ai": "assassin",
		"desc": "Maskierter Zauberer. Wirft Karten und tauscht mit einem Köder den Platz.",
		"hp": 3500.0, "speed": 5.9, "damage": 430.0, "count": 2, "spread": 18.0,
		"range": 6.5, "pspeed": 24.0, "psize": 0.28, "pierce": false, "reload": 1.10,
		"color": Color(0.5, 0.3, 0.75), "accent": Color(0.95, 0.85, 0.3), "proj_color": Color(1.0, 0.4, 0.4),
		"shape": "card", "volley": 2, "volley_gap": 0.1, "fx": {"chain": {"r": 4.5, "mult": 0.6}},
		"sup": {"type": "swap", "name": "Tausch", "desc": "Lässt einen Köder zurück und springt zum Zielpunkt (max. 7 Felder, nicht durch Wände).",
			"range": 7.0, "radius": 1.3, "life": 5.0, "hp": 1500.0},
		"gadgets": [
			{"key": "mist", "name": "Nebelschritt", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."},
			{"key": "whip", "name": "Kettenpeitsche", "type": "fwddash", "dist": 4.5, "dmg": 600.0, "desc": "Stürmt 4,5 Felder nach vorn und verursacht 600 Schaden."}],
		"stars": [
			{"key": "act", "name": "Letzter Akt", "eff": "lowhp", "v": 0.2, "desc": "Unter 50% Leben machst du 20% mehr Schaden."},
			{"key": "ghost", "name": "Gespensterhaut", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."}]
	},
	"klink": {
		"name": "Klink", "role": "Tank", "rarity": "Episch", "cost": 1000, "min_level": 7, "ai": "tank",
		"desc": "Fechter mit Rapier. Zwei schnelle Stiche, dann ein breiter Finisher mit Rückstoß.",
		"hp": 4200.0, "speed": 5.2, "damage": 700.0, "count": 1, "spread": 0.0,
		"range": 3.4, "pspeed": 19.0, "psize": 0.45, "pierce": false, "reload": 0.65,
		"color": Color(0.95, 0.95, 1.0), "accent": Color(0.9, 0.2, 0.3), "proj_color": Color(1.0, 1.0, 1.0),
		"atk": "combo", "melee_style": "thrust", "spread3": 100.0, "dmg3": 1.9,
		"sup": {"type": "parry", "name": "Parade", "desc": "1,3 s lang pariert der nächste Treffer: kein Schaden, dafür Gegenschlag mit Betäubung.",
			"dur": 1.3, "radius": 3.2, "dmg": 1200.0, "stun": 0.7},
		"gadgets": [
			{"key": "spin", "name": "Klingenwirbel", "type": "blast", "radius": 2.8, "dmg": 650.0, "stun": 0.3, "desc": "Schlägt im Radius 2,8 zu: 650 Schaden, Rückstoß und 0,3 s Betäubung."},
			{"key": "will", "name": "Eiserner Wille", "type": "armorgad", "dur": 3.0, "reduce": 0.5, "desc": "3 s lang 50% weniger Schaden."}],
		"stars": [
			{"key": "parry", "name": "Scharfer Parier", "eff": "dr", "v": 0.1, "desc": "Du nimmst dauerhaft 10% weniger Schaden."},
			{"key": "dance", "name": "Klingentanz", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."}]
	},
	"velvet": {
		"name": "Velvet", "role": "Kontrolleur", "rarity": "Mythisch", "cost": 1400, "min_level": 9, "ai": "ranged",
		"desc": "Zirkus-Tänzerin. Ihr Band hinterlässt eine Spur, in der Gegner sichtbar werden.",
		"hp": 3100.0, "speed": 5.4, "damage": 620.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 17.0, "psize": 0.30, "pierce": false, "reload": 1.30,
		"color": Color(0.95, 0.4, 0.65), "accent": Color(0.4, 0.2, 0.55), "proj_color": Color(1.0, 0.5, 0.75),
		"shape": "ribbon", "trail_zone": true,
		"sup": {"type": "line", "name": "Gefahrenlinie", "desc": "Zwei Markierungen werden durch eine Gefahrenlinie verbunden. Nach kurzer Warnung verletzt sie Gegner, die sie kreuzen.",
			"start": 1.5, "len": 9.0, "w": 1.3, "delay": 0.8, "life": 3.0, "dmg": 300.0},
		"gadgets": [
			{"key": "trap", "name": "Samtfalle", "type": "traps", "n": 3, "dmg": 450.0, "desc": "Legt 3 Fallen um dich: 450 Schaden, kurze Betäubung und Verlangsamung."},
			{"key": "creep", "name": "Schleichschritt", "type": "cloak", "dur": 2.0, "desc": "Du bist 2 s unsichtbar. Dein nächster Angriff enttarnt dich."}],
		"stars": [
			{"key": "paw", "name": "Weiche Pfote", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."},
			{"key": "cold", "name": "Kaltes Spiel", "eff": "gcd", "v": 0.35, "desc": "Dein Gadget lädt 35% schneller (etwa 10 s statt 16 s)."}]
	},
	"skiff": {
		"name": "Skiff", "role": "Schadensverursacher", "rarity": "Selten", "cost": 600, "min_level": 5, "ai": "ranged",
		"desc": "Luftschiff-Pilot. Sein Bumerang fliegt hinaus und auf versetzter Bahn zurück.",
		"hp": 3200.0, "speed": 5.7, "damage": 520.0, "count": 1, "spread": 0.0,
		"range": 8.5, "pspeed": 20.0, "psize": 0.34, "pierce": true, "reload": 1.20,
		"color": Color(0.35, 0.65, 0.9), "accent": Color(0.95, 0.85, 0.5), "proj_color": Color(1.0, 0.75, 0.3),
		"atk": "boom", "shape": "boomerang", "boom_lat": 1.6,
		"sup": {"type": "wind", "name": "Windkanal", "desc": "Ein Windkanal schiebt Gegner 4 s lang in Richtung und beschleunigt Verbündete.",
			"range": 8.0, "len": 9.0, "w": 3.4, "life": 4.0},
		"gadgets": [
			{"key": "tail", "name": "Rückenwind", "type": "haste", "dur": 3.0, "f": 0.4, "desc": "Du bist 3 s lang 40% schneller."},
			{"key": "gust", "name": "Windstoß", "type": "push", "radius": 4.0, "desc": "Stößt alle Gegner im Radius 4 weg."}],
		"stars": [
			{"key": "gale", "name": "Böenreiter", "eff": "reload", "v": 0.15, "desc": "Du lädst 15% schneller nach."},
			{"key": "eye", "name": "Sturmauge", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."}]
	},
	"mica": {
		"name": "Mica", "role": "Scharfschütze", "rarity": "Mythisch", "cost": 1400, "min_level": 9, "ai": "sniper",
		"desc": "Wolkenspäherin. Zielen lädt den Schuss auf, bremst sie aber.",
		"hp": 2900.0, "speed": 4.9, "damage": 800.0, "count": 1, "spread": 0.0,
		"range": 13.0, "pspeed": 40.0, "psize": 0.22, "pierce": false, "reload": 1.80,
		"color": Color(0.7, 0.75, 0.85), "accent": Color(1.0, 0.8, 0.3), "proj_color": Color(0.9, 0.95, 1.0),
		"shape": "lance", "charge": 1.5,
		"sup": {"type": "watch", "name": "Beobachtungspunkt", "desc": "Ein Beobachtungsposten deckt Gegner im Kreis auf und markiert sie (+25% Schaden) für 5 s.",
			"range": 9.0, "radius": 5.0, "life": 5.0},
		"gadgets": [
			{"key": "glass", "name": "Fernglasblick", "type": "mark", "radius": 7.0, "dur": 3.0, "desc": "Markiert alle Gegner im Radius 7 für 3 s: sie nehmen 25% mehr Schaden."},
			{"key": "move", "name": "Standortwechsel", "type": "backstep", "dist": 5.0, "desc": "Schleudert dich 5 Felder nach hinten."}],
		"stars": [
			{"key": "stand", "name": "Fester Stand", "eff": "dmg", "v": 0.1, "desc": "Deine Angriffe machen dauerhaft 10% mehr Schaden."},
			{"key": "patience", "name": "Geduld", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"rumble": {
		"name": "Rumble", "role": "Tank", "rarity": "Mythisch", "cost": 1400, "min_level": 9, "ai": "tank",
		"desc": "Wolkenbahn-Kegler. Seine schwere Kugel prallt zweimal an Wänden ab.",
		"hp": 5200.0, "speed": 4.4, "damage": 900.0, "count": 1, "spread": 0.0,
		"range": 8.5, "pspeed": 13.0, "psize": 0.55, "pierce": false, "reload": 1.70,
		"color": Color(0.85, 0.45, 0.3), "accent": Color(0.95, 0.9, 0.5), "proj_color": Color(0.9, 0.35, 0.3),
		"shape": "drum", "bounce": 2,
		"sup": {"type": "split", "name": "Zerplatzen", "desc": "Die Kugel zerplatzt in 5 kleine, abprallende Kugeln.",
			"n": 5, "angle": 90.0, "range": 8.0, "speed": 16.0, "psize": 0.3, "dmg": 420.0, "bounce": 1},
		"gadgets": [
			{"key": "drum", "name": "Trommelwirbel", "type": "emp", "radius": 3.4, "dur": 0.8, "desc": "Betäubt alle Gegner im Radius 3,4 für 0,8 s."},
			{"key": "hide", "name": "Dickes Fell", "type": "armorgad", "dur": 3.0, "reduce": 0.5, "desc": "3 s lang 50% weniger Schaden."}],
		"stars": [
			{"key": "bass", "name": "Dröhnender Bass", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."},
			{"key": "wild", "name": "Wüster Kerl", "eff": "killheal", "v": 0.25, "desc": "Besiegst du einen Gegner, heilst du 25% deines Lebens."}]
	},
	"nori": {
		"name": "Nori", "role": "Assassine", "rarity": "Selten", "cost": 600, "min_level": 5, "ai": "assassin",
		"desc": "Krabbe der Tiefsee. Ihre Schere trifft sofort, aber nur ganz nah.",
		"hp": 4200.0, "speed": 5.9, "damage": 1100.0, "count": 1, "spread": 0.0,
		"range": 3.2, "pspeed": 19.0, "psize": 0.55, "pierce": false, "reload": 0.85,
		"color": Color(0.95, 0.35, 0.3), "accent": Color(1.0, 0.85, 0.6), "proj_color": Color(1.0, 0.7, 0.6),
		"melee": true, "melee_style": "snap",
		"sup": {"type": "jet", "name": "Wasserstrahl", "desc": "Ein Wasserstrahl schleudert Gegner 9 Felder zurück (nicht durch Wände).",
			"range": 9.0, "w": 2.4, "dmg": 600.0, "push": 9.0},
		"gadgets": [
			{"key": "current", "name": "Strömungssprung", "type": "fwddash", "dist": 5.0, "dmg": 650.0, "desc": "Stürmt 5 Felder nach vorn und verursacht 650 Schaden."},
			{"key": "deep", "name": "Tiefenflucht", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."}],
		"stars": [
			{"key": "pull", "name": "Sog der Tiefe", "eff": "leech", "v": 0.12, "desc": "Du heilst dich um 12% des verursachten Schadens."},
			{"key": "river", "name": "Flussläuferin", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."}]
	},
	"brine": {
		"name": "Brine", "role": "Kontrolleur", "rarity": "Episch", "cost": 900, "min_level": 6, "ai": "ranged",
		"desc": "Muschel-Einsiedler. Seine Muschelfallen halten Gegner kurz fest.",
		"hp": 3400.0, "speed": 5.0, "damage": 450.0, "count": 1, "spread": 0.0,
		"range": 6.5, "pspeed": 16.0, "psize": 0.40, "pierce": false, "reload": 2.00,
		"color": Color(0.95, 0.7, 0.75), "accent": Color(0.35, 0.6, 0.8), "proj_color": Color(0.95, 0.8, 0.85),
		"atk": "lob", "shape": "urchin", "lob": {"kind": "shell", "r": 1.6, "life": 10.0, "dmg": 700.0, "root": 1.5, "arm": 0.5, "max": 3},
		"sup": {"type": "relocate", "name": "Gezeitenruf", "desc": "Versetzt alle deine Fallen zum Zielpunkt und schärft sie neu.",
			"range": 9.0, "radius": 2.5},
		"gadgets": [
			{"key": "urchin", "name": "Seeigelfeld", "type": "traps", "n": 3, "dmg": 500.0, "desc": "Legt 3 Fallen um dich: 500 Schaden, kurze Betäubung und Verlangsamung."},
			{"key": "whirl", "name": "Strudel", "type": "pool", "radius": 2.6, "slow": 0.5, "life": 4.0, "desc": "Legt 4 s lang eine Pfütze (Radius 2,6), die Gegner um 50% verlangsamt."}],
		"stars": [
			{"key": "saltw", "name": "Salzwasser", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "abyss", "name": "Tiefsee", "eff": "dr", "v": 0.08, "desc": "Du nimmst dauerhaft 8% weniger Schaden."}]
	},
	"astra": {
		"name": "Astra", "role": "Unterstützer", "rarity": "Mythisch", "cost": 1400, "min_level": 9, "ai": "support",
		"desc": "Sternenmagierin. Ihr Stern verletzt Gegner und markiert Verbündete für Bonusschaden.",
		"hp": 3000.0, "speed": 5.3, "damage": 650.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 22.0, "psize": 0.30, "pierce": false, "reload": 1.20,
		"color": Color(0.25, 0.3, 0.6), "accent": Color(1.0, 0.85, 0.3), "proj_color": Color(1.0, 0.9, 0.4),
		"shape": "comet", "fx": {"accel": 12.0, "aoe": {"r": 1.6, "mult": 0.45}}, "ally_fx": "mark",
		"sup": {"type": "linkally", "name": "Sternenband", "desc": "Verbindet dich mit einem Verbündeten in der Nähe: 5 s lang wird Schaden geteilt. Ohne Verbündeten: kleiner Schutz.",
			"radius": 9.0, "dur": 5.0},
		"gadgets": [
			{"key": "heal", "name": "Sternenheilung", "type": "healpulse", "radius": 4.5, "heal": 1400.0, "desc": "Heilt dich und Verbündete im Radius 4,5 um je 1400."},
			{"key": "ward", "name": "Sternenschutz", "type": "armorgad", "dur": 3.0, "reduce": 0.4, "desc": "3 s lang 40% weniger Schaden."}],
		"stars": [
			{"key": "dust", "name": "Sternenstaub", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."},
			{"key": "shine", "name": "Leuchtkraft", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"kaz": {
		"name": "Kaz", "role": "Armbrust-Jäger", "rarity": "Legendär", "cost": 3000, "min_level": 12, "ai": "sniper",
		"desc": "Samurai mit Armbrust. Der Bolzen durchschlägt alles auf seinem Weg.",
		"hp": 3200.0, "speed": 5.0, "damage": 980.0, "count": 1, "spread": 0.0,
		"range": 13.0, "pspeed": 25.0, "psize": 0.28, "pierce": true, "reload": 1.5,
		"color": Color(0.88, 0.3, 0.6), "accent": Color(1.0, 0.95, 0.75), "proj_color": Color(1.0, 0.85, 0.5),
		"shape": "arrow", "charge": 0.8, "charge_t": 0.9, "fx": {"mark": 2.5}, "sup": {"type": "focus", "name": "Fokus", "desc": "5 s lang größere Reichweite, mehr Schaden und schnelleres Nachladen.",
			"dur": 5.0, "range_mult": 1.3, "dmg_mult": 1.3},
		"gadgets": [
			{"key": "mark", "name": "Zielmarkierung", "type": "mark", "radius": 7.0, "dur": 3.0, "desc": "Markiert alle Gegner im Radius 7 für 3 s: sie nehmen 25% mehr Schaden."},
			{"key": "leap", "name": "Samurai-Sprung", "type": "backstep", "dist": 6.0, "desc": "Schleudert dich 6 Felder nach hinten."}],
		"stars": [
			{"key": "breath", "name": "Ruhiger Atem", "eff": "dmg", "v": 0.1, "desc": "Deine Angriffe machen dauerhaft 10% mehr Schaden."},
			{"key": "draw", "name": "Schneller Spanner", "eff": "reload", "v": 0.15, "desc": "Du lädst 15% schneller nach."}]
	},
	"tempus": {
		"name": "Tempus", "role": "Zeitbremser", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "ranged",
		"desc": "Sanduhr-Wächter. Seine Sandkörner bremsen Gegner. Seine Zeitblase verlangsamt Gegner und ihre Schüsse.",
		"hp": 3200.0, "speed": 5.2, "damage": 600.0, "count": 1, "spread": 0.0,
		"range": 10.0, "pspeed": 18.0, "psize": 0.34, "pierce": false, "reload": 1.3,
		"color": Color(0.92, 0.75, 0.3), "accent": Color(0.3, 0.75, 0.8), "proj_color": Color(1.0, 0.88, 0.45),
		"shape": "sand", "fx": {"slow": [0.3, 1.5]}, "design": "float",
		"sup": {"type": "timebubble", "name": "Zeitblase", "desc": "Eine Blase, in der Gegner 70% langsamer sind und gegnerische Schüsse fast stehen bleiben. Verbündete sind nicht betroffen.",
			"range": 9.0, "radius": 3.6, "life": 4.5, "slow": 0.7, "pslow": 0.65},
		"gadgets": [
			{"key": "rift", "name": "Zeitriss", "type": "pool", "radius": 2.8, "slow": 0.55, "life": 4.0, "desc": "Legt 4 s lang eine Pfütze (Radius 2,8), die Gegner um 55% verlangsamt."},
			{"key": "second", "name": "Sekundensprung", "type": "backstep", "dist": 5.5, "desc": "Schleudert dich 5,5 Felder nach hinten."}],
		"stars": [
			{"key": "gain", "name": "Zeitgewinn", "eff": "gcd", "v": 0.35, "desc": "Dein Gadget lädt 35% schneller (etwa 10 s statt 16 s)."},
			{"key": "defer", "name": "Gestundete Zeit", "eff": "reload", "v": 0.12, "desc": "Du lädst 12% schneller nach."}]
	},
	"echo": {
		"name": "Echo", "role": "Doppelschütze", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "ranged",
		"desc": "Geist aus der Zeitschleife. Jeder Schuss kommt 0,8 s später als Echo noch einmal. Das Nachbild schießt mit.",
		"hp": 2900.0, "speed": 5.2, "damage": 700.0, "count": 1, "spread": 0.0,
		"range": 11.0, "pspeed": 22.0, "psize": 0.30, "pierce": false, "reload": 1.5,
		"color": Color(0.55, 0.85, 0.8), "accent": Color(1.0, 0.9, 0.5), "proj_color": Color(0.6, 1.0, 0.9),
		"shape": "echo", "echo": {"delay": 0.8, "mult": 0.7}, "design": "float",
		"sup": {"type": "clone", "name": "Nachbild", "desc": "Ein Nachbild erscheint vor dir. 6 s lang feuert es jeden deiner Schüsse mit. Gegner können es zerstören.",
			"radius": 1.6, "dur": 6.0, "hp": 1600.0},
		"gadgets": [
			{"key": "ring", "name": "Widerhall", "type": "ring", "n": 8, "dmg": 380.0, "desc": "Feuert 8 Geschosse in alle Richtungen (je 380 Schaden)."},
			{"key": "reso", "name": "Resonanz", "type": "supercharge", "amount": 30.0, "desc": "Lädt deinen Super um 30% auf."}],
		"stars": [
			{"key": "after", "name": "Nachhall", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "hall", "name": "Hall", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"kronos": {
		"name": "Kronos", "role": "Zeitstopper", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "tank",
		"desc": "Riesige Standuhr. Sein Zeiger durchbohrt Gegner und zieht sie heran. Mit Zeitstopp friert er alle ein.",
		"hp": 4700.0, "speed": 4.2, "damage": 520.0, "count": 1, "spread": 0.0,
		"range": 6.5, "pspeed": 14.0, "psize": 0.40, "pierce": true, "reload": 1.5,
		"color": Color(0.5, 0.4, 0.3), "accent": Color(0.95, 0.8, 0.3), "proj_color": Color(1.0, 0.85, 0.35),
		"shape": "clockhand", "fx": {"accel": -7.0, "pullin": 2.5}, "design": "float",
		"sup": {"type": "stop", "name": "Zeitstopp", "desc": "Friert alle Gegner im Kreis 1,6 s ein. Schaden in dieser Zeit wird gespeichert und danach mit +30% auf einmal verteilt.",
			"radius": 5.0, "dur": 1.6},
		"gadgets": [
			{"key": "plate", "name": "Zeitpanzer", "type": "armorgad", "dur": 3.5, "reduce": 0.55, "desc": "3,5 s lang 55% weniger Schaden."},
			{"key": "wave", "name": "Zeitwelle", "type": "push", "radius": 4.0, "desc": "Stößt alle Gegner im Radius 4 weg."}],
		"stars": [
			{"key": "old", "name": "Uralt", "eff": "dr", "v": 0.12, "desc": "Du nimmst dauerhaft 12% weniger Schaden."},
			{"key": "eternal", "name": "Ewigkeit", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."}]
	},
	"frost": {
		"name": "Frost", "role": "Eismagier", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "ranged",
		"desc": "Kristall-Eiself. Jeder Treffer gibt Frost. Beim dritten Frost-Treffer friert der Gegner ein.",
		"hp": 3000.0, "speed": 5.0, "damage": 520.0, "count": 1, "spread": 0.0,
		"range": 10.5, "pspeed": 20.0, "psize": 0.28, "pierce": false, "reload": 1.1,
		"color": Color(0.7, 0.9, 1.0), "accent": Color(0.3, 0.5, 0.9), "proj_color": Color(0.7, 0.95, 1.0),
		"shape": "icicle", "fx": {"chill": 1}, "design": "float",
		"sup": {"type": "frostnova", "name": "Frostnova", "desc": "Eine Eiswelle um dich: verletzt Gegner und gibt jedem 2 Frost. Der nächste Treffer friert sie ein.",
			"radius": 5.0, "dmg": 700.0, "stacks": 2},
		"gadgets": [
			{"key": "ice", "name": "Eisfläche", "type": "pool", "radius": 2.8, "slow": 0.55, "life": 5.0, "desc": "Legt 5 s lang eine Pfütze (Radius 2,8), die Gegner um 55% verlangsamt."},
			{"key": "ring", "name": "Frostring", "type": "emp", "radius": 3.0, "dur": 0.8, "desc": "Betäubt alle Gegner im Radius 3 für 0,8 s."}],
		"stars": [
			{"key": "cold", "name": "Eiskalt", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "burn", "name": "Gefrierbrand", "eff": "gcd", "v": 0.35, "desc": "Dein Gadget lädt 35% schneller (etwa 10 s statt 16 s)."}]
	},
	"prisma": {
		"name": "Prisma", "role": "Lichtbrecherin", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "support",
		"desc": "Lebendes Prisma. Ihr Lichtstrahl durchdringt Gegner, prallt einmal ab und heilt Verbündete. Portale verbinden zwei Orte.",
		"hp": 3100.0, "speed": 5.2, "damage": 600.0, "count": 1, "spread": 0.0,
		"range": 9.0, "pspeed": 24.0, "psize": 0.30, "pierce": true, "reload": 1.3, "bounce": 2,
		"color": Color(0.85, 0.7, 1.0), "accent": Color(0.4, 0.95, 0.9), "proj_color": Color(0.75, 0.9, 1.0),
		"shape": "prism", "ally_fx": "heal", "design": "float",
		"sup": {"type": "portal", "name": "Portal-Paar", "desc": "Setzt ein Portal an deine Position und eines am Zielpunkt. 7 s lang werden alle, die eintreten (auch Gegner), zum anderen Portal gebracht.",
			"range": 10.0, "radius": 1.3, "life": 7.0},
		"gadgets": [
			{"key": "arc", "name": "Lichtbogen", "type": "healpulse", "radius": 4.0, "heal": 1300.0, "desc": "Heilt dich und Verbündete im Radius 4 um je 1300."},
			{"key": "blind", "name": "Blendung", "type": "emp", "radius": 3.2, "dur": 0.9, "desc": "Betäubt alle Gegner im Radius 3,2 für 0,9 s."}],
		"stars": [
			{"key": "refract", "name": "Brechung", "eff": "gadpow", "v": 0.4, "desc": "Dein Gadget wirkt 40% stärker (Schaden, Heilung, Dauer)."},
			{"key": "rainbow", "name": "Regenbogen", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."}]
	},
	"geode": {
		"name": "Geode", "role": "Panzerwächter", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "tank",
		"desc": "Lebender Kristallfels. Jeder Treffer, den er einsteckt, härtet den Panzer (bis -30% Schaden). Bersten gibt den eingesteckten Schaden zurück.",
		"hp": 4800.0, "speed": 4.1, "damage": 560.0, "count": 1, "spread": 30.0,
		"range": 3.8, "pspeed": 20.0, "psize": 0.3, "pierce": false, "reload": 1.1, "melee": true, "melee_style": "quake",
		"color": Color(0.45, 0.65, 0.85), "accent": Color(0.9, 0.5, 0.95), "proj_color": Color(0.7, 0.9, 1.0),
		"shape": "shard", "passive": "armor", "fx": {"knock": 2.0}, "design": "float",
		"sup": {"type": "burst", "name": "Bersten", "desc": "Der Panzer birst und gibt 90% des zuletzt eingesteckten Schadens an alle Gegner im Kreis zurück (mindestens 700, höchstens 3500).",
			"radius": 4.8, "min": 700.0, "cap": 3500.0, "stun": 0.4},
		"gadgets": [
			{"key": "crystal", "name": "Kristallpanzer", "type": "armorgad", "dur": 4.0, "reduce": 0.55, "desc": "4 s lang 55% weniger Schaden."},
			{"key": "splint", "name": "Splitterbruch", "type": "ring", "n": 10, "dmg": 400.0, "desc": "Feuert 10 Geschosse in alle Richtungen (je 400 Schaden)."}],
		"stars": [
			{"key": "rock", "name": "Felsklotz", "eff": "dr", "v": 0.12, "desc": "Du nimmst dauerhaft 12% weniger Schaden."},
			{"key": "press", "name": "Druck", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."}]
	},
	"vesper": {
		"name": "Vesper", "role": "Blutjägerin", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "assassin",
		"desc": "Fledermaus-Dame. Ihre Biss-Fledermäuse heilen sie um 25% des Schadens. Im Blutmond sogar um 70%.",
		"hp": 3100.0, "speed": 5.6, "damage": 300.0, "count": 1, "spread": 0.0,
		"range": 8.0, "pspeed": 22.0, "psize": 0.30, "pierce": false, "reload": 0.95, "leech": 0.25,
		"color": Color(0.35, 0.15, 0.4), "accent": Color(1.0, 0.25, 0.4), "proj_color": Color(0.95, 0.3, 0.45),
		"shape": "bat", "volley": 2, "volley_gap": 0.11, "fx": {"wobble": [1.0, 2.6]}, "design": "float",
		"sup": {"type": "bloodmoon", "name": "Blutmond", "desc": "5 s lang heilt jeder Treffer dich um 70% des Schadens. Du bist dabei schneller.",
			"radius": 1.8, "dur": 5.0, "leech": 0.7},
		"gadgets": [
			{"key": "leap", "name": "Blutsprung", "type": "fwddash", "dist": 5.0, "dmg": 700.0, "desc": "Stürmt 5 Felder nach vorn und verursacht 700 Schaden."},
			{"key": "bat", "name": "Fledermausform", "type": "cloak", "dur": 2.5, "desc": "Du bist 2,5 s unsichtbar. Dein nächster Angriff enttarnt dich."}],
		"stars": [
			{"key": "thirst", "name": "Durst", "eff": "leech", "v": 0.15, "desc": "Du heilst dich um 15% des verursachten Schadens."},
			{"key": "bloom", "name": "Nachtblüte", "eff": "killheal", "v": 0.25, "desc": "Besiegst du einen Gegner, heilst du 25% deines Lebens."}]
	},
	"joker": {
		"name": "Joker", "role": "Glücksspieler", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "all",
		"desc": "Spieler mit Würfeln. Jeder Schuss macht zufällig 40% bis 200% Schaden. Der Super-Würfel entscheidet über Glück oder Pech.",
		"hp": 3300.0, "speed": 5.3, "damage": 640.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 21.0, "psize": 0.32, "pierce": false, "reload": 1.15,
		"color": Color(0.75, 0.2, 0.3), "accent": Color(1.0, 0.85, 0.3), "proj_color": Color(1.0, 0.9, 0.4),
		"shape": "die", "bounce": 1, "gamble": {"lo": 0.4, "hi": 2.0}, "design": "float",
		"sup": {"type": "dice", "name": "Würfelwurf", "desc": "Würfelt 1 bis 6: 1 Pech (-500 Leben), 2 Funken, 3 Tempo, 4 Schild, 5 Salve in alle Richtungen, 6 Jackpot (heilt und sprengt).",
			"radius": 1.8, "dmg": 900.0},
		"gadgets": [
			{"key": "luck", "name": "Glückssprung", "type": "haste", "dur": 3.0, "f": 0.4, "desc": "Du bist 3 s lang 40% schneller."},
			{"key": "cheat", "name": "Falschspiel", "type": "traps", "n": 3, "dmg": 500.0, "desc": "Legt 3 Fallen um dich: 500 Schaden, kurze Betäubung und Verlangsamung."}],
		"stars": [
			{"key": "double", "name": "Doppelt oder nichts", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "ace", "name": "Ass im Ärmel", "eff": "charge", "v": 0.35, "desc": "Dein Super lädt 35% schneller auf."}]
	},
	"mull": {
		"name": "Mull", "role": "Untergrund-Jäger", "rarity": "Mythisch", "cost": 1800, "min_level": 10, "ai": "assassin",
		"desc": "Maulwurf-Händler. Seine Bohrer bleiben stecken und explodieren nach 1 s. Im Untergrund ist er unverwundbar und gräbt sich durch Wände.",
		"hp": 3500.0, "speed": 5.3, "damage": 420.0, "count": 1, "spread": 0.0,
		"range": 8.0, "pspeed": 19.0, "psize": 0.34, "pierce": false, "reload": 1.4,
		"color": Color(0.55, 0.4, 0.3), "accent": Color(1.0, 0.65, 0.25), "proj_color": Color(1.0, 0.7, 0.3),
		"shape": "drill", "fx": {"accel": 10.0, "stick": {"delay": 1.0, "mult": 1.0, "r": 1.6}}, "design": "float",
		"sup": {"type": "burrow", "name": "Untergrund", "desc": "2,5 s lang gräbst du dich unverwundbar und unsichtbar durch Wände. Beim Auftauchen gibt es einen Schlag.",
			"radius": 2.6, "dur": 2.5, "dmg": 1000.0, "stun": 0.5},
		"gadgets": [
			{"key": "hill", "name": "Maulwurfshügel", "type": "traps", "n": 3, "dmg": 500.0, "desc": "Legt 3 Fallen um dich: 500 Schaden, kurze Betäubung und Verlangsamung."},
			{"key": "shock", "name": "Erdstoß", "type": "blast", "radius": 3.0, "dmg": 600.0, "stun": 0.4, "desc": "Schlägt im Radius 3 zu: 600 Schaden, Rückstoß und 0,4 s Betäubung."}],
		"stars": [
			{"key": "claws", "name": "Scharfe Krallen", "eff": "dmg", "v": 0.08, "desc": "Deine Angriffe machen dauerhaft 8% mehr Schaden."},
			{"key": "tunnel", "name": "Dunkle Gänge", "eff": "speed", "v": 0.08, "desc": "Du bist dauerhaft 8% schneller."}]
	},
	"nova": {
		"name": "Nova", "role": "Düsenjäger", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "ranged",
		"desc": "Astronautin mit Düsenrucksack. Ihre Plasmakugel zerplatzt in drei Splitter. Mit dem Jetpack fliegt sie über Wände und schießt weiter.",
		"hp": 3000.0, "speed": 5.4, "damage": 620.0, "count": 1, "spread": 0.0,
		"range": 10.0, "pspeed": 19.0, "psize": 0.36, "pierce": false, "reload": 1.2,
		"color": Color(0.95, 0.95, 1.0), "accent": Color(1.0, 0.55, 0.15), "proj_color": Color(1.0, 0.6, 0.25),
		"shape": "plasma", "recoil": 3.0, "fx": {"split": {"mult": 0.35}},
		"sup": {"type": "jetpack", "name": "Jetpack", "desc": "3,5 s lang fliegst du schneller über Wände und kannst dabei weiter schießen.",
			"radius": 1.6, "dur": 3.5},
		"gadgets": [
			{"key": "backstep", "name": "Raketenstoß", "type": "backstep", "desc": "Schleudert dich 5 Felder nach hinten."},
			{"key": "ring", "name": "Sternensplitter", "type": "ring", "dmg": 450.0, "desc": "Feuert 8 Splitter in alle Richtungen."}],
		"stars": [
			{"key": "hotcore", "name": "Heißer Kern", "desc": "Splitter machen 50% statt 35% Schaden."},
			{"key": "tank", "name": "Reservetank", "desc": "Jetpack hält 1,5 s länger und heilt 800 bei der Landung."}]
	},
	"orbit": {
		"name": "Orbit", "role": "Satelliten-Medic", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "support",
		"desc": "Roboterin mit Satelliten. Ihre Ionenpulse heilen den Verbündeten mit den wenigsten Leben. Satelliten fangen Treffer ab.",
		"hp": 3100.0, "speed": 5.3, "damage": 560.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 21.0, "psize": 0.32, "pierce": false, "reload": 1.2,
		"color": Color(0.35, 0.8, 0.8), "accent": Color(1.0, 0.85, 0.3), "proj_color": Color(0.5, 1.0, 0.95),
		"shape": "pulse", "fx": {"wobble": [0.9, 2.2], "siphon": 0.5},
		"sup": {"type": "satshield", "name": "Satellitenschild", "desc": "3 Satelliten kreisen 8 s um dich. Jeder fängt einen Treffer komplett ab.",
			"radius": 1.6, "dur": 8.0, "sats": 3},
		"gadgets": [
			{"key": "drone", "name": "Reparaturdrohne", "type": "hot", "heal": 1800.0, "desc": "Heilt dich 3 s lang um insgesamt 1800."},
			{"key": "emp", "name": "Satellitenblitz", "type": "emp", "desc": "Betäubt alle Gegner im Radius 3,2 für 0,9 s."}],
		"stars": [
			{"key": "fourth", "name": "Vierter Satellit", "desc": "Der Schild hat 4 statt 3 Satelliten."},
			{"key": "feedback", "name": "Rückkopplung", "desc": "Jeder abgefangene Treffer heilt dich um 350."}]
	},
	"kosmo": {
		"name": "Kosmo", "role": "Schwerkraft-Titan", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "tank",
		"desc": "Außerirdischer Fels-Titan. Seine Asteroiden sind langsam, riesig und stoßen zurück. Die Schwerkraft-Umkehr hebt Gegner in die Luft.",
		"hp": 4900.0, "speed": 4.1, "damage": 850.0, "count": 1, "spread": 0.0,
		"range": 8.5, "pspeed": 11.0, "psize": 0.7, "pierce": true, "reload": 1.9,
		"color": Color(0.55, 0.4, 0.75), "accent": Color(0.4, 1.0, 0.8), "proj_color": Color(0.7, 0.6, 0.85),
		"shape": "asteroid", "charge": 1.2, "charge_t": 1.4, "fx": {"knock": 3.0},
		"sup": {"type": "gravity", "name": "Schwerkraft-Umkehr", "desc": "Hebt alle Gegner im Kreis 1,6 s in die Luft. Sie sind hilflos und krachen danach mit Schaden herunter.",
			"radius": 4.6, "dur": 1.6, "dmg": 1000.0},
		"gadgets": [
			{"key": "push", "name": "Schwerkraftstoß", "type": "push", "desc": "Stößt alle Gegner im Radius 4,2 weg."},
			{"key": "skin", "name": "Meteorhaut", "type": "armorgad", "desc": "3 s lang 50% weniger Schaden."}],
		"stars": [
			{"key": "dense", "name": "Dichter Kern", "desc": "Du nimmst dauerhaft 12% weniger Schaden."},
			{"key": "suction", "name": "Sog", "desc": "Asteroiden ziehen getroffene Gegner zu dir heran."}]
	},
	"mike": {
		"name": "Mike", "role": "Käse-Maus", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "ranged",
		"desc": "Weiße Maus auf zwei Beinen. Seine Käsekugeln hinterlassen eine klebrige Spur, die Gegner verlangsamt. Im Boden schwimmt er wie ein Hai.",
		"hp": 3100.0, "speed": 5.6, "damage": 430.0, "count": 1, "spread": 0.0,
		"range": 9.0, "pspeed": 17.0, "psize": 0.4, "pierce": false, "reload": 1.3,
		"color": Color(0.96, 0.96, 0.98), "accent": Color(1.0, 0.6, 0.72), "proj_color": Color(1.0, 0.85, 0.25),
		"shape": "cheese", "fx": {"cheese": {"slow": 0.45, "r": 1.0, "life": 3.5}},
		"sup": {"type": "dig", "name": "Haifisch-Tunnel", "desc": "Du tauchst unter den Boden, nur deine Nase ragt heraus. Du bist unverwundbar, läufst schneller und durch Wände. Gegner in der Nähe nehmen Schaden und du heilst dich; jeder Treffer verlängert die Zeit. Super nochmal drücken zum Auftauchen.",
			"radius": 1.5, "dur": 4.0, "dmg": 380.0, "ext": 0.6, "cap": 9.0, "slam_r": 2.2, "slam_dmg": 600.0},
		"gadgets": [
			{"key": "cheesepad", "name": "Käsefalle", "type": "cheesepad", "radius": 2.2, "desc": "Legt 5 s lang eine große Käsepfütze (Radius 2,2), die Gegner stark verlangsamt."},
			{"key": "tailwhip", "name": "Schwanzpeitsche", "type": "tailwhip", "dmg": 600.0, "desc": "Peitscht alle Gegner im Radius 2,6 weg und verursacht Schaden."}],
		"stars": [
			{"key": "stink", "name": "Stinkkäse", "desc": "Die Käsespur verursacht zusätzlich 300 Schaden pro Sekunde."},
			{"key": "shark", "name": "Hungriger Hai", "desc": "Im Tunnel gibt jeder Treffer 60% mehr Extra-Zeit und du heilst 80% statt 50% des Schadens."}]
	},
	"nuss": {
		"name": "Nuss", "role": "Eicheln-Werferin", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "ranged",
		"desc": "Flinkes Eichhörnchen. Ihre Eicheln prallen einmal von Wänden ab. Der Nussregen lässt Eicheln in einem Kreis einschlagen.",
		"hp": 2900.0, "speed": 5.7, "damage": 520.0, "count": 1, "spread": 0.0,
		"range": 9.5, "pspeed": 17.0, "psize": 0.34, "pierce": false, "reload": 1.2, "bounce": 1,
		"color": Color(0.75, 0.45, 0.22), "accent": Color(0.95, 0.85, 0.6), "proj_color": Color(0.7, 0.45, 0.2),
		"shape": "acorn", "fx": {"split": {"mult": 0.4}},
		"sup": {"type": "nutstorm", "name": "Nussregen", "desc": "Sieben Eicheln regnen nacheinander in einen Zielkreis und explodieren. Wurfweite 9, Kreis Radius 3,6.",
			"range": 9.0, "radius": 3.6, "n": 7, "blast": 1.3, "dmg": 520.0, "delay": 0.7, "step": 0.15},
		"gadgets": [
			{"key": "dash", "name": "Flinker Satz", "type": "backstep", "desc": "Springt 5 Felder nach hinten."},
			{"key": "pile", "name": "Eichelhaufen", "type": "acornpile", "dmg": 450.0, "desc": "Legt 3 Eichelfallen um dich, die Gegner verlangsamen."}],
		"stars": [
			{"key": "ricochet", "name": "Querschläger", "desc": "Eicheln prallen zweimal statt einmal ab."},
			{"key": "dense", "name": "Dichter Pelz", "desc": "Du nimmst dauerhaft 12% weniger Schaden."}]
	},
	"bibo": {
		"name": "Bibo", "role": "Damm-Baumeister", "rarity": "Legendär", "cost": 2600, "min_level": 12, "ai": "tank",
		"desc": "Dicker Biber. Seine Baumstämme rollen durch Gegner hindurch und schieben sie zurück. Der Staudamm baut einen Wallring um ihn und heilt.",
		"hp": 5000.0, "speed": 4.3, "damage": 720.0, "count": 1, "spread": 0.0,
		"range": 7.0, "pspeed": 13.0, "psize": 0.6, "pierce": true, "reload": 1.8,
		"color": Color(0.58, 0.38, 0.22), "accent": Color(0.95, 0.85, 0.6), "proj_color": Color(0.6, 0.4, 0.22),
		"shape": "log", "fx": {"knock": 2.5},
		"sup": {"type": "dam", "name": "Staudamm", "desc": "Baut einen Ring aus 8 Holzwänden um dich (hält 6 s, blockt Schüsse) und heilt dich in dieser Zeit um 1800.",
			"radius": 3.0, "n": 8, "hp": 1800.0, "life": 6.0, "heal": 1800.0},
		"gadgets": [
			{"key": "skin", "name": "Biberpelz", "type": "armorgad", "desc": "3 s lang 50% weniger Schaden."},
			{"key": "slap", "name": "Schwanzklatscher", "type": "push", "desc": "Stößt alle Gegner im Radius 4,2 weg."}],
		"stars": [
			{"key": "mason", "name": "Meisterbau", "desc": "Die Dammwände halten 60% mehr aus und die Heilung ist 50% größer."},
			{"key": "dense", "name": "Dicke Rinde", "desc": "Du nimmst dauerhaft 12% weniger Schaden."}]
	}
}

const GAD_COOLDOWN = 16.0

const QUEST_POOL = [
	{"k": "play", "text": "Spiele %d Match(es)", "goals": [2, 3], "coins": 40, "xp": 40},
	{"k": "kills", "text": "Besiege %d Gegner", "goals": [4, 6], "coins": 50, "xp": 50},
	{"k": "win", "text": "Gewinne %d Match", "goals": [1], "coins": 70, "xp": 60},
	{"k": "damage", "text": "Verursache %d Schaden", "goals": [8000, 12000], "coins": 45, "xp": 45},
	{"k": "top2", "text": "Erreiche %d-mal die Top 2", "goals": [1, 2], "coins": 55, "xp": 50},
	{"k": "mode", "text": "Spiele %d Match(es) in Teammodi", "goals": [1, 2], "coins": 45, "xp": 45},
	{"k": "collect", "text": "Sammle %d Juwelen oder Power-Würfel", "goals": [8, 12], "coins": 45, "xp": 45}
]


func _ready() -> void:
	Creator.load_all()
	for id in order:
		trophies[id] = 0
	for id in ["bolt", "rocko", "mira", "dorn"]:
		owned[id] = true
	load_data()
	Creator.mark_owned()
	_refresh_quests()


# ---------- Abfragen ----------

# Lokaler Entwickler-Code: schaltet alle Brawler im lokalen Spielstand frei (keine Münzen, XP oder Pokale)
func redeem_code(code: String) -> bool:
	if code.strip_edges().to_upper() == "TURBOALL":
		for id in order:
			owned[id] = true
			var arr = []
			for sk in Skins.list(id):
				if sk["id"] != "basis":
					arr.append(sk["id"])
			skins_owned[id] = arr
		save_data()
		return true
	return false


func is_owned(id: String) -> bool:
	return bool(owned.get(id, false))


func total_trophies() -> int:
	var t = 0
	for id in order:
		t += int(trophies.get(id, 0))
	return t


func xp_need(lv: int = -1) -> int:
	if lv < 0:
		lv = level
	return 100 + 50 * (lv - 1)


func can_unlock(id: String) -> bool:
	var d = BRAWLERS[id]
	return not is_owned(id) and level >= int(d["min_level"]) and coins >= int(d["cost"])


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	coins -= int(BRAWLERS[id]["cost"])
	owned[id] = true
	save_data()
	return true


func rarity_color(id: String) -> Color:
	return RARITY_COL.get(BRAWLERS[id]["rarity"], Color.WHITE)


func range_text(id: String) -> String:
	return "%.1f Felder" % float(BRAWLERS[id]["range"])


func gift_ready() -> bool:
	return gift_date != Time.get_date_string_from_system()


func claim_gift() -> int:
	if not gift_ready():
		return 0
	gift_date = Time.get_date_string_from_system()
	var amount = 60
	coins += amount
	save_data()
	return amount


# ---------- Quests ----------

func _refresh_quests() -> void:
	var today = Time.get_date_string_from_system()
	if quest_date == today and quests.size() >= 3:
		var has_skin_q = false
		for q0 in quests:
			if str(q0.get("k", "")) == "with":
				has_skin_q = true
		if not has_skin_q:
			_add_skin_quest(today)
			save_data()
		return
	quest_date = today
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(today)
	var idx = range(QUEST_POOL.size())
	var picked = []
	while picked.size() < 3:
		var i = idx[rng.randi() % idx.size()]
		idx.erase(i)
		picked.append(i)
	quests = []
	for i in picked:
		var q = QUEST_POOL[i]
		var goal = int(q["goals"][rng.randi() % q["goals"].size()])
		quests.append({"k": q["k"], "text": q["text"] % goal, "goal": goal, "prog": 0,
			"coins": int(q["coins"]), "xp": int(q["xp"]), "claimed": false})
	_add_skin_quest(today)
	save_data()


func week_now() -> int:
	return int(Time.get_unix_time_from_system() / 604800.0)


func _refresh_event() -> void:
	var wk = week_now()
	if int(event.get("week", -1)) == wk:
		return
	var keys = MODES.keys()
	var mode = String(keys[wk % keys.size()])
	var cand = []
	for id in order:
		if is_owned(id) and not BRAWLERS[id].has("custom") and not skin_owned(id, "gold"):
			cand.append(id)
	var bid = ""
	var sname = "300 Münzen"
	if not cand.is_empty():
		bid = String(cand[wk % cand.size()])
		sname = String(Skins.get_skin(bid, "gold")["name"])
	event = {"week": wk, "mode": mode, "goal": 6, "prog": 0, "claimed": false, "bid": bid, "skin": "gold", "name": sname}
	save_data()


func event_done() -> bool:
	return not event.is_empty() and int(event["prog"]) >= int(event["goal"])


func claim_event() -> bool:
	if event.is_empty() or bool(event["claimed"]) or not event_done():
		return false
	event["claimed"] = true
	var b = str(event["bid"])
	if b != "" and not skin_owned(b, "gold"):
		if not skins_owned.has(b):
			skins_owned[b] = []
		skins_owned[b].append("gold")
	else:
		coins += 300
	_add_xp(100)
	save_data()
	return true


func _add_skin_quest(today: String) -> void:
	var rng2 = RandomNumberGenerator.new()
	rng2.seed = hash(today) + 7
	var cand = []
	for id in order:
		if is_owned(id) and not BRAWLERS[id].has("custom") and not skin_owned(id, "serie"):
			cand.append(id)
	if cand.is_empty():
		return
	var bid = String(cand[rng2.randi() % cand.size()])
	var sk = Skins.get_skin(bid, "serie")
	quests.append({"k": "with", "text": "Spiele 3 Matches mit %s" % String(BRAWLERS[bid]["name"]), "goal": 3, "prog": 0,
		"coins": 0, "xp": 60, "claimed": false, "bid": bid, "skin": "serie", "skin_name": String(sk["name"])})


func quest_done(q) -> bool:
	return int(q["prog"]) >= int(q["goal"])


func claim_quest(i: int) -> bool:
	if i < 0 or i >= quests.size():
		return false
	var q = quests[i]
	if not quest_done(q) or bool(q["claimed"]):
		return false
	q["claimed"] = true
	coins += int(q["coins"])
	if q.has("skin"):
		var qb = str(q["bid"])
		var qs2 = str(q["skin"])
		if not skin_owned(qb, qs2):
			if not skins_owned.has(qb):
				skins_owned[qb] = []
			skins_owned[qb].append(qs2)
		else:
			coins += 150
	_add_xp(int(q["xp"]))
	save_data()
	return true


func _add_xp(amount: int) -> Array:
	var rewards = []
	xp += amount
	while xp >= xp_need():
		xp -= xp_need()
		level += 1
		var c = 40 + 10 * level
		coins += c
		rewards.append({"level": level, "coins": c})
	return rewards


# ---------- Ergebnis ----------

func trophy_delta(m: String, won: bool, draw: bool, place: int) -> int:
	if m == "solo":
		var table = {1: 10, 2: 6, 3: 3, 4: 0, 5: -3, 6: -5}
		return int(table.get(place, -5))
	if m == "duo":
		var table2 = {1: 10, 2: 3, 3: -4}
		return int(table2.get(place, -4))
	if draw:
		return 0
	return 8 if won else -4


func apply_result(res: Dictionary) -> Dictionary:
	_refresh_quests()
	_refresh_event()
	var m = str(res.get("mode", "solo"))
	if not event.is_empty() and not bool(event["claimed"]) and m == str(event["mode"]) and not bool(res.get("left", false)):
		event["prog"] = int(event["prog"]) + 1
	var won = bool(res.get("won", false))
	var draw = bool(res.get("draw", false))
	var left = bool(res.get("left", false))
	var place = int(res.get("place", 6))
	var kills = int(res.get("kills", 0))
	var dmg = int(res.get("damage", 0))
	var coll = int(res.get("collected", 0))
	var bid = str(res.get("brawler", selected))
	var d = trophy_delta(m, won, draw, place)
	var old = int(trophies.get(bid, 0))
	var nv = maxi(0, old + d)
	trophies[bid] = nv

	var xp_gain = 0
	var coin_gain = 0
	var lvl_before = level
	var rewards = []
	if not left:
		var xp_place = {1: 40, 2: 25, 3: 15, 4: 8}
		var coin_place = {1: 30, 2: 20, 3: 10}
		if m == "solo" or m == "duo":
			xp_gain = 25 + int(xp_place.get(place, 0))
			coin_gain = 15 + int(coin_place.get(place, 0))
		else:
			xp_gain = 25 + (40 if won else (20 if draw else 10))
			coin_gain = 15 + (30 if won else (15 if draw else 5))
		xp_gain += 10 * kills + dmg / 200
		coin_gain += 5 * kills
		coins += coin_gain
		rewards = _add_xp(xp_gain)
		mastery[bid] = int(mastery.get(bid, 0)) + 1
		stats["matches"] = int(stats["matches"]) + 1
		stats["kills"] = int(stats["kills"]) + kills
		stats["damage"] = int(stats["damage"]) + dmg
		stats["collected"] = int(stats["collected"]) + coll
		if won:
			stats["wins"] = int(stats["wins"]) + 1

	var qrep = []
	if not left:
		var top2 = won or ((m == "solo" and place <= 2) or (m == "duo" and place <= 1))
		for q in quests:
			if bool(q["claimed"]):
				continue
			var before = int(q["prog"])
			match String(q["k"]):
				"play":
					q["prog"] = before + 1
				"kills":
					q["prog"] = before + kills
				"win":
					q["prog"] = before + (1 if won else 0)
				"damage":
					q["prog"] = before + dmg
				"top2":
					q["prog"] = before + (1 if top2 else 0)
				"mode":
					q["prog"] = before + (1 if m != "solo" else 0)
				"collect":
					q["prog"] = before + coll
				"with":
					q["prog"] = before + (1 if bid == str(q.get("bid", "")) else 0)
			q["prog"] = mini(int(q["prog"]), int(q["goal"]))
			if int(q["prog"]) != before:
				qrep.append({"text": q["text"], "prog": int(q["prog"]), "goal": int(q["goal"]),
					"done": quest_done(q)})
	save_data()
	return {
		"delta": nv - old, "brawler_trophies": nv, "total": total_trophies(),
		"xp": xp_gain, "coins": coin_gain, "level_before": lvl_before, "level_after": level,
		"rewards": rewards, "quests": qrep, "left": left
	}


# ---------- Speichern ----------

func save_data() -> void:
	var cf = ConfigFile.new()
	for id in order:
		cf.set_value("trophies", id, int(trophies.get(id, 0)))
	cf.set_value("settings", "selected", selected)
	cf.set_value("settings", "sound_on", sound_on)
	cf.set_value("settings", "music_on", music_on)
	cf.set_value("settings", "auto_aim", auto_aim)
	cf.set_value("settings", "low_quality", low_quality)
	cf.set_value("settings", "sfx_vol", sfx_vol)
	cf.set_value("settings", "music_vol", music_vol)
	cf.set_value("settings", "left_hand", left_hand)
	cf.set_value("settings", "stick_scale", stick_scale)
	cf.set_value("settings", "colorblind", colorblind)
	cf.set_value("settings", "screen_shake", screen_shake)
	cf.set_value("settings", "reduce_flash", reduce_flash)
	cf.set_value("settings", "big_text", big_text)
	cf.set_value("settings", "difficulty", difficulty)
	cf.set_value("settings", "mode", mode)
	cf.set_value("settings", "map_id", map_id)
	cf.set_value("progress", "level", level)
	cf.set_value("progress", "xp", xp)
	cf.set_value("progress", "coins", coins)
	cf.set_value("progress", "owned", JSON.stringify(owned))
	cf.set_value("progress", "quests", JSON.stringify(quests))
	cf.set_value("progress", "quest_date", quest_date)
	cf.set_value("progress", "gift_date", gift_date)
	cf.set_value("progress", "stats", JSON.stringify(stats))
	cf.set_value("progress", "favorites", JSON.stringify(favorites))
	cf.set_value("progress", "tut_seen", JSON.stringify(tut_seen))
	cf.set_value("progress", "loadout", JSON.stringify(loadout))
	cf.set_value("progress", "event", JSON.stringify(event))
	cf.set_value("progress", "mastery", JSON.stringify(mastery))
	cf.set_value("progress", "skins_owned", JSON.stringify(skins_owned))
	cf.set_value("progress", "skin_sel", JSON.stringify(skin_sel))
	cf.save(SAVE_PATH)


func _parse(text, fallback):
	var v = JSON.parse_string(str(text))
	if v == null or typeof(v) != typeof(fallback):
		return fallback
	return v


func load_data() -> void:
	var cf = ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	for id in order:
		trophies[id] = int(cf.get_value("trophies", id, 0))
	sound_on = bool(cf.get_value("settings", "sound_on", true))
	music_on = bool(cf.get_value("settings", "music_on", true))
	auto_aim = bool(cf.get_value("settings", "auto_aim", true))
	low_quality = bool(cf.get_value("settings", "low_quality", false))
	sfx_vol = clampf(float(cf.get_value("settings", "sfx_vol", 1.0)), 0.0, 1.0)
	music_vol = clampf(float(cf.get_value("settings", "music_vol", 1.0)), 0.0, 1.0)
	left_hand = bool(cf.get_value("settings", "left_hand", false))
	stick_scale = clampf(float(cf.get_value("settings", "stick_scale", 1.0)), 0.8, 1.3)
	colorblind = bool(cf.get_value("settings", "colorblind", false))
	screen_shake = bool(cf.get_value("settings", "screen_shake", true))
	reduce_flash = bool(cf.get_value("settings", "reduce_flash", false))
	big_text = bool(cf.get_value("settings", "big_text", false))
	var df = str(cf.get_value("settings", "difficulty", "normal"))
	difficulty = df if DIFFS.has(df) else "normal"
	var md = str(cf.get_value("settings", "mode", "solo"))
	mode = md if MODES.has(md) else "solo"
	var mp = str(cf.get_value("settings", "map_id", "random"))
	map_id = mp if (mp == "random" or MapDefs.THEMES.has(mp)) else "random"
	level = maxi(1, int(cf.get_value("progress", "level", 1)))
	xp = maxi(0, int(cf.get_value("progress", "xp", 0)))
	coins = maxi(0, int(cf.get_value("progress", "coins", 0)))
	var ow = _parse(cf.get_value("progress", "owned", "{}"), {})
	for id in ow:
		if order.has(id) and bool(ow[id]):
			owned[id] = true
	quest_date = str(cf.get_value("progress", "quest_date", ""))
	gift_date = str(cf.get_value("progress", "gift_date", ""))
	var qs = _parse(cf.get_value("progress", "quests", "[]"), [])
	quests = []
	for q in qs:
		if typeof(q) == TYPE_DICTIONARY and q.has("goal") and q.has("prog") and q.has("text"):
			quests.append({"k": str(q.get("k", "play")), "text": str(q["text"]), "goal": int(q["goal"]),
				"prog": int(q["prog"]), "coins": int(q.get("coins", 40)), "xp": int(q.get("xp", 40)),
				"claimed": bool(q.get("claimed", false))})
			if q.has("skin"):
				quests[quests.size() - 1]["bid"] = str(q.get("bid", ""))
				quests[quests.size() - 1]["skin"] = str(q["skin"])
				quests[quests.size() - 1]["skin_name"] = str(q.get("skin_name", "Skin"))
	var evd = _parse(cf.get_value("progress", "event", "{}"), {})
	event = {}
	if typeof(evd) == TYPE_DICTIONARY and evd.has("week"):
		event = {"week": int(evd["week"]), "mode": str(evd.get("mode", "solo")), "goal": int(evd.get("goal", 6)), "prog": int(evd.get("prog", 0)),
			"claimed": bool(evd.get("claimed", false)), "bid": str(evd.get("bid", "")), "skin": str(evd.get("skin", "gold")), "name": str(evd.get("name", "Event"))}
	var lo = _parse(cf.get_value("progress", "loadout", "{}"), {})
	loadout = {}
	if typeof(lo) == TYPE_DICTIONARY:
		for k in lo:
			if BRAWLERS.has(str(k)) and typeof(lo[k]) == TYPE_DICTIONARY:
				loadout[str(k)] = {"g": int(lo[k].get("g", 0)), "s": int(lo[k].get("s", 0))}
	var tsn = _parse(cf.get_value("progress", "tut_seen", "{}"), {})
	tut_seen = {}
	if typeof(tsn) == TYPE_DICTIONARY:
		for k in tsn:
			tut_seen[str(k)] = true
	var fv = _parse(cf.get_value("progress", "favorites", "[]"), [])
	favorites = []
	for x in fv:
		if order.has(str(x)) and not favorites.has(str(x)):
			favorites.append(str(x))
	var so = _parse(cf.get_value("progress", "skins_owned", "{}"), {})
	var ss = _parse(cf.get_value("progress", "skin_sel", "{}"), {})
	skins_owned = {}
	skin_sel = {}
	for k in so:
		if order.has(str(k)):
			var arr = []
			var valid = []
			for sk in Skins.list(str(k)):
				valid.append(sk["id"])
			for x in so[k]:
				if valid.has(str(x)) and str(x) != "basis" and not arr.has(str(x)):
					arr.append(str(x))
			skins_owned[str(k)] = arr
	for k in ss:
		if order.has(str(k)) and skin_owned(str(k), str(ss[k])):
			skin_sel[str(k)] = str(ss[k])
	var ms = _parse(cf.get_value("progress", "mastery", "{}"), {})
	mastery = {}
	for k in ms:
		if order.has(str(k)):
			mastery[str(k)] = maxi(0, int(ms[k]))
	var st = _parse(cf.get_value("progress", "stats", "{}"), {})
	for k in stats:
		stats[k] = int(st.get(k, 0))
	# Brawler, die ein alter Spielstand mit Pokalen kennt, bleiben nutzbar
	var sel = str(cf.get_value("settings", "selected", "bolt"))
	if order.has(sel) and is_owned(sel):
		selected = sel
