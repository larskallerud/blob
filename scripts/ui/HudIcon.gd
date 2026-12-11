class_name HudIcon
extends Control
## Vector icons for the round HUD buttons (no icon font needed).

enum Kind { PAUSE, RESTART }

var kind: int = Kind.PAUSE
const COL := Color.WHITE


func _draw() -> void:
	var c := size * 0.5
	match kind:
		Kind.PAUSE:
			draw_rect(Rect2(c + Vector2(-9, -11), Vector2(6, 22)), COL)
			draw_rect(Rect2(c + Vector2(3, -11), Vector2(6, 22)), COL)
		Kind.RESTART:
			var r := 11.0
			draw_arc(c + Vector2(0, -2), r, deg_to_rad(-60), deg_to_rad(250), 24, COL, 3.5, true)
			var tip := c + Vector2(0, -2) + Vector2.RIGHT.rotated(deg_to_rad(-60)) * r
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-7, -5), tip + Vector2(4, -6), tip + Vector2(1, 5)]), COL)
