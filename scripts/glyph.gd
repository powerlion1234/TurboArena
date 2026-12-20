class_name Glyph
extends Control
# Kleine gezeichnete Icons (Pokal, Herz, Blitz, ...) - als Control oder direkt per Glyph.paint()

var kind = "trophy"


func _init(k = "trophy", sz = 40.0) -> void:
	kind = k
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	Glyph.paint(self, kind, size / 2.0, minf(size.x, size.y))


static func _poly(ci, pts: Array, col: Color, c: Vector2, u: float) -> void:
	var arr = PackedVector2Array()
	for p in pts:
		arr.append(c + p * u)
	ci.draw_colored_polygon(arr, col)
	arr.append(arr[0])
	ci.draw_polyline(arr, Style.OUTLINE, maxf(2.0, u * 0.42))


static func _circ(ci, off: Vector2, r: float, col: Color, c: Vector2, u: float) -> void:
	ci.draw_circle(c + off * u, r * u + maxf(1.5, u * 0.22), Style.OUTLINE)
	ci.draw_circle(c + off * u, r * u, col)


static func paint(ci, kind: String, c: Vector2, s: float) -> void:
	var u = s / 10.0
	var o = Style.OUTLINE
	var gold = Color(1.0, 0.78, 0.15)
	match kind:
		"trophy":
			var w = maxf(3.0, u * 0.9)
			ci.draw_arc(c + Vector2(-3.1, -2.4) * u, 1.7 * u, PI * 0.5, PI * 1.5, 12, o, w + 3.0)
			ci.draw_arc(c + Vector2(3.1, -2.4) * u, 1.7 * u, -PI * 0.5, PI * 0.5, 12, o, w + 3.0)
			ci.draw_arc(c + Vector2(-3.1, -2.4) * u, 1.7 * u, PI * 0.5, PI * 1.5, 12, gold, w)
			ci.draw_arc(c + Vector2(3.1, -2.4) * u, 1.7 * u, -PI * 0.5, PI * 0.5, 12, gold, w)
			_poly(ci, [Vector2(-3, -4.2), Vector2(3, -4.2), Vector2(2.4, 1.2), Vector2(-2.4, 1.2)], gold, c, u)
			_poly(ci, [Vector2(-0.9, 1.2), Vector2(0.9, 1.2), Vector2(0.9, 3.4), Vector2(-0.9, 3.4)], gold.darkened(0.15), c, u)
			_poly(ci, [Vector2(-2.6, 3.4), Vector2(2.6, 3.4), Vector2(2.6, 4.7), Vector2(-2.6, 4.7)], gold.darkened(0.3), c, u)
		"heart":
			var red = Color(1.0, 0.3, 0.4)
			var k = maxf(1.5, u * 0.22)
			ci.draw_circle(c + Vector2(-2.0, -1.4) * u, 2.3 * u + k, o)
			ci.draw_circle(c + Vector2(2.0, -1.4) * u, 2.3 * u + k, o)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-4.2, -0.6) * u, c + Vector2(4.2, -0.6) * u, c + Vector2(0, 4.3) * u, c + Vector2(-4.2, -0.6) * u]), o, k * 2.6)
			ci.draw_circle(c + Vector2(-2.0, -1.4) * u, 2.3 * u, red)
			ci.draw_circle(c + Vector2(2.0, -1.4) * u, 2.3 * u, red)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-4.2, -0.6) * u, c + Vector2(4.2, -0.6) * u, c + Vector2(0, 4.2) * u]), red)
		"bolt":
			_poly(ci, [Vector2(1.2, -4.8), Vector2(-3.0, 0.6), Vector2(-0.4, 0.6), Vector2(-1.4, 4.8), Vector2(3.2, -1.2), Vector2(0.4, -1.2)], Color(1.0, 0.85, 0.2), c, u)
		"dmg":
			_poly(ci, [Vector2(0, -4.8), Vector2(1.1, -3.4), Vector2(1.1, 1.6), Vector2(-1.1, 1.6), Vector2(-1.1, -3.4)], Color(0.85, 0.9, 1.0), c, u)
			_poly(ci, [Vector2(-2.6, 1.6), Vector2(2.6, 1.6), Vector2(2.6, 2.7), Vector2(-2.6, 2.7)], gold, c, u)
			_poly(ci, [Vector2(-0.7, 2.7), Vector2(0.7, 2.7), Vector2(0.7, 4.6), Vector2(-0.7, 4.6)], Color(0.7, 0.35, 0.25), c, u)
		"speed":
			var w2 = maxf(3.0, u * 1.1)
			for i in 3:
				var x = -3.2 + float(i) * 2.6
				var pts = PackedVector2Array([c + Vector2(x, -3.2) * u, c + Vector2(x + 2.2, 0) * u, c + Vector2(x, 3.2) * u])
				ci.draw_polyline(pts, o, w2 + 3.0)
				ci.draw_polyline(pts, Color(0.4, 0.95, 1.0), w2)
		"target":
			_circ(ci, Vector2.ZERO, 4.4, Color(1.0, 1.0, 1.0), c, u)
			ci.draw_circle(c, 3.0 * u, Color(0.95, 0.3, 0.3))
			ci.draw_circle(c, 1.7 * u, Color(1.0, 1.0, 1.0))
			ci.draw_circle(c, 0.8 * u, Color(0.95, 0.3, 0.3))
		"skull":
			_circ(ci, Vector2(0, -0.8), 3.7, Color(0.95, 0.95, 0.9), c, u)
			_poly(ci, [Vector2(-2.0, 1.8), Vector2(2.0, 1.8), Vector2(1.8, 4.4), Vector2(-1.8, 4.4)], Color(0.95, 0.95, 0.9), c, u)
			ci.draw_circle(c + Vector2(-1.5, -0.7) * u, 1.0 * u, o)
			ci.draw_circle(c + Vector2(1.5, -0.7) * u, 1.0 * u, o)
		"cube":
			var g = Color(0.35, 0.95, 0.45)
			_poly(ci, [Vector2(0, -4.4), Vector2(4.0, -2.2), Vector2(0, 0), Vector2(-4.0, -2.2)], g.lightened(0.3), c, u)
			_poly(ci, [Vector2(-4.0, -2.2), Vector2(0, 0), Vector2(0, 4.6), Vector2(-4.0, 2.4)], g, c, u)
			_poly(ci, [Vector2(4.0, -2.2), Vector2(0, 0), Vector2(0, 4.6), Vector2(4.0, 2.4)], g.darkened(0.25), c, u)
		"gear":
			var gc = Color(0.8, 0.84, 0.95)
			for i in 8:
				var a = TAU * float(i) / 8.0
				_circ(ci, Vector2(cos(a), sin(a)) * 3.7, 1.15, gc, c, u)
			_circ(ci, Vector2.ZERO, 3.5, gc, c, u)
			ci.draw_circle(c, 1.5 * u, Color(0.3, 0.33, 0.55))
		"gearwheel":
			for i in 8:
				var an = TAU * float(i) / 8.0
				var t = Vector2(cos(an), sin(an))
				_poly(ci, [t * 3.3 + Vector2(-t.y, t.x) * 1.0, t * 4.8 + Vector2(-t.y, t.x) * 0.8, t * 4.8 - Vector2(-t.y, t.x) * 0.8, t * 3.3 - Vector2(-t.y, t.x) * 1.0], Color(0.9, 0.62, 0.25), c, u)
			_circ(ci, Vector2.ZERO, 3.6, Color(0.9, 0.62, 0.25), c, u)
			ci.draw_circle(c, 1.3 * u, Color(0.25, 0.18, 0.1))
		"mask":
			_poly(ci, [Vector2(-4.4, -2.6), Vector2(4.4, -2.6), Vector2(3.6, 2.2), Vector2(0, 4.4), Vector2(-3.6, 2.2)], Color(0.85, 0.55, 0.95), c, u)
			ci.draw_circle(c + Vector2(-1.8, -0.4) * u, 0.95 * u, Color(0.12, 0.05, 0.2))
			ci.draw_circle(c + Vector2(1.8, -0.4) * u, 0.95 * u, Color(0.12, 0.05, 0.2))
		"cloud":
			var cc = Color(0.85, 0.93, 1.0)
			_circ(ci, Vector2(-2.0, 1.0), 2.4, cc, c, u)
			_circ(ci, Vector2(0.6, -0.8), 3.0, cc, c, u)
			_circ(ci, Vector2(2.8, 1.0), 2.2, cc, c, u)
			_poly(ci, [Vector2(-3.6, 1.2), Vector2(4.4, 1.2), Vector2(4.4, 3.2), Vector2(-3.6, 3.2)], cc, c, u)
		"wave":
			var wc = Color(0.4, 0.75, 1.0)
			var w5 = maxf(2.5, u * 0.9)
			for k in 2:
				var yy = -1.2 + float(k) * 2.6
				ci.draw_arc(c + Vector2(-2.2, yy) * u, 2.2 * u, PI, TAU, 10, o, w5 + 3.0)
				ci.draw_arc(c + Vector2(2.2, yy) * u, 2.2 * u, 0.0, PI, 10, o, w5 + 3.0)
				ci.draw_arc(c + Vector2(-2.2, yy) * u, 2.2 * u, PI, TAU, 10, wc, w5)
				ci.draw_arc(c + Vector2(2.2, yy) * u, 2.2 * u, 0.0, PI, 10, wc, w5)
		"leaf":
			var g2 = Color(0.4, 0.85, 0.35)
			_poly(ci, [Vector2(-3.6, 3.6), Vector2(-3.8, -0.5), Vector2(-1.0, -3.8), Vector2(3.6, -4.2), Vector2(3.9, 0.2), Vector2(0.8, 3.4)], g2, c, u)
			ci.draw_line(c + Vector2(-3.4, 3.4) * u, c + Vector2(2.2, -2.6) * u, Color(0.15, 0.4, 0.2), maxf(2.0, u * 0.5))
		"shield":
			_poly(ci, [Vector2(-3.6, -3.8), Vector2(3.6, -3.8), Vector2(3.6, 0.4), Vector2(0, 4.7), Vector2(-3.6, 0.4)], Color(0.55, 0.65, 0.95), c, u)
			_poly(ci, [Vector2(-1.6, -2.2), Vector2(1.6, -2.2), Vector2(1.6, 0.0), Vector2(0, 1.9), Vector2(-1.6, 0.0)], Color(0.9, 0.95, 1.0), c, u)
		"diamond":
			_poly(ci, [Vector2(0, -4.8), Vector2(3.8, -0.8), Vector2(0, 4.8), Vector2(-3.8, -0.8)], Color(0.6, 0.9, 1.0), c, u)
			_poly(ci, [Vector2(0, -2.6), Vector2(1.8, -0.6), Vector2(0, 1.8), Vector2(-1.8, -0.6)], Color(0.95, 1.0, 1.0), c, u)
		"moon":
			_circ(ci, Vector2(-0.4, 0), 4.0, Color(0.85, 0.75, 1.0), c, u)
			ci.draw_circle(c + Vector2(1.6, -0.9) * u, 3.4 * u, Color(0.2, 0.15, 0.4))
		"flame":
			_poly(ci, [Vector2(0, -4.8), Vector2(2.2, -1.4), Vector2(3.4, 1.4), Vector2(1.8, 4.2), Vector2(-1.8, 4.2), Vector2(-3.4, 1.4), Vector2(-1.8, -1.0)], Color(1.0, 0.55, 0.15), c, u)
			_poly(ci, [Vector2(0, 0.0), Vector2(1.4, 2.0), Vector2(0.9, 3.6), Vector2(-0.9, 3.6), Vector2(-1.4, 2.0)], Color(1.0, 0.9, 0.35), c, u)
		"anchor":
			var ac = Color(0.7, 0.9, 1.0)
			var w3 = maxf(2.5, u * 0.9)
			ci.draw_line(c + Vector2(0, -3.0) * u, c + Vector2(0, 3.8) * u, o, w3 + 3.0)
			ci.draw_arc(c + Vector2(0, 0.8) * u, 3.6 * u, 0.15, PI - 0.15, 14, o, w3 + 3.0)
			ci.draw_line(c + Vector2(0, -3.0) * u, c + Vector2(0, 3.8) * u, ac, w3)
			ci.draw_arc(c + Vector2(0, 0.8) * u, 3.6 * u, 0.15, PI - 0.15, 14, ac, w3)
			_circ(ci, Vector2(0, -3.6), 1.1, ac, c, u)
			ci.draw_line(c + Vector2(-1.6, -1.4) * u, c + Vector2(1.6, -1.4) * u, ac, w3)
		"shuriken":
			_poly(ci, [Vector2(0, -4.8), Vector2(1.1, -1.1), Vector2(4.8, 0), Vector2(1.1, 1.1), Vector2(0, 4.8), Vector2(-1.1, 1.1), Vector2(-4.8, 0), Vector2(-1.1, -1.1)], Color(0.85, 0.88, 0.95), c, u)
			ci.draw_circle(c, 0.9 * u, Color(0.3, 0.3, 0.4))
		"bomb":
			_circ(ci, Vector2(-0.4, 1.0), 3.5, Color(0.3, 0.32, 0.4), c, u)
			ci.draw_line(c + Vector2(1.6, -1.6) * u, c + Vector2(3.0, -3.6) * u, Color(0.8, 0.65, 0.3), maxf(2.0, u * 0.7))
			ci.draw_circle(c + Vector2(3.2, -3.9) * u, 0.9 * u, Color(1.0, 0.8, 0.2))
		"swirl":
			var sc = Color(0.7, 0.85, 1.0)
			var w4 = maxf(2.5, u * 0.9)
			ci.draw_arc(c, 4.2 * u, 0.3, TAU - 0.6, 18, o, w4 + 3.0)
			ci.draw_arc(c, 2.2 * u, 3.4, TAU + 2.6, 14, o, w4 + 3.0)
			ci.draw_arc(c, 4.2 * u, 0.3, TAU - 0.6, 18, sc, w4)
			ci.draw_arc(c, 2.2 * u, 3.4, TAU + 2.6, 14, sc, w4)
		"brick":
			_poly(ci, [Vector2(-4.2, -3.0), Vector2(4.2, -3.0), Vector2(4.2, 3.0), Vector2(-4.2, 3.0)], Color(0.85, 0.5, 0.35), c, u)
			ci.draw_line(c + Vector2(-4.2, 0) * u, c + Vector2(4.2, 0) * u, o, maxf(2.0, u * 0.5))
			ci.draw_line(c + Vector2(-1.0, -3.0) * u, c + Vector2(-1.0, 0) * u, o, maxf(2.0, u * 0.5))
			ci.draw_line(c + Vector2(1.5, 0) * u, c + Vector2(1.5, 3.0) * u, o, maxf(2.0, u * 0.5))
		"star":
			var pts2 = []
			for i in 10:
				var rr = 4.8 if i % 2 == 0 else 2.0
				var aa = -PI * 0.5 + TAU * float(i) / 10.0
				pts2.append(Vector2(cos(aa), sin(aa)) * rr)
			_poly(ci, pts2, Color(1.0, 0.85, 0.2), c, u)
		"lock":
			_poly(ci, [Vector2(-3.4, -0.5), Vector2(3.4, -0.5), Vector2(3.4, 4.2), Vector2(-3.4, 4.2)], Color(0.85, 0.7, 0.3), c, u)
			ci.draw_arc(c + Vector2(0, -0.6) * u, 2.2 * u, PI, TAU, 12, o, maxf(3.0, u * 1.0) + 3.0)
			ci.draw_arc(c + Vector2(0, -0.6) * u, 2.2 * u, PI, TAU, 12, Color(0.85, 0.88, 0.95), maxf(3.0, u * 1.0))
		"dash":
			for i in 2:
				var x = -3.6 + float(i) * 3.4
				_poly(ci, [Vector2(x, -3.4), Vector2(x + 3.6, 0), Vector2(x, 3.4), Vector2(x + 1.2, 0)], Color(0.55, 0.95, 1.0), c, u)
		"burst":
			for i in 8:
				var an = TAU * float(i) / 8.0
				var t = Vector2(cos(an), sin(an))
				_poly(ci, [t * 1.6 + Vector2(-t.y, t.x) * 0.7, t * 4.8, t * 1.6 - Vector2(-t.y, t.x) * 0.7], Color(1.0, 0.8, 0.3), c, u)
			_circ(ci, Vector2.ZERO, 1.8, Color(1.0, 0.95, 0.6), c, u)
		"trap":
			for i in 4:
				var x2 = -3.6 + float(i) * 2.4
				_poly(ci, [Vector2(x2 - 1.2, 3.6), Vector2(x2, -3.0), Vector2(x2 + 1.2, 3.6)], Color(0.82, 0.84, 0.92), c, u)
			_poly(ci, [Vector2(-4.4, 3.4), Vector2(4.4, 3.4), Vector2(4.4, 4.6), Vector2(-4.4, 4.6)], Color(0.45, 0.45, 0.58), c, u)
		"boot":
			_poly(ci, [Vector2(-2.4, -4.4), Vector2(1.2, -4.4), Vector2(1.2, 0.6), Vector2(4.4, 2.2), Vector2(4.4, 4.2), Vector2(-2.4, 4.2)], Color(0.9, 0.6, 0.3), c, u)
		"drop":
			_poly(ci, [Vector2(0, -4.8), Vector2(3.0, 0.4), Vector2(2.6, 2.8), Vector2(0, 4.6), Vector2(-2.6, 2.8), Vector2(-3.0, 0.4)], Color(0.4, 0.8, 1.0), c, u)
		_:
			ci.draw_circle(c, s * 0.4, Color.WHITE)


# ---- Gadget- und Starpower-Icons: Rahmen (rund = Gadget, Raute = Starpower), Motiv nach Wirkung,
# Rahmenfarbe aus dem Namen, 1-4 Punkte als Kennzeichen, damit gleiche Wirkungen unterscheidbar bleiben ----
const GAD_MOTIF = {
	"armorgad": "shield", "backstep": "boot", "cloak": "mask", "fwddash": "dash", "pool": "drop", "push": "burst",
	"emp": "bolt", "blast": "bomb", "ring": "swirl", "traps": "trap", "haste": "speed", "hot": "flame",
	"storm": "cloud", "bulwark": "brick", "chill": "diamond", "siphon": "heart", "overdrive": "gear", "mark": "target",
	"healpulse": "heart", "reload": "gearwheel", "supercharge": "bolt", "cheesepad": "brick", "tailwhip": "wave", "acornpile": "leaf",
}
const STAR_MOTIF = {
	"dmg": "dmg", "dr": "shield", "speed": "speed", "charge": "bolt", "gadpow": "gear", "reload": "gearwheel",
	"gcd": "moon", "leech": "heart", "killheal": "skull", "lowhp": "flame",
}


static func item_motif(kind: String, item: Dictionary) -> String:
	if kind == "g":
		return String(GAD_MOTIF.get(String(item.get("type", "")), "gear"))
	return String(STAR_MOTIF.get(String(item.get("eff", "")), "star"))


static func item_hash(item: Dictionary) -> int:
	return absi(hash(String(item.get("key", "")) + String(item.get("name", ""))))


static func paint_item(ci, kind: String, item: Dictionary, c: Vector2, s: float, tint: Color = Color(0.2, 0.7, 0.35)) -> void:
	var h = item_hash(item)
	var hue = float(h % 360) / 360.0
	var rim = Color.from_hsv(hue, 0.55, 1.0)
	var u = s / 10.0
	var o = Style.OUTLINE
	if kind == "g":
		ci.draw_circle(c, s * 0.5 + 1.5, o)
		ci.draw_circle(c, s * 0.5, rim)
		ci.draw_circle(c, s * 0.5 - maxf(2.5, u * 0.6), tint.darkened(0.45))
	else:
		var pts = PackedVector2Array([c + Vector2(0, -0.54) * s, c + Vector2(0.54, 0) * s, c + Vector2(0, 0.54) * s, c + Vector2(-0.54, 0) * s])
		ci.draw_colored_polygon(pts, o)
		var pts2 = PackedVector2Array([c + Vector2(0, -0.5) * s, c + Vector2(0.5, 0) * s, c + Vector2(0, 0.5) * s, c + Vector2(-0.5, 0) * s])
		ci.draw_colored_polygon(pts2, rim)
		var pts3 = PackedVector2Array([c + Vector2(0, -0.4) * s, c + Vector2(0.4, 0) * s, c + Vector2(0, 0.4) * s, c + Vector2(-0.4, 0) * s])
		ci.draw_colored_polygon(pts3, tint.darkened(0.45))
	Glyph.paint(ci, item_motif(kind, item), c, s * 0.62)
	var n = 1 + (h / 7) % 4
	for i in n:
		var px = c + Vector2((float(i) - float(n - 1) * 0.5) * 0.17, 0.43) * s
		ci.draw_circle(px, s * 0.065 + 1.0, o)
		ci.draw_circle(px, s * 0.065, Color(1, 1, 1))
