extends Node
## Turns touches into mouse events in the web version, ignoring touch indexes.
##
## On iPhone/iPad Safari, Godot gives every touch event a new, ever-growing
## `index` (godotengine/godot#95941), so it cannot tell fingers apart and its
## own touch-to-mouse emulation loses track of a drag. Here we only count
## fingers going down and up: the first finger is the mouse (press, drag,
## release), and a second finger sends a right click, which cancels a swipe.
## Other platforms keep Godot's normal emulation.

## On by default in the web version only; tests can switch it on.
var active := false:
	set(value):
		active = value
		Input.emulate_mouse_from_touch = not value
var fingers := 0
var _last := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = OS.has_feature("web")


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			fingers += 1
			if fingers == 1:
				_last = st.position
				_mouse_button(MOUSE_BUTTON_LEFT, true, st.position)
			elif fingers == 2:
				_mouse_button(MOUSE_BUTTON_RIGHT, true, st.position)
				_mouse_button(MOUSE_BUTTON_RIGHT, false, st.position)
		else:
			fingers = maxi(0, fingers - 1)
			if st.canceled:
				fingers = 0
			if fingers == 0:
				_mouse_button(MOUSE_BUTTON_LEFT, false, st.position if fingers == 0 else _last)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if fingers >= 1:
			var sd := event as InputEventScreenDrag
			if fingers == 1:
				var mm := InputEventMouseMotion.new()
				mm.position = _to_window(sd.position)
				mm.global_position = mm.position
				mm.relative = sd.position - _last
				mm.velocity = sd.velocity
				mm.button_mask = MOUSE_BUTTON_MASK_LEFT
				Input.parse_input_event(mm)
			_last = sd.position
		get_viewport().set_input_as_handled()


func _mouse_button(button: MouseButton, pressed: bool, pos: Vector2) -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = button
	mb.pressed = pressed
	mb.position = _to_window(pos)
	mb.global_position = mb.position
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if (pressed and button == MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(mb)


## Events in _input are in the root viewport's coordinates; new ones are
## parsed as window coordinates, so undo the stretch transform.
func _to_window(pos: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * pos
