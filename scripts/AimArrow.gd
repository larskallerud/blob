class_name AimArrow
extends Node2D
## Discreet arrow shown while swiping: direction + strength preview.
## White = full swipe on the ground, yellow = weaker air nudge,
## grey = nothing available right now (the swipe will be buffered).

enum Mode { FULL, AIR, NONE }

const START := 26.0
const MIN_LEN := 30.0
const MAX_LEN := 120.0

var _dir := Vector2.ZERO
var _power := 0.0
var _mode: int = Mode.FULL
var _shown := 0.0
var _target_shown := 0.0


func set_aim(direction: Vector2, power: float, mode: int) -> void:
	_dir = direction
	_power = power
	_mode = mode
	_target_shown = 1.0 if power > 0.0 else 0.0


func hide_aim() -> void:
	_target_shown = 0.0


func _process(delta: float) -> void:
	global_rotation = 0.0
	_shown = move_toward(_shown, _target_shown, delta * 9.0)
	if _shown > 0.0 or _target_shown > 0.0:
		queue_redraw()


func _draw() -> void:
	if _shown <= 0.01 or _dir == Vector2.ZERO:
		return
	var col: Color
	match _mode:
		Mode.FULL:
			col = Color(1, 1, 1)
		Mode.AIR:
			col = Color("ffe066")
		_:
			col = Color(0.75, 0.78, 0.85)
	var power := _power * (0.55 if _mode == Mode.AIR else 1.0)
	var length := lerpf(MIN_LEN, MAX_LEN, power)
	var a := _shown * 0.85
	var from := _dir * START
	var to := _dir * (START + length)
	var side := _dir.orthogonal()

	# soft dark backing for contrast on bright skies
	draw_line(from, to - _dir * 6.0, Color(0.1, 0.12, 0.25, 0.25 * a), 10.0, true)
	draw_line(from, to - _dir * 6.0, Color(col, a), 5.0, true)
	var head := PackedVector2Array([to + _dir * 6.0, to - _dir * 12.0 + side * 10.0, to - _dir * 12.0 - side * 10.0])
	draw_colored_polygon(head, Color(col, a))
	draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[0]]), Color(0.1, 0.12, 0.25, 0.3 * a), 1.5, true)

	# power ticks along the arrow
	var ticks := int(round(power * 5.0))
	for i in ticks:
		var p := from + _dir * (length * (i + 1) / 6.0)
		draw_circle(p + side * 9.0, 2.0, Color(col, a * 0.8))
