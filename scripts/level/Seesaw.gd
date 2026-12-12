class_name Seesaw
extends AnimatableBody2D
## A plank over a pit that tips towards whichever side the blob is on, and
## slowly levels out again. Origin is the pivot (middle of the plank top).

@export var length := 420.0
@export var thickness := 26.0
@export var max_angle_deg := 30.0
@export var tip_strength := 0.14
@export var spring := 2.2
@export var damping := 2.6

const TOP := Color("9be65f")
const SIDE := Color("43b22f")
const POST := Color("4a3a66")

var _angle := 0.0
var _vel := 0.0
var _sensor: Area2D
var _base := Vector2.ZERO


func _ready() -> void:
	_base = position
	sync_to_physics = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(length, thickness)
	cs.shape = rect
	cs.position = Vector2(0, thickness * 0.5)
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.35
	physics_material_override = mat
	set_meta("surface", 0)
	collision_layer = 1
	collision_mask = 0
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	_sensor.monitorable = false
	var s := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(length, 50)
	s.shape = sr
	s.position = Vector2(0, -22)
	_sensor.add_child(s)
	add_child(_sensor, false, Node.INTERNAL_MODE_FRONT)


func _physics_process(delta: float) -> void:
	var torque := 0.0
	for b in _sensor.get_overlapping_bodies():
		if b is Player:
			torque += (b.global_position.x - global_position.x) * tip_strength
	_vel += (torque - spring * _angle - damping * _vel) * delta
	_angle += _vel * delta
	var lim := deg_to_rad(max_angle_deg)
	if absf(_angle) > lim:
		_angle = clampf(_angle, -lim, lim)
		_vel = 0.0
	rotation = _angle
	queue_redraw()


func _draw() -> void:
	# the post does not tip: undo the rotation for it
	draw_set_transform(Vector2.ZERO, -rotation)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 10), Vector2(14, 10), Vector2(30, 420), Vector2(-30, 420)]), POST)
	draw_set_transform(Vector2.ZERO, 0.0)
	var h := length * 0.5
	draw_rect(Rect2(-h, 6, length, thickness - 6), SIDE)
	draw_rect(Rect2(-h, 0, length, thickness - 8), TOP)
	draw_line(Vector2(-h + 4, 3), Vector2(h - 4, 3), Color(1, 1, 1, 0.6), 3.0)
	draw_circle(Vector2(0, thickness * 0.5), 9.0, POST)
