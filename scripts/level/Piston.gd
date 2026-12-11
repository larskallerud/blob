class_name Piston
extends AnimatableBody2D
## A floor block that shoots up, holds, and sinks back. Origin is the top
## centre when lowered (flush with the ground around it).

@export var width := 96.0
@export var rise := 130.0
@export var period := 2.6
@export_range(0.0, 1.0) var phase := 0.0

const DEPTH := 600.0
const TOP := Color("6cc8ff")
const SIDE := Color("2f7fd6")
const WARN := Color("ffd166")

var _origin := Vector2.ZERO
var _t := 0.0
var _k := 0.0


func _ready() -> void:
	_origin = position
	sync_to_physics = true
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, DEPTH)
	cs.shape = rect
	cs.position = Vector2(0, DEPTH * 0.5)
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	physics_material_override = mat
	set_meta("surface", 0)
	collision_layer = 1
	collision_mask = 0


## 0 = down, 1 = fully up, for a point `u` (0..1) in the cycle.
static func height_at(u: float) -> float:
	if u < 0.12:
		return ease(u / 0.12, 0.4)        # shoots up
	if u < 0.42:
		return 1.0                         # holds
	if u < 0.72:
		return 1.0 - (u - 0.42) / 0.3      # sinks slowly
	return 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	var u := fposmod(_t / period + phase, 1.0)
	_k = height_at(u)
	position = _origin + Vector2(0, -rise * _k)
	queue_redraw()


func _draw() -> void:
	var w := width
	var up := rise * _k
	draw_rect(Rect2(-w * 0.5, 0, w, up + 40.0), SIDE)
	draw_rect(Rect2(-w * 0.5, 0, w, 14), TOP)
	draw_line(Vector2(-w * 0.5 + 4, 3), Vector2(w * 0.5 - 4, 3), Color(1, 1, 1, 0.6), 3.0)
	# warning stripes on the shaft
	var y := 22.0
	while y < up + 20.0:
		draw_line(Vector2(-w * 0.5 + 6, y + 8), Vector2(-w * 0.5 + 18, y), WARN, 4.0)
		draw_line(Vector2(w * 0.5 - 18, y + 8), Vector2(w * 0.5 - 6, y), WARN, 4.0)
		y += 18.0
