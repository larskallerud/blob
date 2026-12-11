class_name StarRow
extends Control
## Three stars; `filled` of them light up one by one (gold = 3, silver = 2, bronze = 1).

var filled := 0
var _shown := [0.0, 0.0, 0.0]


func _init(count: int = 0) -> void:
	filled = count
	custom_minimum_size = Vector2(250, 84)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for i in 3:
		if i < filled:
			var tw := create_tween()
			tw.tween_interval(0.25 + i * 0.28)
			tw.tween_method(func(v: float) -> void:
				_shown[i] = v
				queue_redraw(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func() -> void: AudioManager.play("coin", -8.0, 0.0, 0.8 + i * 0.15))


func _draw() -> void:
	var c := size * 0.5
	for i in 3:
		var p := c + Vector2((i - 1) * 80.0, -14.0 if i == 1 else 0.0)
		var r := 38.0 if i == 1 else 32.0
		_star(p, r, Color(0.1, 0.14, 0.28, 0.25), Color(0.1, 0.14, 0.28, 0.25), Color(0.1, 0.14, 0.28, 0.35))
		var s: float = _shown[i]
		if s > 0.0:
			_star(p, r * s, Color("ffe066"), Color("f5a623"), Color("a35a00"))


func _star(p: Vector2, r: float, top: Color, bottom: Color, outline: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.47
		var q := p + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * rr
		pts.append(q)
		cols.append(top.lerp(bottom, clampf((q.y - (p.y - r)) / (2.0 * r), 0.0, 1.0)))
	draw_polygon(pts, cols)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, outline, maxf(2.0, r * 0.08), true)
	if top.a > 0.5:
		draw_circle(p + Vector2(-r * 0.22, -r * 0.25), r * 0.12, Color(1, 1, 1, 0.7))
