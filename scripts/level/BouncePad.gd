@tool
class_name BouncePad
extends StaticBody2D
## Springy pad that launches the blob along the pad's up direction.
## Rotate the node to aim it. The Player reads the "surface" and
## "bounce_speed" metadata from the contact, which makes the launch strength
## reliable regardless of how the blob arrives.

@export var width: float = 110.0:
	set(value):
		width = value
		_rebuild()
@export var bounce_speed: float = 1500.0:
	set(value):
		bounce_speed = value
		_rebuild()

const PAD := Color("ff5fa2")
const PAD_LIGHT := Color("ffa6cc")
const BASE := Color("4a3a66")
const SPRING := Color("e8e2f4")

var _compress := 0.0
var _cooldown := 0.0
var _shape_node: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape_node == null:
		_shape_node = CollisionShape2D.new()
		add_child(_shape_node, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 10.0)
	_shape_node.shape = rect
	_shape_node.position = Vector2(0, -5.0)
	set_meta("surface", 2)  # Player.Surface.BOUNCY
	set_meta("bounce_speed", bounce_speed)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.6
	mat.bounce = 0.0
	physics_material_override = mat
	collision_layer = 1
	collision_mask = 0
	queue_redraw()


## Called by the Player when it touches the pad.
func trigger() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.3
	_compress = 1.0
	if not Engine.is_editor_hint():
		AudioManager.play_boing(1.0)
		AudioManager.play("whoosh", -6.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _compress > 0.0:
		_compress = maxf(0.0, _compress - delta * 4.0)
		queue_redraw()


## World-space launch direction (the pad's "up").
func get_launch_vector() -> Vector2:
	return Vector2.UP.rotated(global_rotation)


func _draw() -> void:
	var w := width
	# pad pops up on its springs when triggered, then settles back flush
	var extend := sin(_compress * PI) * 18.0
	var top := -10.0 - extend
	draw_rect(Rect2(-w * 0.5 - 6, -6, w + 12, 16), BASE)
	if extend > 1.0:
		for sx in [-w * 0.3, 0.0, w * 0.3]:
			var pts := PackedVector2Array()
			var segs := 6
			for i in segs + 1:
				var t := float(i) / segs
				var x: float = sx + (5.0 if i % 2 == 0 else -5.0) * (0.0 if i == 0 or i == segs else 1.0)
				pts.append(Vector2(x, lerpf(-6.0, top + 4.0, t)))
			draw_polyline(pts, SPRING, 3.0, true)
	draw_rect(Rect2(-w * 0.5, top, w, 9.0), PAD)
	draw_line(Vector2(-w * 0.5 + 4, top + 2.0), Vector2(w * 0.5 - 4, top + 2.0), PAD_LIGHT, 3.0, true)
	# chevrons hinting at the launch direction
	for i in 3:
		var y := top - 18.0 - i * 13.0
		var a := 0.65 - i * 0.18
		draw_polyline(PackedVector2Array([Vector2(-11, y + 7), Vector2(0, y), Vector2(11, y + 7)]), Color(PAD, a), 3.5, true)
