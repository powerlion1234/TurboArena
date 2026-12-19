class_name MapDefs
extends RefCounted
# Die fünf Arena-Welten: Farben, Beschreibung und handgebaute Layouts.
# Layouts sind für eine Hälfte geschrieben und werden gespiegelt:
#   solo/duo: Punktspiegelung (x,z) -> (-x,-z), passend zu den sechs Startpunkten
#   team:     Spiegelung an der Mittellinie (x -> -x), Teams links und rechts
# r = Wand [x, z, breite, tiefe], c = Kisten [x, z, anzahl], b = Busch [x, z], w = Wasser/Deko-Fläche [x, z, rx, rz]

const IDS = ["dust", "moss", "frost", "neon", "candy"]

const THEMES = {
	"dust": {
		"name": "Staubschlucht",
		"desc": "Warme Felsen, enge Schluchten und lange Sichtlinien. Wer die Rücken der Schlucht nutzt, kommt von der Flanke.",
		"sky": Color(0.99, 0.74, 0.46), "ground_a": Color(0.95, 0.8, 0.52), "ground_b": Color(0.9, 0.73, 0.46),
		"ground_c": Color(0.8, 0.58, 0.34), "pattern": 0, "outer": Color(0.62, 0.34, 0.24),
		"border": Color(0.62, 0.32, 0.24), "rocks": [Color(0.8, 0.45, 0.32), Color(0.76, 0.42, 0.3)],
		"crate": Color(0.78, 0.55, 0.28), "crate_band": Color(0.45, 0.28, 0.14),
		"bush": Color(0.36, 0.62, 0.32), "bush2": Color(0.62, 0.76, 0.36),
		"sun": Color(1.0, 0.93, 0.8), "ambient": Color(1.0, 0.86, 0.72), "accent": Color(1.0, 0.62, 0.25)
	},
	"moss": {
		"name": "Moosruinen",
		"desc": "Überwachsene Mauern, kleine Teiche und verwinkelte Wege. Im Farn lauert man gut, offene Plätze sind selten.",
		"sky": Color(0.45, 0.74, 0.62), "ground_a": Color(0.4, 0.68, 0.42), "ground_b": Color(0.35, 0.6, 0.38),
		"ground_c": Color(0.62, 0.66, 0.58), "pattern": 1, "outer": Color(0.16, 0.4, 0.3),
		"border": Color(0.5, 0.56, 0.52), "rocks": [Color(0.55, 0.6, 0.58), Color(0.5, 0.56, 0.56)],
		"crate": Color(0.7, 0.5, 0.28), "crate_band": Color(0.36, 0.24, 0.14),
		"bush": Color(0.1, 0.42, 0.3), "bush2": Color(0.3, 0.68, 0.38),
		"sun": Color(0.98, 1.0, 0.88), "ambient": Color(0.78, 0.95, 0.88), "accent": Color(0.4, 0.9, 0.5)
	},
	"frost": {
		"name": "Frostwerk",
		"desc": "Eisplatten, Stahlpfeiler und Rohre. Viele Säulen geben Deckung, aber kaum freie Bahnen.",
		"sky": Color(0.62, 0.8, 0.95), "ground_a": Color(0.84, 0.94, 0.99), "ground_b": Color(0.76, 0.88, 0.97),
		"ground_c": Color(0.55, 0.74, 0.9), "pattern": 2, "outer": Color(0.38, 0.55, 0.75),
		"border": Color(0.3, 0.38, 0.52), "rocks": [Color(0.36, 0.46, 0.62), Color(0.42, 0.52, 0.68)],
		"crate": Color(0.5, 0.74, 0.9), "crate_band": Color(0.22, 0.36, 0.55),
		"bush": Color(0.1, 0.58, 0.66), "bush2": Color(0.5, 0.9, 0.95),
		"sun": Color(0.92, 0.97, 1.0), "ambient": Color(0.8, 0.9, 1.0), "accent": Color(0.4, 0.85, 1.0)
	},
	"neon": {
		"name": "Neonhafen",
		"desc": "Container in langen Reihen, dunkler Asphalt und Leuchtstreifen. Die Gassen sind schnell, die Ecken gefährlich.",
		"sky": Color(0.08, 0.1, 0.26), "ground_a": Color(0.2, 0.22, 0.38), "ground_b": Color(0.16, 0.18, 0.32),
		"ground_c": Color(0.2, 0.9, 0.95), "pattern": 3, "outer": Color(0.07, 0.08, 0.18),
		"border": Color(0.15, 0.18, 0.34), "rocks": [Color(0.95, 0.5, 0.2), Color(0.2, 0.7, 0.8), Color(0.9, 0.3, 0.6), Color(0.35, 0.4, 0.9)],
		"crate": Color(0.95, 0.8, 0.2), "crate_band": Color(0.2, 0.2, 0.28),
		"bush": Color(0.1, 0.78, 0.7), "bush2": Color(0.9, 0.35, 0.85),
		"sun": Color(0.75, 0.85, 1.0), "ambient": Color(0.62, 0.7, 1.0), "accent": Color(0.2, 0.95, 0.95)
	},
	"candy": {
		"name": "Bonbonfabrik",
		"desc": "Zuckerwürfel, Treppen aus Gummi und Pralinen-Mauern. Die Diagonalen teilen die Fläche in vier Kammern.",
		"sky": Color(0.62, 0.42, 0.85), "ground_a": Color(1.0, 0.84, 0.92), "ground_b": Color(0.98, 0.74, 0.88),
		"ground_c": Color(1.0, 0.55, 0.72), "pattern": 4, "outer": Color(0.5, 0.3, 0.7),
		"border": Color(0.62, 0.38, 0.8), "rocks": [Color(0.95, 0.4, 0.62), Color(0.35, 0.8, 0.78), Color(0.98, 0.78, 0.3), Color(0.55, 0.5, 0.95)],
		"crate": Color(0.95, 0.5, 0.7), "crate_band": Color(1.0, 0.95, 0.5),
		"bush": Color(0.35, 0.82, 0.4), "bush2": Color(0.7, 0.95, 0.4),
		"sun": Color(1.0, 0.92, 0.96), "ambient": Color(1.0, 0.85, 0.95), "accent": Color(1.0, 0.45, 0.7)
	}
}

const LAYOUTS = {
	"dust": {
		"solo": {
			"r": [[8, -6, 2, 12], [14, 8, 8, 2], [4, 10, 2, 6], [16, -10, 2, 6], [0, -3.5, 4, 1.3]],
			"c": [[2, 5, 3], [12, -2.5, 2]],
			"b": [[13, 2.5], [0, 14], [21, 10], [21, -10]],
			"w": []
		},
		"team": {
			"r": [[9, -9, 2, 10], [9, 9, 2, 10], [13, -17, 2, 6], [13, 17, 2, 6], [4, -20, 6, 1.3], [4, 20, 6, 1.3], [12, 0, 1.3, 3]],
			"c": [[5.5, -3.5, 2], [5.5, 3.5, 2]],
			"b": [[12.5, -9], [12.5, 9], [20, 17], [20, -17], [3, 13], [3, -13]],
			"w": []
		}
	},
	"moss": {
		"solo": {
			"r": [[0, -5.5, 8, 1.3], [5.5, -2.5, 1.3, 4], [14, 10, 1.3, 8], [10, -12, 6, 1.3], [18, -8, 1.3, 6], [16, 4, 2, 2], [6, 7, 1.3, 3.2]],
			"c": [[0, 10, 2], [14, -3, 2], [8, 12, 2]],
			"b": [[9, 3], [19, 14], [3, 16], [15, -18]],
			"w": [[-13, -4, 3.2, 2.4], [8, -20, 2.4, 1.8]]
		},
		"team": {
			"r": [[6, -7, 1.3, 6], [6, 7, 1.3, 6], [10, -14, 8, 1.3], [10, 14, 8, 1.3], [3, -14, 2, 2], [3, 14, 2, 2], [11.5, 0, 1.3, 3]],
			"c": [[5, 0, 2], [10, -9, 2], [10, 9, 2]],
			"b": [[10, 3.5], [3, -9], [3, 9], [17, 17], [17, -17]],
			"w": [[8, -19, 2.8, 2], [18, 12, 2.4, 1.8]]
		}
	},
	"frost": {
		"solo": {
			"r": [[4, 4, 2, 2], [12, 4, 2, 2], [12, -6, 2, 2], [4, 12, 2, 2], [14, 12, 2, 2], [20, 6, 2, 2], [0, -9, 10, 1.3], [0, 0, 3, 3]],
			"c": [[8, -9, 2], [0, 14, 2]],
			"b": [[8, 0.5], [0, 15.5], [20, -12], [13, -1.5]],
			"w": [[-14, 2, 3, 2.4]]
		},
		"team": {
			"r": [[6, -8, 2, 2], [6, 8, 2, 2], [11, -4.5, 2, 2], [11, 4.5, 2, 2], [11, -12, 2, 2], [11, 12, 2, 2], [16, -14, 2, 2], [16, 14, 2, 2], [3, -12, 1.3, 6], [3, 12, 1.3, 6]],
			"c": [[7, 3, 2], [7, -3, 2]],
			"b": [[7, 0], [14, -9], [14, 9], [20, 18]],
			"w": [[20, 0, 2.2, 2.2]]
		}
	},
	"neon": {
		"solo": {
			"r": [[3, 8, 8, 2.2], [15, 9, 2.2, 6], [14, -12, 6, 2.2], [0, 0, 2.2, 2.2], [6, -4, 2.2, 2.2]],
			"c": [[8, -7, 3], [0, 14, 2], [18, 3, 2]],
			"b": [[7, -2.5], [0, 16], [21, -12], [17, 19]],
			"w": []
		},
		"team": {
			"r": [[8, -8, 8, 2.2], [8, 8, 8, 2.2], [14, -15, 2.2, 8], [14, 15, 2.2, 8], [3, -14, 6, 2.2], [3, 14, 6, 2.2]],
			"c": [[11, 0, 3]],
			"b": [[8, 0], [20, -16], [20, 16], [2, -9], [2, 9]],
			"w": []
		}
	},
	"candy": {
		"solo": {
			"r": [[3, 3, 2.6, 2.6], [5.6, 5.6, 2.6, 2.6], [8.2, 8.2, 2.6, 2.6], [10.8, 10.8, 2.6, 2.6],
				[3, -3, 2.6, 2.6], [5.6, -5.6, 2.6, 2.6], [8.2, -8.2, 2.6, 2.6], [10.8, -10.8, 2.6, 2.6], [17, 10, 2.6, 6]],
			"c": [[14, 0, 3], [0, 14, 2]],
			"b": [[14, 4], [3, 15], [20, -10], [20, 15]],
			"w": []
		},
		"team": {
			"r": [[5, 4.5, 2.6, 2.6], [7.6, 7.1, 2.6, 2.6], [10.2, 9.7, 2.6, 2.6], [12.8, 12.3, 2.6, 2.6],
				[5, -4.5, 2.6, 2.6], [7.6, -7.1, 2.6, 2.6], [10.2, -9.7, 2.6, 2.6], [12.8, -12.3, 2.6, 2.6],
				[15, 17, 2.6, 2.6], [15, -17, 2.6, 2.6]],
			"c": [[8, 0, 2]],
			"b": [[9, 0], [18, -18], [18, 18], [3, -14], [3, 14]],
			"w": []
		}
	}
}

const SOLO_R = 19.0


static func theme(id: String) -> Dictionary:
	return THEMES.get(id, THEMES["dust"])


static func kind_for_mode(mode: String) -> String:
	return "solo" if (mode == "solo" or mode == "duo") else "team"


static func spawn_ring() -> Array:
	var out = []
	for i in 6:
		var a = TAU * float(i) / 6.0
		out.append(Vector3(cos(a), 0, sin(a)) * SOLO_R)
	return out


# Gibt das gespiegelte Layout zurück: {"r": [[x,z,w,d]], "c": [[x,z,n]], "b": [[x,z]], "w": [[x,z,rx,rz]]}
static func layout(id: String, mode: String) -> Dictionary:
	var kind = kind_for_mode(mode)
	var src = LAYOUTS[id][kind]
	var out = {"r": [], "c": [], "b": [], "w": []}
	for k in ["r", "c", "b", "w"]:
		for e in src[k]:
			out[k].append(e.duplicate())
			var m = e.duplicate()
			if kind == "solo":
				m[0] = -float(e[0])
				m[1] = -float(e[1])
			else:
				m[0] = -float(e[0])
			# Teammodus: Eintraege auf der Mittellinie nicht doppelt
			if kind == "team" and absf(float(e[0])) < 0.01:
				continue
			if kind == "solo" and absf(float(e[0])) < 0.01 and absf(float(e[1])) < 0.01:
				continue
			out[k].append(m)
	return out


# Prüft ein Layout: Überlappungen, Abstand zu Startpunkten, freie Mitte (Teammodus). Gibt Fehlertexte zurück.
static func validate(id: String, mode: String) -> Array:
	var errs = []
	var lay = layout(id, mode)
	var kind = kind_for_mode(mode)
	var rects = lay["r"]
	for i in rects.size():
		var a = rects[i]
		if absf(float(a[0])) + float(a[2]) * 0.5 > 24.0 or absf(float(a[1])) + float(a[3]) * 0.5 > 24.0:
			errs.append("%s/%s: Wand %d ragt über den Rand" % [id, kind, i])
		for j in range(i + 1, rects.size()):
			var b = rects[j]
			if absf(float(a[0]) - float(b[0])) < (float(a[2]) + float(b[2])) * 0.5 - 0.01 and absf(float(a[1]) - float(b[1])) < (float(a[3]) + float(b[3])) * 0.5 - 0.01:
				errs.append("%s/%s: Wände %d und %d überlappen" % [id, kind, i, j])
	var spawns = []
	if kind == "solo":
		spawns = spawn_ring()
	else:
		var x = 20.5 if (mode == "gems" or mode == "bounty" or mode == "zone") else 16.5
		for t in 2:
			for k in 3:
				spawns.append(Vector3(-x if t == 0 else x, 0, (float(k) - 1.0) * 6.0))
	for s in spawns:
		for i in rects.size():
			var r = rects[i]
			var dx = maxf(0.0, absf(s.x - float(r[0])) - float(r[2]) * 0.5)
			var dz = maxf(0.0, absf(s.z - float(r[1])) - float(r[3]) * 0.5)
			if Vector2(dx, dz).length() < 3.2:
				errs.append("%s/%s: Wand %d zu nah an Startpunkt %s" % [id, kind, i, str(s)])
	if kind == "team":
		for i in rects.size():
			var r = rects[i]
			if absf(float(r[0])) - float(r[2]) * 0.5 < 3.0 and absf(float(r[1])) - float(r[3]) * 0.5 < 4.0:
				errs.append("%s/team: Wand %d blockiert die Mitte" % [id, i])
			if mode == "heist" and absf(float(r[0])) + float(r[2]) * 0.5 > 14.0 and absf(float(r[1])) - float(r[3]) * 0.5 < 8.5 and absf(float(r[0])) - float(r[2]) * 0.5 > 13.5:
				pass
	return errs
