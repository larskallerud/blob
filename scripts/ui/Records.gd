extends OverlayScreen
## Medal collection, overall statistics and the most recent runs. Every course
## is random, so each run shows its map code and can be played again.


func _ready() -> void:
	build_frame("Rekorder")

	add_section("Medaljer")
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 34)
	content.add_child(mrow)
	for m in ["gold", "silver", "bronze"]:
		var l := UITheme.make_label("● %d" % SaveManager.get_stat(m), 34, UITheme.medal_color(m).darkened(0.1), 700)
		l.tooltip_text = tr(UITheme.medal_name(m))
		mrow.add_child(l)
	var names := HBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 34)
	content.add_child(names)
	for m in ["gold", "silver", "bronze"]:
		var l := UITheme.make_label(UITheme.medal_name(m), 16, UITheme.MUTED, 500)
		l.custom_minimum_size = Vector2(70, 0)
		names.add_child(l)

	var stats := UITheme.make_label(tr("Baner: %d    Fullført: %d    Fall: %d") % [
		SaveManager.get_stat("maps"), SaveManager.get_stat("finishes"), SaveManager.get_stat("falls")],
		18, UITheme.MUTED, 500)
	stats.custom_minimum_size = Vector2(0, 44)
	stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(stats)

	var history := SaveManager.get_history()
	add_section("Siste forsøk")
	if history.is_empty():
		content.add_child(UITheme.make_label("Fullfør en bane for å sette en rekord!", 18, UITheme.MUTED, 500))
	for h: Dictionary in history:
		_add_run(h)
	focus_first()


func _add_run(h: Dictionary) -> void:
	var t := float(h.get("time", 0.0))
	var map := str(h.get("map", ""))
	var medal := str(h.get("medal", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)

	var date := Time.get_datetime_dict_from_unix_time(int(h.get("date", 0)) + _tz_offset())
	var left := UITheme.make_label("%02d.%02d  %02d:%02d" % [date.day, date.month, date.hour, date.minute], 16, UITheme.MUTED, 500)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.custom_minimum_size = Vector2(110, 0)
	row.add_child(left)
	var daily := str(h.get("daily", ""))
	var title := tr("Bane %s") % map
	if daily != "":
		var parts := daily.split("-")
		title = tr("Dagens bane %s") % ("%s.%s" % [parts[2], parts[1]])
	var map_label := UITheme.make_label(title, 18, UITheme.INK, 600)
	map_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	map_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(map_label)
	var dot := UITheme.make_label("●" if medal != "" else "", 20, UITheme.medal_color(medal).darkened(0.1) if medal != "" else UITheme.MUTED, 600)
	dot.custom_minimum_size = Vector2(20, 0)
	row.add_child(dot)
	var tl := UITheme.make_label(SaveManager.format_time(t), 18, UITheme.INK, 600)
	tl.add_theme_font_override("font", UITheme.font(600, true))
	row.add_child(tl)
	var play := UITheme.make_button("Spill", true, 90)
	play.custom_minimum_size = Vector2(90, 40)
	play.add_theme_font_size_override("font_size", 16)
	play.tooltip_text = tr("Spill denne banen igjen")
	play.pressed.connect(func() -> void: GameManager.start_level(int(map)))
	row.add_child(play)


func _tz_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60
