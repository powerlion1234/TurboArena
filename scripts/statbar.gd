class_name StatBar
extends Control
# Balken mit Icon fuer die Brawler-Werte in der Lobby

var glyph = "heart"
var bar_color = Color(0.4, 0.9, 0.4)
var ratio = 0.5:
	set(v):
		ratio = v
		queue_redraw()


func _init(g = "heart", c = Color(0.4, 0.9, 0.4)) -> void:
	glyph = g
	bar_color = c
	custom_minimum_size = Vector2(320, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	Glyph.paint(self, glyph, Vector2(20, size.y * 0.5), 32)
	var bx = 52.0
	var bw = size.x - bx - 4.0
	var bh = 22.0
	var by = (size.y - bh) * 0.5
	draw_rect(Rect2(bx, by, bw, bh), Style.OUTLINE)
	draw_rect(Rect2(bx + 3, by + 3, bw - 6, bh - 6), Color(0.22, 0.18, 0.42))
	var fw = (bw - 6.0) * clampf(ratio, 0.0, 1.0)
	draw_rect(Rect2(bx + 3, by + 3, fw, bh - 6), bar_color)
	draw_rect(Rect2(bx + 3, by + 3, fw, (bh - 6) * 0.4), bar_color.lightened(0.3))
