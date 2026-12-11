class_name MenuGround
extends Control
## Strip of ground at the bottom of the menu screen, in the chosen world's colours.

var biome: String = ""


func _draw() -> void:
	var pal := Biome.ground(biome if biome != "" else Biome.current(), TerrainBlock.Surface.NORMAL)
	var y := size.y * 0.86
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(Vector2(0, y))
	pts.append(Vector2(size.x, y))
	pts.append(Vector2(size.x, size.y))
	pts.append(Vector2(0, size.y))
	var top: Color = pal["top"]
	var bottom: Color = (pal["top"] as Color).lerp(pal["bottom"], 0.45)
	cols.append_array([top, top, bottom, bottom])
	draw_polygon(pts, cols)
	draw_line(Vector2(0, y + 9), Vector2(size.x, y + 9), pal["rim_dark"], 10.0)
	draw_line(Vector2(0, y + 4), Vector2(size.x, y + 4), pal["rim"], 12.0)
	draw_line(Vector2(0, y), Vector2(size.x, y), pal["rim_light"], 3.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
