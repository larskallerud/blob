class_name TrailPreview
extends Control
## A trail from the shop: the equipped ball zooming along with the trail behind it.

var trail := "classic"
var _t := 0.0


func _init(id: String = "classic", px := Vector2(146, 84)) -> void:
	trail = id
	custom_minimum_size = px
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var save := get_node_or_null("/root/SaveManager")
	var ball: String = save.get_equipped("ball") if save else "coral"
	var col := Catalog.ball_color(ball)
	var r := size.y * 0.24
	var head := Vector2(size.x - r * 1.4, size.y * 0.5)
	var n := 9
	for i in range(n, 0, -1):
		var f := float(i) / n
		var p := head - Vector2(f * (size.x - r * 2.4), sin(_t * 6.0 - f * 5.0) * 6.0 * f)
		var rr := r * (1.0 - f * 0.65)
		match trail:
			"stardust":
				var a := 1.0 - f
				var c := Color(1, 0.86 + 0.14 * f, 0.4 + 0.6 * f, a)
				var rot := _t * 3.0 + i
				_star(p + Vector2(0, sin(i * 2.3) * 8.0), rr * 0.9, rot, c)
			"rainbow":
				draw_circle(p, rr, Color.from_hsv(fmod(f * 0.85 + _t * 0.2, 1.0), 0.75, 1.0, 0.8 - f * 0.5))
			_:
				draw_circle(p, rr, Color(col.lightened(0.25), 0.5 * (1.0 - f) + 0.08))
	draw_set_transform(head)
	BlobVisual.draw_blob(self, r / 1.2 * 1.15, col, Vector2(0.6, 0), 0.0, Catalog.ball_special(ball), _t)
	draw_set_transform(Vector2.ZERO)


func _star(c: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := rot + k * PI / 4.0
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.32))
	draw_colored_polygon(pts, col)
