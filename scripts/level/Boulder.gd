class_name Boulder
extends RigidBody2D
## A big rolling ball sent down a slope by a BoulderDropper.

var radius := 40.0
var despawn_x := -INF
var _life := 0.0


func _ready() -> void:
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	mass = 2.5
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	mat.bounce = 0.15
	physics_material_override = mat
	collision_layer = 1
	collision_mask = 1
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	set_meta("surface", 0)


func _physics_process(delta: float) -> void:
	_life += delta
	if global_position.x < despawn_x or _life > 9.0:
		queue_free()


func _draw() -> void:
	var r := radius
	draw_circle(Vector2(3, 4), r, Color("6a5a7a"))
	draw_circle(Vector2.ZERO, r, Color("9b8fb5"))
	draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color("b3a8cb"))
	for p in [Vector2(0.35, 0.2), Vector2(-0.2, 0.45), Vector2(0.1, -0.55)]:
		draw_circle(p * r, r * 0.12, Color("7d7096"))
	draw_arc(Vector2.ZERO, r - 2, 0, TAU, 32, Color("4a3a66"), 3.0, true)
