class_name Creator
extends RefCounted
# Brawler-Creator: eigene Brawler aus Bausteinen der Standard-Brawler.
# Ein Entwurf ("draft") ist ein einfaches Dictionary mit Zahlen. build_entry() macht daraus
# einen vollständigen Eintrag für Game.BRAWLERS. Gespeichert wird in user://custom_brawlers.json.

const SAVE_PATH = "user://custom_brawlers.json"
const MAX_CUSTOM = 12
const SCORE_LIMIT = 1.15

const ROLES = ["Schadensverursacher", "Tank", "Assassine", "Scharfschütze", "Artillerie", "Unterstützer", "Kontrolleur", "Wandbrecher"]
const ROLE_AI = {"Schadensverursacher": "ranged", "Tank": "tank", "Assassine": "assassin", "Scharfschütze": "sniper",
	"Artillerie": "ranged", "Unterstützer": "support", "Kontrolleur": "ranged", "Wandbrecher": "tank"}

# Zahlenwerte: k = Schlüssel, n = Name, i = ganze Zahl
const STATS = [
	{"k": "hp", "n": "Leben", "min": 2200.0, "max": 6500.0, "step": 100.0, "f": "%d", "i": true},
	{"k": "speed", "n": "Tempo", "min": 3.8, "max": 6.4, "step": 0.1, "f": "%.1f", "i": false},
	{"k": "damage", "n": "Schaden/Schuss", "min": 150.0, "max": 1600.0, "step": 10.0, "f": "%d", "i": true},
	{"k": "count", "n": "Geschosse", "min": 1.0, "max": 5.0, "step": 1.0, "f": "%d", "i": true},
	{"k": "spread", "n": "Streuwinkel", "min": 0.0, "max": 60.0, "step": 4.0, "f": "%d Grad", "i": true},
	{"k": "range", "n": "Reichweite", "min": 5.0, "max": 14.0, "step": 0.5, "f": "%.1f", "i": false},
	{"k": "reload", "n": "Nachladezeit", "min": 0.5, "max": 2.4, "step": 0.05, "f": "%.2f s", "i": false},
	{"k": "pspeed", "n": "Geschosstempo", "min": 10.0, "max": 28.0, "step": 1.0, "f": "%d", "i": true},
	{"k": "psize", "n": "Geschossgröße", "min": 0.2, "max": 0.7, "step": 0.02, "f": "%.2f", "i": false},
	{"k": "bounce", "n": "Abpraller", "min": 0.0, "max": 2.0, "step": 1.0, "f": "%d", "i": true},
	{"k": "volley", "n": "Salve (Schüsse)", "min": 1.0, "max": 3.0, "step": 1.0, "f": "%d", "i": true},
	{"k": "sup_scale", "n": "Super-Stärke", "min": 0.7, "max": 1.3, "step": 0.1, "f": "%.1fx", "i": false}
]
const LOOK_NUMS = [
	{"k": "size", "n": "Größe", "min": 0.85, "max": 1.2, "step": 0.05, "f": "%.2fx", "i": false},
	{"k": "bodyw", "n": "Körperbreite", "min": 0.8, "max": 1.4, "step": 0.05, "f": "%.2fx", "i": false},
	{"k": "headsz", "n": "Kopfgröße", "min": 0.8, "max": 1.3, "step": 0.05, "f": "%.2fx", "i": false}
]

const SHAPES = ["bolt", "shard", "rock", "spore", "arrow", "plasma", "pulse", "comet", "kunai", "icicle", "thorn", "gear", "die", "card", "bubble", "firefly", "claw", "blade", "rocket", "acorn", "coil", "prism", "wave", "lance"]
const SHAPE_NAMES = ["Blitz", "Kristall", "Stein", "Spore", "Pfeil", "Plasma", "Puls", "Komet", "Kunai", "Eiszapfen", "Dorn", "Zahnrad", "Würfel", "Karte", "Blase", "Leuchtkäfer", "Kralle", "Klinge", "Rakete", "Eichel", "Spule", "Prisma", "Welle", "Lanze"]

# Angriffs-Effekt: v = Wert für fx, c = Zuschlag auf die Stärke
const FX = [
	{"n": "Keiner", "v": {}, "c": 0.0},
	{"n": "Rückstoß", "v": {"knock": 3.0}, "c": 0.03},
	{"n": "Verlangsamen", "v": {"slow": [0.4, 1.4]}, "c": 0.05},
	{"n": "Betäuben", "v": {"stun": 0.3}, "c": 0.07},
	{"n": "Gift", "v": {"dot": [260.0, 3.0]}, "c": 0.06},
	{"n": "Markieren", "v": {"mark": 2.5}, "c": 0.04},
	{"n": "Zielsuchend", "v": {"homing": 2.4}, "c": 0.06},
	{"n": "Splitter", "v": {"split": {"mult": 0.35}}, "c": 0.06},
	{"n": "Lebensraub", "v": {"siphon": 0.5}, "c": 0.07},
	{"n": "Frost", "v": {"chill": 1}, "c": 0.06},
	{"n": "Heranziehen", "v": {"pullin": 2.5}, "c": 0.05},
	{"n": "Kettenblitz", "v": {"chain": {"r": 4.5, "mult": 0.6}}, "c": 0.07},
	{"n": "Aufdecken", "v": {"reveal": 3.0}, "c": 0.03},
	{"n": "Nah stärker", "v": {"far": -0.45}, "c": 0.0},
	{"n": "Fern stärker", "v": {"far": 1.0}, "c": 0.0}
]

const SWATCH_NAMES = ["Rot", "Orange", "Gelb", "Limette", "Grün", "Türkis", "Cyan", "Blau", "Indigo", "Lila", "Rosa", "Magenta", "Weiß", "Hellgrau", "Dunkelgrau", "Schwarz", "Braun", "Hautton", "Beige", "Gold"]
const SWATCHES = [
	Color(0.9, 0.2, 0.25), Color(1.0, 0.55, 0.15), Color(1.0, 0.85, 0.2), Color(0.6, 0.9, 0.25), Color(0.2, 0.7, 0.35),
	Color(0.2, 0.75, 0.7), Color(0.3, 0.85, 1.0), Color(0.27, 0.5, 0.95), Color(0.35, 0.3, 0.8), Color(0.65, 0.35, 0.9),
	Color(1.0, 0.45, 0.75), Color(0.85, 0.2, 0.6), Color(0.95, 0.95, 1.0), Color(0.7, 0.72, 0.78), Color(0.3, 0.32, 0.4),
	Color(0.12, 0.12, 0.18), Color(0.55, 0.36, 0.2), Color(1.0, 0.82, 0.7), Color(0.9, 0.8, 0.6), Color(1.0, 0.78, 0.15)
]

# Aussehen: k = Schlüssel, o = Optionen
const LOOK = [
	{"k": "body", "n": "Körper", "o": ["Rund", "Eckig", "Kapsel", "Breit", "Birne", "Roboter", "Fass"]},
	{"k": "head", "n": "Kopf", "o": ["Kugel", "Würfel", "Zylinder", "Ei", "Spitz"]},
	{"k": "eyes", "n": "Augen", "o": ["Normal", "Groß", "Punkte", "Leuchtend", "Visier", "Zyklop", "Müde", "Böse"]},
	{"k": "mouth", "n": "Mund", "o": ["Keiner", "Lächeln", "Zähne", "Schnabel", "Grinsen", "Fangzähne"]},
	{"k": "hat", "n": "Kopfschmuck", "o": ["Keiner", "Kappe", "Hörner", "Krone", "Katzenohren", "Hasenohren", "Antenne", "Helm", "Irokese", "Hexenhut", "Heiligenschein", "Piratenhut", "Zylinder", "Propeller", "Kochmütze"]},
	{"k": "back", "n": "Rücken", "o": ["Keiner", "Umhang", "Rucksack", "Flügel", "Schwanz", "Düsen", "Panzer"]},
	{"k": "shoulder", "n": "Schultern", "o": ["Keine", "Stacheln", "Polster", "Schal"]},
	{"k": "arms", "n": "Arme", "o": ["Normal", "Dick", "Dünn"]},
	{"k": "hands", "n": "Hände", "o": ["Rund", "Fäuste", "Klauen"]},
	{"k": "feet", "n": "Füße", "o": ["Stiefel", "Schuhe", "Klobig"]},
	{"k": "mark", "n": "Muster", "o": ["Keins", "Bauchfleck", "Streifen", "Gürtel", "Sternemblem", "Herz", "Blitz"]},
	{"k": "glow", "n": "Leuchtring", "o": ["Aus", "An"]},
	{"k": "brow", "n": "Augenbrauen", "o": ["Keine", "Buschig", "Wütend", "Streng"]},
	{"k": "cheek", "n": "Gesicht", "o": ["Schlicht", "Rosa Wangen", "Sommersprossen", "Narbe"]},
	{"k": "belt", "n": "Gürtel", "o": ["Keiner", "Einfach", "Mit Schnalle"]}
]
const LOOK_KEYS = ["body", "head", "eyes", "mouth", "hat", "back", "shoulder", "arms", "hands", "feet", "mark", "glow", "brow", "cheek", "belt",
	"size", "bodyw", "headsz", "c_main", "c_acc", "c_head"]

static var customs: Dictionary = {}
static var draft: Dictionary = {}
static var _gpool: Array = []
static var _spool: Array = []


static func default_draft() -> Dictionary:
	return {"name": "Neuling", "role": "Schadensverursacher", "hp": 3500.0, "speed": 5.4, "damage": 600.0, "count": 1.0,
		"spread": 0.0, "range": 10.0, "reload": 1.2, "pspeed": 20.0, "psize": 0.3, "pierce": 0, "bounce": 0.0, "volley": 1.0,
		"shape": 0, "fx": 0, "sup_from": 0, "sup_scale": 1.0, "g1": 0, "g2": 1, "s1": 0, "s2": 1,
		"c_main": 7, "c_acc": 19, "c_head": 17, "c_proj": 6,
		"body": 0, "head": 0, "eyes": 0, "mouth": 1, "hat": 0, "back": 0, "shoulder": 0, "arms": 0, "hands": 0, "feet": 0,
		"mark": 0, "glow": 0, "brow": 0, "cheek": 0, "belt": 0, "size": 1.0, "bodyw": 1.0, "headsz": 1.0}


# Fehlende Werte ergänzen, Werte in gültige Grenzen bringen
static func norm(src: Dictionary) -> Dictionary:
	var d = default_draft()
	for k in d:
		if src.has(k):
			if typeof(d[k]) == TYPE_STRING:
				d[k] = String(src[k])
			else:
				d[k] = float(src[k]) if typeof(d[k]) == TYPE_FLOAT else int(src[k])
	if src.has("cid"):
		d["cid"] = String(src["cid"])
	for s in STATS:
		d[s["k"]] = clampf(float(d[s["k"]]), float(s["min"]), float(s["max"]))
	for s in LOOK_NUMS:
		d[s["k"]] = clampf(float(d[s["k"]]), float(s["min"]), float(s["max"]))
	for l in LOOK:
		d[l["k"]] = clampi(int(d[l["k"]]), 0, l["o"].size() - 1)
	for ck in ["c_main", "c_acc", "c_head", "c_proj"]:
		d[ck] = clampi(int(d[ck]), 0, SWATCHES.size() - 1)
	d["shape"] = clampi(int(d["shape"]), 0, SHAPES.size() - 1)
	d["fx"] = clampi(int(d["fx"]), 0, FX.size() - 1)
	d["pierce"] = clampi(int(d["pierce"]), 0, 1)
	d["role"] = String(d["role"]) if ROLES.has(String(d["role"])) else ROLES[0]
	d["name"] = String(d["name"]).strip_edges().left(10)
	if String(d["name"]) == "":
		d["name"] = "Neuling"
	if int(d["count"]) > 1 and float(d["spread"]) < 8.0:
		d["spread"] = 8.0
	return d


# ---------- Bausteine aus den Standard-Brawlern ----------

static func _ensure_pools() -> void:
	if not _gpool.is_empty():
		return
	for id in Game.order:
		var bd = Game.BRAWLERS[id]
		if bd.has("custom"):
			continue
		var gl: Array = bd.get("gadgets", [])
		for i in gl.size():
			_gpool.append({"id": id, "i": i, "label": "%s (%s)" % [gl[i]["name"], bd["name"]]})
		var sl: Array = bd.get("stars", [])
		for j in sl.size():
			if sl[j].has("eff"):
				_spool.append({"id": id, "i": j, "label": "%s (%s)" % [sl[j]["name"], bd["name"]]})


const FX_DESC = ["Normale Schüsse ohne Zusatzwirkung.", "Treffer stoßen Gegner zurück.", "Treffer verlangsamen Gegner kurz.",
	"Treffer betäuben Gegner kurz.", "Treffer vergiften: Schaden über 3 Sekunden.", "Treffer markieren: Gegner nehmen mehr Schaden.",
	"Geschosse lenken sich auf Gegner in der Nähe.", "Treffer zerspringen in Splitter.", "Du heilst dich mit einem Teil des Schadens.",
	"Treffer frieren Gegner ein und machen sie langsamer.", "Treffer ziehen Gegner zu dir heran.", "Treffer springen auf einen zweiten Gegner über.",
	"Treffer decken Gegner in Büschen auf.", "Auf kurze Distanz stärker, auf große schwächer.", "Auf große Distanz stärker, auf kurze schwächer."]


static func gadget_desc(idx: int) -> String:
	var g = _gadget(idx)
	return "%s: %s" % [g["name"], g.get("desc", "")]


static func star_desc(idx: int) -> String:
	var s = _star(idx)
	return "%s: %s" % [s["name"], s.get("desc", "")]


static func super_desc(idx: int) -> String:
	var bids = base_ids()
	var sp = Game.BRAWLERS[bids[clampi(idx, 0, bids.size() - 1)]]["sup"]
	return "%s: %s" % [sp["name"], sp.get("desc", "")]


# Zufälliges Aussehen (nur Optik, keine Werte)
static func randomize_look(d: Dictionary) -> void:
	for l in LOOK:
		d[l["k"]] = randi() % l["o"].size()
	for ck in ["c_main", "c_acc", "c_head"]:
		d[ck] = randi() % SWATCHES.size()
	d["glow"] = randi() % 2
	d["size"] = snappedf(randf_range(0.9, 1.15), 0.05)
	d["bodyw"] = snappedf(randf_range(0.9, 1.25), 0.05)
	d["headsz"] = snappedf(randf_range(0.9, 1.2), 0.05)


static func gadget_labels() -> Array:
	_ensure_pools()
	var out = []
	for e in _gpool:
		out.append(String(e["label"]))
	return out


static func star_labels() -> Array:
	_ensure_pools()
	var out = []
	for e in _spool:
		out.append(String(e["label"]))
	return out


static func base_ids() -> Array:
	var out = []
	for id in Game.order:
		if not Game.BRAWLERS[id].has("custom"):
			out.append(id)
	return out


static func base_names() -> Array:
	var out = []
	for id in base_ids():
		out.append(String(Game.BRAWLERS[id]["name"]))
	return out


static func _gadget(idx: int) -> Dictionary:
	_ensure_pools()
	var e = _gpool[clampi(idx, 0, _gpool.size() - 1)]
	return Game.BRAWLERS[e["id"]]["gadgets"][e["i"]].duplicate(true)


static func _star(idx: int) -> Dictionary:
	_ensure_pools()
	var e = _spool[clampi(idx, 0, _spool.size() - 1)]
	return Game.BRAWLERS[e["id"]]["stars"][e["i"]].duplicate(true)


# ---------- Stärke-Bewertung ----------

static func score(src: Dictionary) -> float:
	var d = norm(src)
	var cnt = float(d["count"])
	var eff = float(d["damage"]) * (1.0 + (cnt - 1.0) * 0.6) * float(d["volley"])
	var dps = eff / float(d["reload"])
	var s = 0.5 * float(d["hp"]) / 3800.0 + 0.5 * dps / 700.0
	s *= pow(float(d["range"]) / 10.0, 0.45)
	s *= pow(float(d["speed"]) / 5.3, 0.6)
	s *= 1.0 + 0.04 * float(d["bounce"]) + (0.08 if int(d["pierce"]) == 1 else 0.0)
	s *= 1.0 + float(FX[int(d["fx"])]["c"])
	s *= 1.0 + 0.5 * (float(d["sup_scale"]) - 1.0)
	return s


static func summary(src: Dictionary) -> String:
	var d = norm(src)
	var eff = float(d["damage"]) * (1.0 + (float(d["count"]) - 1.0) * 0.6) * float(d["volley"])
	var lines = []
	lines.append("%s, %s" % [d["name"], d["role"]])
	lines.append("Leben %d, Tempo %.1f" % [int(d["hp"]), float(d["speed"])])
	lines.append("Schaden pro Sekunde etwa %d" % int(eff / float(d["reload"])))
	lines.append("Reichweite %.1f, Effekt: %s" % [float(d["range"]), FX[int(d["fx"])]["n"]])
	var bids = base_ids()
	var sb = Game.BRAWLERS[bids[clampi(int(d["sup_from"]), 0, bids.size() - 1)]]["sup"]
	lines.append("Super: %s (%.1fx)" % [sb["name"], float(d["sup_scale"])])
	lines.append("Gadgets: %s, %s" % [_gadget(int(d["g1"]))["name"], _gadget(int(d["g2"]))["name"]])
	lines.append("Starpower: %s, %s" % [_star(int(d["s1"]))["name"], _star(int(d["s2"]))["name"]])
	return "\n".join(lines)


# ---------- Eintrag für Game.BRAWLERS ----------

static func build_entry(src: Dictionary, cid: String) -> Dictionary:
	var d = norm(src)
	var bids = base_ids()
	var sf = bids[clampi(int(d["sup_from"]), 0, bids.size() - 1)]
	var sp: Dictionary = Game.BRAWLERS[sf]["sup"].duplicate(true)
	var scl = float(d["sup_scale"])
	for k in ["dmg", "dps", "heal", "dur"]:
		if sp.has(k):
			sp[k] = float(sp[k]) * scl
	var gl = [_gadget(int(d["g1"])), _gadget(int(d["g2"]))]
	if String(gl[0]["key"]) == String(gl[1]["key"]) and String(gl[0]["name"]) == String(gl[1]["name"]):
		gl[1]["key"] = String(gl[1]["key"]) + "2"
	var sl = [_star(int(d["s1"])), _star(int(d["s2"]))]
	if String(sl[0]["key"]) == String(sl[1]["key"]):
		sl[1]["key"] = String(sl[1]["key"]) + "2"
	var role = String(d["role"])
	var e = {
		"name": String(d["name"]), "role": role, "rarity": "Eigener", "cost": 0, "min_level": 1, "ai": String(ROLE_AI[role]),
		"desc": "Dein eigener Brawler. Super wie bei %s." % Game.BRAWLERS[sf]["name"],
		"hp": float(d["hp"]), "speed": float(d["speed"]), "damage": float(d["damage"]), "count": int(d["count"]),
		"spread": float(d["spread"]) if int(d["count"]) > 1 else 0.0,
		"range": float(d["range"]), "pspeed": float(d["pspeed"]), "psize": float(d["psize"]),
		"pierce": int(d["pierce"]) == 1, "reload": float(d["reload"]),
		"color": SWATCHES[int(d["c_main"])], "accent": SWATCHES[int(d["c_acc"])], "proj_color": SWATCHES[int(d["c_proj"])],
		"shape": SHAPES[int(d["shape"])], "fx": FX[int(d["fx"])]["v"].duplicate(true),
		"sup": sp, "gadgets": gl, "stars": sl, "custom": true, "role_type": role,
		"look": {"body": int(d["body"]), "head": int(d["head"]), "eyes": int(d["eyes"]), "mouth": int(d["mouth"]),
			"hat": int(d["hat"]), "back": int(d["back"]), "shoulder": int(d["shoulder"]), "arms": int(d["arms"]),
			"hands": int(d["hands"]), "feet": int(d["feet"]), "mark": int(d["mark"]), "glow": int(d["glow"]), "brow": int(d["brow"]), "cheek": int(d["cheek"]), "belt": int(d["belt"]),
			"size": float(d["size"]), "bodyw": float(d["bodyw"]), "headsz": float(d["headsz"]),
			"head_col": SWATCHES[int(d["c_head"])]}
	}
	if int(d["bounce"]) > 0:
		e["bounce"] = int(d["bounce"])
	if int(d["volley"]) > 1:
		e["volley"] = int(d["volley"])
		e["volley_gap"] = 0.12
	return e


# ---------- Speichern, Laden, Registrieren ----------

static func register(d: Dictionary) -> String:
	var cid = String(d.get("cid", ""))
	if cid == "":
		return ""
	Game.BRAWLERS[cid] = build_entry(d, cid)
	if not Game.order.has(cid):
		Game.order.append(cid)
	if not Game.trophies.has(cid):
		Game.trophies[cid] = 0
	Game.owned[cid] = true
	customs[cid] = norm(d)
	customs[cid]["cid"] = cid
	return cid


static func new_id() -> String:
	var n = 1
	while customs.has("c_%d" % n) or Game.BRAWLERS.has("c_%d" % n):
		n += 1
	return "c_%d" % n


# Speichert einen Entwurf (neu oder bestehend). Gibt die Id zurück, "" bei Fehler.
static func save_draft(src: Dictionary) -> String:
	var d = norm(src)
	var cid = String(src.get("cid", ""))
	if cid == "":
		if customs.size() >= MAX_CUSTOM:
			return ""
		cid = new_id()
	d["cid"] = cid
	register(d)
	_write()
	Game.save_data()
	return cid


static func delete_custom(cid: String) -> void:
	if not customs.has(cid):
		return
	customs.erase(cid)
	Game.BRAWLERS.erase(cid)
	Game.order.erase(cid)
	Game.owned.erase(cid)
	Game.trophies.erase(cid)
	Game.favorites.erase(cid)
	Game.loadout.erase(cid)
	Game.mastery.erase(cid)
	Game.skins_owned.erase(cid)
	Game.skin_sel.erase(cid)
	if Game.selected == cid:
		Game.selected = "bolt"
	_write()
	Game.save_data()


static func _write() -> void:
	var arr = []
	for cid in customs:
		arr.append(customs[cid])
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(arr))
	f.close()


# Beim Start: gespeicherte Brawler registrieren (vor Game.load_data aufrufen)
static func load_all() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_ARRAY:
		return
	for item in parsed:
		if typeof(item) == TYPE_DICTIONARY and String(item.get("cid", "")).begins_with("c_") and customs.size() < MAX_CUSTOM:
			register(item)


# Nach Game.load_data: eigene Brawler sind immer freigeschaltet
static func mark_owned() -> void:
	for cid in customs:
		Game.owned[cid] = true
