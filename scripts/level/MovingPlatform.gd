@tool
class_name MovingPlatform
extends AnimatableBody2D
## Platform that glides back and forth between its start position and
## start + travel. Driven by time since the level was loaded, so every
## restart behaves identically.

@export var size: Vector2 = Vector2(180, 26):
	set(value):
		size = value
		_rebuild()
@export var travel: Vector2 = Vector2(300, 0):
	set(value):
		travel = value
		queue_redraw()
@export var period: float = 4.0
@export_range(0.0, 1.0) var phase: float = 0.0

const TOP := Color("ffd166")
const SIDE := Color("e0a930")
const STRIPE := Color("4a3a66")

var _origin := Vector2.ZERO
var _t := 0.0
var _shape_node: CollisionShape2D


func _ready() -> void:
	_origin = position
	sync_to_physics = true
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape_node == null:
		_shape_node = CollisionShape2D.new()
		add_child(_shape_node, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape_node.shape = rect
	_shape_node.position = Vector2(0, size.y * 0.5)
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	physics_material_override = mat
	set_meta("surface", 0)
	collision_layer = 1
	collision_mask = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	var k := 0.5 - 0.5 * cos(TAU * (_t / period + phase))
	position = _origin + travel * k


func _draw() -> void:
	var r := Rect2(-size.x * 0.5, 0, size.x, size.y)
	draw_rect(Rect2(r.position + Vector2(0, 6), r.size), SIDE)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y - 6)), TOP)
	# hazard stripes on the side
	var x := r.position.x + 8.0
	while x < r.end.x - 10.0:
		draw_line(Vector2(x, r.end.y - 3), Vector2(x + 10, r.end.y - 9), STRIPE, 3.0, true)
		x += 20.0
	draw_line(r.position + Vector2(4, 3), Vector2(r.end.x - 4, r.position.y + 3), Color(1, 1, 1, 0.6), 3.0, true)
	if Engine.is_editor_hint():
		# show the travel path in the editor
		draw_line(Vector2.ZERO, travel, Color(1, 1, 0, 0.6), 2.0)
		draw_rect(Rect2(r.position + travel, r.size), Color(1, 1, 0, 0.25))
	else:
		# little arrows hinting at the movement direction
		var dir := travel.normalized()
		for s in [-1.0, 1.0]:
			var c := Vector2(s * (size.x * 0.5 + 16.0), size.y * 0.5)
			var d: Vector2 = dir * s
			draw_colored_polygon(PackedVector2Array([c + d * 7, c - d * 4 + d.orthogonal() * 6, c - d * 4 - d.orthogonal() * 6]), Color(TOP, 0.55))
