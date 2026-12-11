class_name OverlayScreen
extends Control
## Base for full-screen overlay panels (settings, records, shop, results):
## dimmed backdrop, a ribbon title over a framed panel, a scrollable middle
## that fits the screen (phones too) and a row of buttons at the bottom.
## Esc closes it.

var content: VBoxContainer
var header: VBoxContainer  # fixed part above the scrolling content (tabs, balance)
var footer: HFlowContainer
var ribbon: Ribbon
var panel: PanelContainer
var _scroll: ScrollContainer
var _back: Button
var _width := 560.0

# Drag to scroll (finger or mouse) with a glide after letting go.
const DRAG_THRESHOLD := 12.0
var _press_pos := Vector2.ZERO
var _press_scroll := 0.0
var _tracking := false
var _dragging := false
var _velocity := 0.0
var _last_y := 0.0
var _last_t := 0
var _synthetic := false


func build_frame(title: String, with_back: bool = true, width: float = 560.0) -> void:
	_width = width
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	layout_direction = Control.LAYOUT_DIRECTION_LOCALE  # mirrored for Arabic
	var dim := ColorRect.new()
	dim.color = UITheme.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -40)  # the ribbon overlaps the panel
	center.add_child(stack)
	ribbon = Ribbon.new(title)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel = PanelContainer.new()
	stack.add_child(panel)
	stack.add_child(ribbon)
	stack.move_child(ribbon, 0)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	panel.add_child(outer)
	var top_space := Control.new()
	top_space.custom_minimum_size = Vector2(0, 14)
	outer.add_child(top_space)
	header = VBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	outer.add_child(header)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(_scroll)
	var pad := MarginContainer.new()  # room for the scroll bar
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 30)  # room for the wide scroll bar
	_scroll.add_child(pad)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	pad.add_child(content)
	footer = HFlowContainer.new()
	footer.alignment = FlowContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("h_separation", 14)
	footer.add_theme_constant_override("v_separation", 12)
	outer.add_child(footer)
	if with_back:
		_back = UITheme.make_button("Tilbake", false, 240)
		_back.pressed.connect(close)
		footer.add_child(_back)
	content.minimum_size_changed.connect(fit_to_screen)
	footer.minimum_size_changed.connect(fit_to_screen)
	header.minimum_size_changed.connect(fit_to_screen)
	get_viewport().size_changed.connect(fit_to_screen)
	fit_to_screen.call_deferred()
	UITheme.animate_in(self)


## Width of the content area on this screen (for grids that pick a column count).
func content_width() -> float:
	var vw := get_viewport_rect().size.x
	return minf(_width, vw - 140.0)


## Sizes the scroll area so the whole panel fits on the screen.
func fit_to_screen() -> void:
	if not is_instance_valid(_scroll):
		return
	var vp := get_viewport_rect().size
	var w := content_width()
	var footer_h := footer.get_combined_minimum_size().y if footer.get_child_count() > 0 else 0.0
	var header_h := header.get_combined_minimum_size().y + 14.0 if header.get_child_count() > 0 else 0.0
	var avail := vp.y - 56.0 - 40.0 - 100.0 - footer_h - header_h - 28.0
	var want := content.get_combined_minimum_size().y + 2.0
	_scroll.custom_minimum_size = Vector2(w, clampf(want, 80.0, maxf(avail, 120.0)))
	footer.custom_minimum_size.x = w


## Lets the player drag the list with a finger (also when the drag starts on a
## button) and makes it glide on after letting go. A drag never presses a button.
func _input(event: InputEvent) -> void:
	if _synthetic or not is_instance_valid(_scroll) or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var bar := _scroll.get_v_scroll_bar()
			var on_bar := bar.visible and bar.get_global_rect().has_point(event.position)
			_tracking = _scroll.get_global_rect().has_point(event.position) and not on_bar and _can_scroll()
			_dragging = false
			_velocity = 0.0
			_press_pos = event.position
			_press_scroll = _scroll.scroll_vertical
			_last_y = event.position.y
			_last_t = Time.get_ticks_msec()
		elif _tracking:
			_tracking = false
			if _dragging:
				_dragging = false
				if Time.get_ticks_msec() - _last_t > 80:
					_velocity = 0.0  # the finger stopped before letting go: no glide
				# Swallow the release and send one far away, so the button that
				# was under the finger lets go without being pressed.
				get_viewport().set_input_as_handled()
				var away := InputEventMouseButton.new()
				away.button_index = MOUSE_BUTTON_LEFT
				away.pressed = false
				away.position = Vector2(-10000, -10000)
				away.global_position = away.position
				_synthetic = true
				Input.parse_input_event(away)
				Input.flush_buffered_events()
				_synthetic = false
	elif event is InputEventMouseMotion and _tracking:
		var dy: float = event.position.y - _press_pos.y
		if not _dragging and absf(dy) > DRAG_THRESHOLD:
			_dragging = true
			_press_pos = event.position
			_press_scroll = _scroll.scroll_vertical
			dy = 0.0
		if _dragging:
			_scroll.scroll_vertical = int(_press_scroll - dy)
			var now := Time.get_ticks_msec()
			var dt := maxf(float(now - _last_t) / 1000.0, 0.001)
			_velocity = lerpf(_velocity, -(event.position.y - _last_y) / dt, 0.5)
			_last_y = event.position.y
			_last_t = now
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# the glide after a flick
	if not _dragging and absf(_velocity) > 5.0 and is_instance_valid(_scroll):
		var before := _scroll.scroll_vertical
		_scroll.scroll_vertical = int(before + _velocity * delta)
		_velocity *= exp(-delta * 3.5)
		if _scroll.scroll_vertical == before and absf(_velocity * delta) >= 1.0:
			_velocity = 0.0  # hit the top or bottom


func _can_scroll() -> bool:
	return content.get_combined_minimum_size().y > _scroll.size.y + 1.0


func focus_first() -> void:
	if _back:
		_back.grab_focus.call_deferred()


func close() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if _back and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func add_section(text: String) -> void:
	var l := UITheme.make_label(tr(text).to_upper(), 15, UITheme.MUTED, 700)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Localization.language_changed.connect(func() -> void: l.text = tr(text).to_upper())
	l.custom_minimum_size = Vector2(0, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	content.add_child(l)


## A two-sided info row: name to the left, value to the right.
func add_row(name: String, value: String, value_color: Color = UITheme.INK) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 36)
	var a := UITheme.make_label(name, 20, UITheme.INK, 500)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	var b := UITheme.make_label(value, 20, value_color, 700)
	b.add_theme_font_override("font", UITheme.font(700, true))
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(b)
	content.add_child(row)
	return row
