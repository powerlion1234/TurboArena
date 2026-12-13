class_name MapThumb
extends Control
# Vorschaubild einer Arena: Farben der Welt plus echter Grundriss (Wände, Kisten, Büsche, Wasser)

var theme_id = "dust"
var mode = "solo"


func setup(id: String, m: String) -> void:
	theme_id = id
	mode = m
	queue_redraw()


func _draw() -> void:
	var sz = minf(size.x, size.y)
	var o = Vector2((size.x - sz) * 0.5, (size.y - sz) * 0.5)
	var r = Rect2(o, Vector2(sz, sz))
	if theme_id == "random":
		_draw_random(r)
		return
	var t = MapDefs.theme(theme_id)
	draw_rect(r, t["ground_a"])
	var cells = 8
	var cs = sz / float(cells)
	for i in cells:
		for j in cells:
			if (i + j) % 2 == 1:
				draw_rect(Rect2(o + Vector2(i, j) * cs, Vector2(cs, cs)), t["ground_b"])
	var lay = MapDefs.layout(theme_id, mode)
	var k = sz / 50.0
	var c0 = o + Vector2(sz, sz) * 0.5
	for w in lay["w"]:
		_ellipse(c0 + Vector2(float(w[0]), float(w[1])) * k, Vector2(float(w[2]), float(w[3])) * k, Color(0.35, 0.7, 0.9))
	for b in lay["b"]:
		draw_circle(c0 + Vector2(float(b[0]), float(b[1])) * k, 2.3 * k, Color(t["bush"]))
	for c in lay["c"]:
		var p = c0 + Vector2(float(c[0]), float(c[1])) * k
		draw_rect(Rect2(p - Vector2(1.0, 1.0) * k, Vector2(2.7, 2.7) * k), Color(t["crate"]))
	var rocks = t["rocks"]
	var i2 = 0
	for rc in lay["r"]:
		var p2 = c0 + Vector2(float(rc[0]), float(rc[1])) * k
		var rs = Vector2(float(rc[2]), float(rc[3])) * k
		var col = Color(rocks[i2 % rocks.size()])
		i2 += 1
		draw_rect(Rect2(p2 - rs * 0.5, rs), col)
		draw_rect(Rect2(p2 - rs * 0.5, rs), Color(0.07, 0.04, 0.14, 0.9), false, 1.5)
	draw_rect(r, Style.OUTLINE, false, 5.0)
	draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color(t["border"]), false, 4.0)


func _draw_random(r: Rect2) -> void:
	var cols = []
	for id in MapDefs.IDS:
		cols.append(Color(MapDefs.theme(id)["ground_a"]))
	var h = r.size.x / 5.0
	for i in 5:
		draw_rect(Rect2(r.position + Vector2(h * i, 0), Vector2(h + 1.0, r.size.y)), cols[i])
	draw_rect(r, Style.OUTLINE, false, 5.0)
	var f = ThemeDB.fallback_font
	draw_string(f, r.position + Vector2(0, r.size.y * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(r.size.y * 0.8), Color(1, 1, 1))


func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in 20:
		var a = TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	draw_colored_polygon(pts, col)
