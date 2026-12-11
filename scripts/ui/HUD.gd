class_name HUD
extends CanvasLayer
## In-game overlay: stopwatch, personal record, pause/restart buttons,
## start hint, the first-time tutorial and the pause menu.

var _game: Node
var _root: Control
var _time_label: Label
var _best_label: Label
var _hint_pill: PanelContainer
var _hint: Label
var _flash: ColorRect
var _pause_overlay: Control
var _tutorial: TutorialOverlay
var _pause_button: Button
var _restart_button: Button
var _coin_label: Label
var _coin_pill: PanelContainer
var _limit_label: Label
var _hint_t := 0.0
var _hint_fading := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	GameManager.paused_changed.connect(_on_paused_changed)
	Localization.language_changed.connect(_refresh_best_label)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func setup(game: Node) -> void:
	_game = game
	_refresh_best_label()
	if not SaveManager.get_setting("tutorial_seen"):
		_tutorial = TutorialOverlay.new()
		_root.add_child(_tutorial)
		_tutorial.finished.connect(func() -> void: SaveManager.set_setting("tutorial_seen", true))
		_hint_pill.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameManager.state != GameManager.State.FINISHED:
			GameManager.toggle_pause()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart"):
		GameManager.restart_level()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _hint_pill.visible:
		_hint_t += delta
		if not _hint_fading:
			_hint_pill.modulate.a = 0.8 + 0.2 * sin(_hint_t * 3.0)


func _refresh_best_label() -> void:
	var best := SaveManager.get_best_time(GameManager.current_level_id)
	var map_name := GameManager.get_map_title()
	_best_label.text = map_name + "  ·  " + tr("Rekord %s") % SaveManager.format_time(best) if best > 0.0 else map_name


# ------------------------------------------------------------------ called by Game
func update_time(t: float, _running: bool) -> void:
	_time_label.text = SaveManager.format_time(t)
	if GameManager.is_daily and GameManager.state != GameManager.State.FINISHED:
		# the daily course has a one-minute limit: warn when it gets close
		var col := UITheme.INK
		if t >= GameManager.DAILY_LIMIT - 5.0:
			col = UITheme.BAD
		elif t >= GameManager.DAILY_LIMIT - 15.0:
			col = UITheme.ACCENT
		_time_label.add_theme_color_override("font_color", col)


## Coins picked up in this run.
func update_coins(n: int) -> void:
	_coin_label.text = str(n)
	_coin_pill.pivot_offset = _coin_pill.size * 0.5
	var tw := _coin_pill.create_tween()
	tw.tween_property(_coin_pill, "scale", Vector2(1.15, 1.15), 0.06)
	tw.tween_property(_coin_pill, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func on_time_out() -> void:
	_time_label.add_theme_color_override("font_color", UITheme.BAD)
	_pause_button.disabled = true
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_flash, "color:a", 0.0, 0.4)


func _refresh_limit() -> void:
	_limit_label.text = tr("Maks %s") % "1:00"


func on_run_started() -> void:
	_hint_fading = true
	var tw := create_tween()
	tw.tween_property(_hint_pill, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void: _hint_pill.visible = false)


func on_player_swiped(on_ground: bool) -> void:
	if _tutorial and is_instance_valid(_tutorial):
		_tutorial.notify_swipe(on_ground)


func flash() -> void:
	_flash.color = Color(1, 1, 1, 0.0)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.75, 0.3)


func on_respawn() -> void:
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.35)


func on_finished(final_time: float) -> void:
	_time_label.text = SaveManager.format_time(final_time)
	_time_label.add_theme_color_override("font_color", UITheme.GOOD)
	_pause_button.disabled = true
	if _tutorial and is_instance_valid(_tutorial):
		_tutorial.queue_free()
		SaveManager.set_setting("tutorial_seen", true)


# ------------------------------------------------------------------ build
func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	_root.layout_direction = Control.LAYOUT_DIRECTION_LOCALE  # mirrored for Arabic
	add_child(_root)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margin.add_child(top)

	_pause_button = _icon_button(HudIcon.Kind.PAUSE)
	_pause_button.pressed.connect(func() -> void: GameManager.toggle_pause())
	top.add_child(_pause_button)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_theme_constant_override("separation", 10)
	top.add_child(center)

	var clock := PanelContainer.new()
	clock.add_theme_stylebox_override("panel", UITheme.pill())
	clock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(clock)
	var clock_box := VBoxContainer.new()
	clock_box.add_theme_constant_override("separation", -4)
	clock.add_child(clock_box)
	_time_label = UITheme.make_label("00:00.000", 40, UITheme.INK, 700)
	_time_label.add_theme_font_override("font", UITheme.font(700, true))
	clock_box.add_child(_time_label)
	_best_label = UITheme.make_label("", 16, UITheme.MUTED, 500)
	_best_label.add_theme_font_override("font", UITheme.font(500, true))
	clock_box.add_child(_best_label)

	var info := HBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 10)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(info)
	_coin_pill = PanelContainer.new()
	_coin_pill.add_theme_stylebox_override("panel", UITheme.pill(Color(1, 1, 1, 0.92)))
	_coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_coin_pill)
	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 6)
	_coin_pill.add_child(coin_row)
	coin_row.add_child(CoinIcon.new(26))
	_coin_label = UITheme.make_label("0", 22, UITheme.INK, 800)
	_coin_label.add_theme_font_override("font", UITheme.font(800, true))
	_coin_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	coin_row.add_child(_coin_label)
	var limit_pill := PanelContainer.new()
	limit_pill.add_theme_stylebox_override("panel", UITheme.pill(Color(1, 1, 1, 0.92)))
	limit_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	limit_pill.visible = GameManager.is_daily
	info.add_child(limit_pill)
	_limit_label = UITheme.make_label("", 20, UITheme.BAD, 800)
	limit_pill.add_child(_limit_label)
	_refresh_limit()
	Localization.language_changed.connect(_refresh_limit)


	_restart_button = _icon_button(HudIcon.Kind.RESTART)
	_restart_button.pressed.connect(func() -> void: GameManager.restart_level())
	top.add_child(_restart_button)

	_hint_pill = PanelContainer.new()
	_hint_pill.add_theme_stylebox_override("panel", UITheme.pill(Color(1, 1, 1, 0.92)))
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_pill.anchor_left = 0.5
	_hint_pill.anchor_right = 0.5
	_hint_pill.anchor_top = 0.74
	_hint_pill.anchor_bottom = 0.74
	_hint_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_pill.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_hint_pill)
	_hint = UITheme.make_label("Dra og slipp for å starte", 24, UITheme.INK, 600)
	_hint_pill.add_child(_hint)


func _icon_button(kind: int) -> Button:
	var b := Button.new()
	b.theme_type_variation = "IconButton"
	b.custom_minimum_size = Vector2(72, 72)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	var icon := HudIcon.new()
	icon.kind = kind
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	b.pressed.connect(AudioManager.play_ui)
	return b


func _apply_safe_area() -> void:
	var margin := _root.get_node("Margin") as MarginContainer
	var pad := 20
	var left := pad
	var right := pad
	var top := pad
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	var vp := get_viewport().get_visible_rect().size
	if OS.has_feature("mobile") and screen.x > 0 and safe.size.x > 0:
		var sx := vp.x / float(screen.x)
		var sy := vp.y / float(screen.y)
		left = maxi(pad, int(safe.position.x * sx))
		right = maxi(pad, int((screen.x - safe.end.x) * sx))
		top = maxi(pad, int(safe.position.y * sy))
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", pad)


# ------------------------------------------------------------------ pause menu
func _on_paused_changed(paused: bool) -> void:
	if paused:
		_show_pause_menu()
	elif _pause_overlay:
		_pause_overlay.queue_free()
		_pause_overlay = null


func _show_pause_menu() -> void:
	if _pause_overlay:
		return
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_pause_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.08, 0.2, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(UITheme.make_label("Pause", 34, UITheme.INK, 700))
	var resume := UITheme.make_button("Fortsett")
	resume.pressed.connect(func() -> void: GameManager.resume())
	box.add_child(resume)
	var restart := UITheme.make_button("Start på nytt", true)
	restart.pressed.connect(func() -> void: GameManager.restart_level())
	box.add_child(restart)
	var new_map := UITheme.make_button("Ny bane", true)
	new_map.pressed.connect(func() -> void: GameManager.new_level())
	box.add_child(new_map)
	var settings := UITheme.make_button("Innstillinger", true)
	settings.pressed.connect(func() -> void: GameManager.open_settings())
	box.add_child(settings)
	var menu := UITheme.make_button("Til menyen", true)
	menu.pressed.connect(func() -> void: GameManager.goto_menu())
	box.add_child(menu)
	resume.grab_focus()
	UITheme.animate_in(_pause_overlay)
