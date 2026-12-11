class_name CrumbleTile
extends StaticBody2D
## A tile that shakes when the blob lands on it, then falls away and comes
## back a few seconds later. Origin is the top-left corner.

@export var size := Vector2(116, 30)
@export var shake_time := 0.55
@export var return_time := 3.5

const TOP := Color("ff9ecb")
const SIDE := Color("d4609a")
const DOTS := Color(1, 1, 1, 0.45)

enum State { IDLE, SHAKING, FALLEN }
var state := State.IDLE
var _timer := 0.0
var _shape: CollisionShape2D
var _sensor: Area2D
var _drop := 0.0


func _ready() -> void:
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = size * 0.5
	add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	set_meta("surface", 0)
	collision_layer = 1
	collision_mask = 0
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	_sensor.monitorable = false
	var s := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(size.x, 14)
	s.shape = sr
	s.position = Vector2(size.x * 0.5, -6)
	_sensor.add_child(s)
	add_child(_sensor, false, Node.INTERNAL_MODE_FRONT)
	_sensor.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body is Player and state == State.IDLE:
		state = State.SHAKING
		_timer = shake_time


func _physics_process(delta: float) -> void:
	match state:
		State.SHAKING:
			_timer -= delta
			if _timer <= 0.0:
				state = State.FALLEN
				_timer = return_time
				_drop = 0.0
				_shape.set_deferred("disabled", true)
		State.FALLEN:
			_timer -= delta
			_drop += delta
			if _timer <= 0.0:
				state = State.IDLE
				_shape.set_deferred("disabled", false)
	queue_redraw()


func _draw() -> void:
	var off := Vector2.ZERO
	var alpha := 1.0
	match state:
		State.SHAKING:
			off = Vector2(sin(_timer * 90.0) * 3.0, cos(_timer * 70.0) * 1.5)
		State.FALLEN:
			off = Vector2(0, 0.5 * 1800.0 * _drop * _drop)
			alpha = clampf(1.0 - _drop * 1.5, 0.0, 1.0)
			if alpha <= 0.0:
				# fading back in just before it returns
				if _timer < 0.4:
					draw_rect(Rect2(Vector2.ZERO, size), Color(TOP, 0.4 * (1.0 - _timer / 0.4)))
				return
	var r := Rect2(off, size)
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size - Vector2(0, 6)), Color(SIDE, alpha))
	draw_rect(Rect2(r.position, r.size - Vector2(0, 8)), Color(TOP, alpha))
	for i in 4:
		draw_circle(r.position + Vector2(14 + i * (size.x - 28) / 3.0, 11), 3.0, Color(DOTS, DOTS.a * alpha))
	if state == State.SHAKING:
		# cracks
		var c := Color(SIDE.darkened(0.3), alpha)
		draw_polyline(PackedVector2Array([r.position + Vector2(size.x * 0.3, 0), r.position + Vector2(size.x * 0.38, 10), r.position + Vector2(size.x * 0.32, 20)]), c, 2.0)
		draw_polyline(PackedVector2Array([r.position + Vector2(size.x * 0.7, 0), r.position + Vector2(size.x * 0.62, 12), r.position + Vector2(size.x * 0.7, 22)]), c, 2.0)
