class_name ItemIcon
extends Control
# Icon eines Gadgets (kind "g") oder einer Starpower (kind "s")

var kind = "g"
var item = {}
var tint = Color(0.2, 0.7, 0.35)


func _init(k = "g", it = {}, sz = 64.0, t = Color(0.2, 0.7, 0.35)) -> void:
	kind = k
	item = it
	tint = t
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	Glyph.paint_item(self, kind, item, size / 2.0, minf(size.x, size.y) * 0.92, tint)
