class_name BoulderDropper
extends Node2D
## Sends a big ball rolling left down the slope every `interval` seconds.
## Timed from when the level loads, so every attempt is the same.

@export var interval := 2.4
@export var radius := 40.0
@export var phase := 0.0
@export var despawn_x := -INF

var _t := 0.0
var _next := 0.0


func _ready() -> void:
	_next = interval * phase


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= _next:
		_next += interval
		var b := Boulder.new()
		b.radius = radius
		b.despawn_x = despawn_x
		b.position = Vector2(0, -radius)
		b.linear_velocity = Vector2(-140, 0)
		b.angular_velocity = -3.0
		add_child(b)


func _draw() -> void:
	# a dark hatch the balls come out of
	draw_rect(Rect2(-30, -radius * 2.0 - 30, 90, radius * 2.0 + 30), Color("4a3a66"))
	draw_circle(Vector2(-30, -radius), radius + 6, Color("2b2140"))
