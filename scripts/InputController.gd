class_name InputController
extends Node
## Turns mouse drags and touch swipes into one unified "swipe" gesture.
##
## Press -> drag -> release. The drag direction is the direction the blob is
## pushed in, the drag length is the power (0..1). Mouse and touch go through
## exactly the same code path: Godot emulates mouse events from touch
## (input_devices/pointing/emulate_mouse_from_touch), and we listen in
## _unhandled_input so HUD buttons always get priority over swipes.

signal swipe_started(screen_pos: Vector2)
signal swipe_changed(direction: Vector2, power: float)
signal swipe_released(direction: Vector2, power: float)
signal swipe_cancelled

## Drags shorter than this (in viewport pixels) are treated as taps and ignored.
@export var dead_zone_px: float = 14.0
## Drag length that gives full power, as a fraction of the shortest screen side.
@export_range(0.1, 0.6) var full_power_fraction: float = 0.27
## Smallest power a valid swipe gives, so short flicks still do something.
@export_range(0.0, 0.5) var min_power: float = 0.12

var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled and _active:
			_cancel()

var _active := false
var _start := Vector2.ZERO
var _current := Vector2.ZERO
var _fingers := 0


func is_swiping() -> bool:
	return _active


## Converts a raw drag vector (viewport pixels) into a power value 0..1.
func power_for_drag(drag: Vector2) -> float:
	var length := drag.length()
	if length < dead_zone_px:
		return 0.0
	var full := _full_power_px()
	var t := clampf((length - dead_zone_px) / maxf(full - dead_zone_px, 1.0), 0.0, 1.0)
	return lerpf(min_power, 1.0, t)


func get_drag_vector() -> Vector2:
	return _current - _start if _active else Vector2.ZERO


func get_start_position() -> Vector2:
	return _start


func _full_power_px() -> float:
	var size := get_viewport().get_visible_rect().size
	return minf(size.x, size.y) * full_power_fraction


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin(mb.position)
			elif _active:
				_end(mb.position)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _active:
			_cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _active:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_move(mm.position)
		else:
			# Button was released outside the window.
			_end(mm.position)
	elif event is InputEventScreenTouch:
		# A second finger cancels the current swipe (prevents accidental pinches).
		# Count fingers instead of trusting `index` (broken in iPhone Safari,
		# where the web version uses TouchInput and a right click instead).
		var st := event as InputEventScreenTouch
		if st.pressed:
			_fingers += 1
			if _fingers >= 2 and _active:
				_cancel()
		else:
			_fingers = maxi(0, _fingers - 1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _active:
		_cancel()


func _begin(pos: Vector2) -> void:
	_active = true
	_start = pos
	_current = pos
	swipe_started.emit(pos)
	swipe_changed.emit(Vector2.ZERO, 0.0)


func _move(pos: Vector2) -> void:
	_current = pos
	var drag := _current - _start
	var power := power_for_drag(drag)
	swipe_changed.emit(drag.normalized() if power > 0.0 else Vector2.ZERO, power)


func _end(pos: Vector2) -> void:
	_current = pos
	var drag := _current - _start
	var power := power_for_drag(drag)
	_active = false
	if power <= 0.0:
		swipe_cancelled.emit()
	else:
		swipe_released.emit(drag.normalized(), power)


func _cancel() -> void:
	_active = false
	swipe_cancelled.emit()
