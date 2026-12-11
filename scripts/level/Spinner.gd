@tool
class_name Spinner
extends AnimatableBody2D
## A rotating bar (windmill) obstacle. Pushes the blob around; time it right.

@export var arm_length: float = 150.0:
	set(value):
		arm_length = value
		_rebuild()
@export var arm_count: int = 2:
	set(value):
		arm_count = maxi(1, value)
		_rebuild()
@export var thickness: float = 22.0
## Radians per second (negative = counter-clockwise).
@export var speed: float = 1.4
@export var start_angle: float = 0.0

const ARM := Color("ff6b6b")
const ARM_DARK := Color("c94a5a")
const HUB := Color("4a3a66")

var _t := 0.0


func _ready() -> void:
	sync_to_physics = true
	rotation = start_angle
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children(true):
		if c is CollisionShape2D:
			c.queue_free()
	for i in arm_count:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(arm_length, thickness)
		cs.shape = rect
		var a := TAU * i / arm_count
		cs.rotation = a
		cs.position = Vector2(arm_length * 0.5, 0).rotated(a)
		add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.4
	mat.bounce = 0.3
	physics_material_override = mat
	collision_layer = 1
	collision_mask = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	rotation = start_angle + speed * _t


func _draw() -> void:
	for i in arm_count:
		var a := TAU * i / arm_count
		var dir := Vector2.RIGHT.rotated(a)
		var side := dir.orthogonal() * thickness * 0.5
		var tip := dir * arm_length
		draw_colored_polygon(PackedVector2Array([side, tip + side, tip - side, -side]), ARM)
		draw_circle(tip, thickness * 0.5, ARM)
		draw_line(side * 0.4 + dir * 10.0, tip + side * 0.4, Color(1, 1, 1, 0.35), 4.0, true)
		draw_line(-side, tip - side, ARM_DARK, 3.0, true)
	draw_circle(Vector2.ZERO, thickness * 0.85, HUB)
	draw_circle(Vector2.ZERO, thickness * 0.35, Color("ffd166"))
