class_name Conveyor
extends StaticBody2D
## A conveyor belt bridge that carries the blob backwards. `speed` < 0 moves
## things to the left. Origin is the top-left corner of the belt.

@export var size := Vector2(700, 34)
@export var speed := -220.0

const BELT := Color("3a3f4b")
const BELT_LIGHT := Color("565c6b")
const ARROW := Color("ffd166")
const ROLLER := Color("c9ced8")

var _t := 0.0


func _ready() -> void:
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	cs.shape = rect
	cs.position = size * 0.5
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	constant_linear_velocity = Vector2(speed, 0)
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	physics_material_override = mat
	set_meta("surface", 0)
	collision_layer = 1
	collision_mask = 0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var r := size.y * 0.5
	# frame under the belt
	draw_rect(Rect2(r, size.y * 0.5, size.x - r * 2.0, size.y * 0.7), Color("4a3a66"))
	# belt: a long rounded loop
	draw_rect(Rect2(r, 0, size.x - r * 2.0, size.y), BELT)
	draw_circle(Vector2(r, r), r, BELT)
	draw_circle(Vector2(size.x - r, r), r, BELT)
	draw_line(Vector2(r, 3), Vector2(size.x - r, 3), BELT_LIGHT, 3.0)
	# rollers
	for x: float in [r, size.x - r]:
		draw_circle(Vector2(x, r), r * 0.55, ROLLER)
		var a := _t * speed / (r * 0.55)
		draw_line(Vector2(x, r), Vector2(x, r) + Vector2.from_angle(a) * r * 0.5, BELT, 3.0)
	# chevrons moving with the belt
	var dir := signf(speed)
	var spacing := 60.0
	var off := fposmod(_t * speed, spacing)
	var x0 := r + off
	while x0 < size.x - r - 10.0:
		var c := Vector2(x0, r)
		var pts := PackedVector2Array([c + Vector2(8 * dir, 0), c + Vector2(-6 * dir, -9), c + Vector2(-6 * dir, 9)])
		draw_colored_polygon(pts, Color(ARROW, 0.85))
		x0 += spacing
