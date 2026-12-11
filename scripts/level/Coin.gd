class_name Coin
extends Area2D
## A coin on the course. Touching it collects it (counted when you finish).
## Spins gently and pops when collected.

signal collected(coin: Coin)

const RADIUS := 13.0

var _t := 0.0
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS + 4.0
	cs.shape = circle
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	_t = position.x * 0.01
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if _taken or not body is Player:
		return
	var level := get_parent().get_parent() as Level
	if level and not level.coins_enabled:
		return
	_taken = true
	collected.emit(self)
	set_deferred("monitoring", false)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:y", position.y - 40.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_property(self, "scale", Vector2(1.5, 1.5), 0.35)
	tw.chain().tween_callback(hide)


func is_taken() -> bool:
	return _taken


func _draw() -> void:
	var squash := absf(cos(_t * 2.6))
	draw_coin(self, Vector2(0, sin(_t * 3.0) * 2.0), RADIUS, maxf(squash, 0.18))


## Draws a coin at `center`; `width` 0..1 squeezes it horizontally (spinning).
static func draw_coin(ci: CanvasItem, center: Vector2, r: float, width: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(center + Vector2(cos(a) * r * width, sin(a) * r))
		inner.append(center + Vector2(cos(a) * r * 0.68 * width, sin(a) * r * 0.68))
	ci.draw_colored_polygon(pts, Color("d98c0b"))
	var face := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		face.append(center + Vector2(cos(a) * r * 0.86 * width, sin(a) * r * 0.86 - r * 0.06))
	ci.draw_colored_polygon(face, Color("ffc93c"))
	ci.draw_colored_polygon(inner, Color("ffdc6e"))
	if width > 0.5:
		ci.draw_line(center + Vector2(-r * 0.25 * width, -r * 0.45), center + Vector2(-r * 0.25 * width, r * 0.3), Color(1, 1, 1, 0.75), 2.5)
