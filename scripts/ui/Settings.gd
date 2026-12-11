extends OverlayScreen
## Settings: sound effects volume, background sound volume and language.

var _picker: OptionButton


func _ready() -> void:
	build_frame("Innstillinger")
	_add_slider("Lydeffekter", "sfx_volume", true)
	_add_slider("Bakgrunnslyd", "ambience_volume", false)
	_add_language_picker()
	focus_first()


func _add_slider(title: String, key: String, preview_sound: bool) -> void:
	add_section(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = round(float(SaveManager.get_setting(key)) * 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 44)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var value_label := UITheme.make_label("%d %%" % int(slider.value), 20, UITheme.MUTED, 600)
	value_label.add_theme_font_override("font", UITheme.font(600, true))
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(value_label)
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = "%d %%" % int(v)
		SaveManager.set_setting(key, v / 100.0))
	if preview_sound:
		# Let the player hear the new effect volume when they let go.
		slider.drag_ended.connect(func(_changed: bool) -> void: AudioManager.play_jump(0.6))


func _add_language_picker() -> void:
	add_section("Språk")
	# A dropdown with a flag beside each language. Language names are always
	# shown in their own language.
	var picker := OptionButton.new()
	picker.name = "LanguagePicker"
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.custom_minimum_size = Vector2(0, 60)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.expand_icon = false
	var codes: Array = Localization.LANGUAGES.keys()
	for i in codes.size():
		var code: String = codes[i]
		picker.add_icon_item(Localization.flag(code), Localization.LANGUAGES[code], i)
		picker.set_item_metadata(i, code)
	picker.get_popup().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.get_popup().theme = UITheme.get_theme()
	picker.get_popup().transparent_bg = true
	picker.select(maxi(codes.find(Localization.current), 0))
	picker.item_selected.connect(func(i: int) -> void:
		Localization.set_language(str(picker.get_item_metadata(i)))
		AudioManager.play_ui())
	content.add_child(picker)
	_picker = picker
	Localization.language_changed.connect(_sync_picker)


## Shows the active language in the dropdown (also when it changes elsewhere).
func _sync_picker() -> void:
	_picker.select(maxi(Localization.LANGUAGES.keys().find(Localization.current), 0))
