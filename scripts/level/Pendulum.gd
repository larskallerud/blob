@tool
class_name Pendulum
extends AnimatableBody2D
## A swinging hammer hanging from the node's position.

@export var length: float = 280.0:
	set(value):
		length = value
		_rebuild()
@export var bob_radius: float = 36.0:
	set(value):
		bob_radius = value
		_rebuild()
@export_range(0.0, 85.0) var amplitude_deg: float = 55.0
@export var period: float = 2.6
@export_range(0.0, 1.0) var phase: float = 0.0

const ROD := Color("4a3a66")
const BOB := Color("5c6bc0")
const BOB_LIGHT := Color("8f9cf0")

var _t := 0.0


func _ready() -> void:
	sync_to_physics = true
	_rebuild()
	_apply_rotation()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children(true):
		if c is CollisionShape2D:
			c.queue_free()
	var bob := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = bob_radius
	bob.shape = circle
	bob.position = Vector2(0, length)
	add_child(bob, false, Node.INTERNAL_MODE_FRONT)
	var rod := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, length - bob_radius)
	rod.shape = rect
	rod.position = Vector2(0, (length - bob_radius) * 0.5)
	add_child(rod, false, Node.INTERNAL_MODE_FRONT)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.3
	mat.bounce = 0.5
	physics_material_override = mat
	collision_layer = 1
	collision_mask = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_apply_rotation()


func _apply_rotation() -> void:
	rotation = deg_to_rad(amplitude_deg) * sin(TAU * (_t / period + phase))


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2(0, length), ROD, 6.0, true)
	draw_circle(Vector2.ZERO, 10.0, ROD)
	draw_circle(Vector2(0, length), bob_radius, BOB)
	draw_circle(Vector2(-bob_radius * 0.25, length - bob_radius * 0.25), bob_radius * 0.55, BOB_LIGHT.lerp(BOB, 0.4))
	draw_circle(Vector2(-bob_radius * 0.35, length - bob_radius * 0.4), bob_radius * 0.22, Color(1, 1, 1, 0.5))
