class_name Santa
extends Node2D
## Santa in his sleigh, pulled by three reindeer, flying across the Christmas sky.
## Drawn facing right; LevelBackground moves it.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var red := Color("d93a3a")
	var dark_red := Color("a82a32")
	var gold := Color("f2c230")
	var white := Color("ffffff")
	var brown := Color("8a5a3a")
	var dark := Color("4a3328")
	# reindeer in a line in front of the sleigh, each bobbing a little
	var lead := Vector2.ZERO
	for i in 3:
		var p := Vector2(110 + i * 62, -18 + sin(_t * 6.0 + i * 1.3) * 4)
		_reindeer(p, brown, dark, i == 2)
		lead = p
	# reins from the sleigh to the reindeer
	draw_line(Vector2(18, -26), Vector2(96, -24 + sin(_t * 6.0) * 4), dark, 1.5, true)
	draw_line(Vector2(96, -24), lead + Vector2(-14, -6), Color(dark, 0.7), 1.2, true)
	# sack of presents behind Santa
	draw_circle(Vector2(-38, -34), 18, Color("7a5a3a"))
	draw_circle(Vector2(-32, -46), 10, Color("8f6a46"))
	draw_rect(Rect2(-30, -54, 6, 6), Color("3fae6a"))
	# Santa
	draw_circle(Vector2(-4, -36), 15, red)              # body
	draw_circle(Vector2(4, -50), 8, Color("f6c9a8"))    # face
	draw_circle(Vector2(8, -44), 7, white)              # beard
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -54), Vector2(12, -54), Vector2(-10, -68)]), red)  # hat
	draw_rect(Rect2(-6, -57, 20, 4), white)
	draw_circle(Vector2(-11, -68), 3.5, white)
	draw_line(Vector2(6, -36), Vector2(18, -28), red, 5, true)  # arm holding the reins
	# sleigh
	var body := PackedVector2Array([Vector2(-58, -30), Vector2(24, -30), Vector2(34, -40),
		Vector2(40, -36), Vector2(30, -12), Vector2(-50, -12), Vector2(-62, -22)])
	draw_colored_polygon(body, red)
	draw_line(Vector2(-58, -30), Vector2(24, -30), dark_red, 3)
	draw_line(Vector2(-54, -20), Vector2(26, -20), gold, 2.5)
	# runner
	draw_line(Vector2(-46, -12), Vector2(-44, -4), gold, 2.5)
	draw_line(Vector2(18, -12), Vector2(16, -4), gold, 2.5)
	draw_line(Vector2(-60, -4), Vector2(38, -4), gold, 3, true)
	draw_arc(Vector2(38, -10), 6, -PI * 0.5, PI * 0.5, 8, gold, 3, true)


func _reindeer(p: Vector2, brown: Color, dark: Color, rudolph: bool) -> void:
	var gallop := sin(_t * 9.0 + p.x) * 0.5
	# legs
	for lx: float in [-10.0, 10.0]:
		var a := gallop if lx > 0 else -gallop
		draw_line(p + Vector2(lx, 4), p + Vector2(lx, 4) + Vector2.from_angle(PI * 0.5 + a) * 14, dark, 3, true)
	_oval(p, Vector2(17, 8), brown)                        # body
	draw_line(p + Vector2(12, -2), p + Vector2(18, -14), brown, 6, true)  # neck
	_oval(p + Vector2(22, -16), Vector2(7, 5), brown)      # head
	draw_circle(p + Vector2(29, -15), 3, Color("e0443a") if rudolph else dark)  # nose
	draw_circle(p + Vector2(-16, -3), 3, Color("f3e6d6"))  # tail
	# antlers
	draw_polyline(PackedVector2Array([p + Vector2(19, -20), p + Vector2(16, -30), p + Vector2(11, -34)]), dark, 2, true)
	draw_line(p + Vector2(17, -27), p + Vector2(22, -32), dark, 2, true)


func _oval(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(c + Vector2(cos(TAU * i / 16.0) * r.x, sin(TAU * i / 16.0) * r.y))
	draw_colored_polygon(pts, col)
