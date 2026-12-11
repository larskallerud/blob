extends Control
## Main menu: animated logo, a bouncing blob and the three main buttons.

var _blob: BlobVisual
var _blob_y := 0.0
var _blob_vy := 0.0
var _ground_y := 0.0
var _daily_sub: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	layout_direction = Control.LAYOUT_DIRECTION_LOCALE  # mirrored for Arabic
	_build_world()
	SaveManager.wallet_changed.connect(_on_wallet_changed)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var logo := Logo.new()
	logo.custom_minimum_size = Vector2(minf(620.0, get_viewport_rect().size.x - 60.0), 110)
	box.add_child(logo)

	# Today's course on top: the same map for everyone, max one minute.
	var daily := Button.new()
	daily.name = "Daily"
	daily.theme_type_variation = "DailyButton"
	daily.custom_minimum_size = Vector2(420, 96)
	daily.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	daily.focus_mode = Control.FOCUS_ALL
	daily.tooltip_text = tr("Samme bane for alle i dag")
	daily.pressed.connect(AudioManager.play_ui)
	daily.pressed.connect(func() -> void: GameManager.open_daily())
	box.add_child(daily)
	var dbox := VBoxContainer.new()
	dbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dbox.offset_bottom = -6
	dbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dbox.add_theme_constant_override("separation", -2)
	dbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	daily.add_child(dbox)
	var dtitle := UITheme.make_label("Dagens bane", 30, Color.WHITE, 800)
	dtitle.add_theme_color_override("font_outline_color", Color("8a3d00"))
	dtitle.add_theme_constant_override("outline_size", 7)
	dbox.add_child(dtitle)
	var dsub := UITheme.make_label("", 17, Color.WHITE, 700)
	dsub.add_theme_color_override("font_outline_color", Color("8a3d00"))
	dsub.add_theme_constant_override("outline_size", 5)
	dsub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dbox.add_child(dsub)
	_daily_sub = dsub
	_refresh_daily_sub()
	Localization.language_changed.connect(_refresh_daily_sub)

	var play := UITheme.make_green_button("Spill", 420)
	play.name = "Play"
	play.custom_minimum_size = Vector2(420, 84)
	play.add_theme_font_size_override("font_size", 34)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func() -> void: GameManager.new_level())
	box.add_child(play)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var entries := [
		["Butikk", "Shop", func() -> void: GameManager.open_shop()],
		["Rekorder", "Records", func() -> void: GameManager.open_records()],
		["Innstillinger", "Settings", func() -> void: GameManager.open_settings()],
	]
	for e in entries:
		var b := UITheme.make_button(e[0], false, 0)
		b.name = e[1]
		b.custom_minimum_size = Vector2(0, 62)
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(e[2])
		row.add_child(b)
	if OS.has_feature("pc") and not OS.has_feature("web"):
		var quit := UITheme.make_button("Avslutt", true, 200)
		quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		quit.pressed.connect(func() -> void: get_tree().quit())
		box.add_child(quit)

	# coins in the top corner
	var coins := CoinPill.new()
	coins.name = "Coins"
	coins.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	coins.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coins.offset_right = -22
	coins.offset_top = 20
	add_child(coins)

	# small build tag in the corner, so testers can tell which version they have
	var ver := Label.new()
	ver.name = "Version"
	ver.text = "v%s" % ProjectSettings.get_setting("application/config/version", "")
	ver.add_theme_font_size_override("font_size", 14)
	ver.modulate = Color(1, 1, 1, 0.55)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_left = 12
	ver.offset_bottom = -8
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ver)

	for i in box.get_child_count():
		UITheme.animate_in(box.get_child(i), 0.08 * i)
	daily.grab_focus.call_deferred()
	resized.connect(_layout)
	_layout()


## Sky, hills and ground of the equipped world, and the equipped ball.
func _build_world() -> void:
	for n in ["Sky", "Ground", "Blob"]:
		var old := get_node_or_null(n)
		if old:
			old.queue_free()
			remove_child(old)
	var bg := LevelBackground.new()
	bg.name = "Sky"
	add_child(bg)
	move_child(bg, 0)
	var ground := MenuGround.new()
	ground.name = "Ground"
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	move_child(ground, 1)
	_blob = BlobVisual.new()
	_blob.name = "Blob"
	add_child(_blob)
	move_child(_blob, 2)


func _on_wallet_changed() -> void:
	# the shop may have changed the world or the ball
	_build_world.call_deferred()


## "Bane 48213 · Maks 1:00" under "Dagens bane".
func _refresh_daily_sub() -> void:
	_daily_sub.text = tr("Bane %s") % GameManager.daily_seed() + "  ·  " + tr("Maks %s") % "1:00"


func _layout() -> void:
	_ground_y = size.y * 0.86


func _process(delta: float) -> void:
	# A little blob hopping happily at the bottom of the screen.
	_blob_vy += 1500.0 * delta
	_blob_y += _blob_vy * delta
	var floor_y := _ground_y - BlobVisual.RADIUS
	if _blob_y >= floor_y:
		_blob_y = floor_y
		if _blob_vy > 200.0:
			_blob.squash(0.6)
		_blob_vy = -randf_range(620.0, 820.0)
		_blob.stretch(Vector2.UP, 0.6)
	var x := size.x * 0.5 + sin(Time.get_ticks_msec() / 1400.0) * size.x * 0.33
	_blob.position = Vector2(x, _blob_y)
	_blob.scale = Vector2(1.6, 1.6)
	_blob.update_motion(Vector2(cos(Time.get_ticks_msec() / 1400.0) * 300.0, _blob_vy), Time.get_ticks_msec() / 300.0, _blob_y >= floor_y - 1.0)
	_blob.set_shadow(floor_y - _blob_y, Vector2.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and OS.has_feature("pc") and not OS.has_feature("web"):
		get_tree().quit()
