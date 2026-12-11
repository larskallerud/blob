extends OverlayScreen
## "BANE FULLFØRT!" – stars for the medal, the time, record, coins earned and,
## for the daily course, the fastest and slowest time of the day. "UTE!" when the
## daily course took more than a minute.

var _result: Dictionary = {}
var _online_box: VBoxContainer


func setup(result: Dictionary) -> void:
	_result = result


func _ready() -> void:
	var out: bool = _result.get("out", false)
	build_frame("UTE!" if out else "BANE FULLFØRT!", false, 640)
	if out:
		ribbon.color_top = Color("ff7a7a")
		ribbon.color_bottom = Color("d63a4f")
	content.add_theme_constant_override("separation", 4)

	var map_label := UITheme.make_label(GameManager.get_map_title(), 18, UITheme.MUTED, 600)
	map_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(map_label)
	if out:
		_build_out()
	else:
		_build_finished()
	_build_buttons(out)
	_pop_in()


func _build_out() -> void:
	var t := UITheme.make_label(SaveManager.format_time(GameManager.DAILY_LIMIT), 64, UITheme.BAD, 800)
	t.add_theme_font_override("font", UITheme.font(800, true))
	content.add_child(t)
	var why := UITheme.make_label("Du brukte over ett minutt", 24, UITheme.INK, 700)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(why)
	var tip := UITheme.make_label("Dagens bane må fullføres på under 1 minutt.", 18, UITheme.MUTED, 500)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(tip)


func _build_finished() -> void:
	var time: float = _result.get("time", 0.0)
	var is_record: bool = _result.get("is_record", false)
	var prev: float = _result.get("previous_best", -1.0)
	var best: float = _result.get("best", time)
	var medal: String = _result.get("medal", "")

	var stars := StarRow.new({"gold": 3, "silver": 2, "bronze": 1}.get(medal, 0))
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(stars)

	var time_label := UITheme.make_label(SaveManager.format_time(time), 54, UITheme.INK, 800)
	time_label.add_theme_font_override("font", UITheme.font(800, true))
	content.add_child(time_label)

	var first: bool = _result.get("first_finish", false)
	if first:
		pass  # a brand new map: the time itself is the record
	elif is_record:
		var badge := UITheme.make_label("Ny rekord!", 26, UITheme.GOOD, 800)
		content.add_child(badge)
		badge.resized.connect(func() -> void: badge.pivot_offset = badge.size * 0.5)
		var tw := badge.create_tween().set_loops()
		tw.tween_property(badge, "scale", Vector2(1.05, 1.05), 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(badge, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
		if prev > 0.0:
			content.add_child(UITheme.make_label(tr("Forrige rekord: %s  (%s)") % [SaveManager.format_time(prev), SaveManager.format_delta(time - prev)], 18, UITheme.MUTED, 500))
	else:
		content.add_child(UITheme.make_label(tr("Rekord på banen  %s") % SaveManager.format_time(best), 20, UITheme.INK, 600))
		content.add_child(UITheme.make_label(tr("%s bak rekorden") % SaveManager.format_delta(time - best), 18, UITheme.BAD, 600))

	# "Sølv-medalje  ·  Gull: under 00:10.000" on one line
	var parts := PackedStringArray()
	if medal != "":
		parts.append(tr("%s-medalje") % tr(UITheme.medal_name(medal)))
	var next := _next_medal_text(time)
	if next != "":
		parts.append(next)
	if not parts.is_empty():
		var m := UITheme.make_label("  ·  ".join(parts), 18, UITheme.medal_color(medal).darkened(0.3) if medal != "" else UITheme.MUTED, 700)
		m.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(m)

	_build_coins()
	if str(_result.get("daily", "")) != "":
		_build_daily()


## "+42 🪙" with what the coins were for.
func _build_coins() -> void:
	var earned := int(_result.get("coins_earned", 0))
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", UITheme.pill(Color("fff6d6")))
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)
	var amount := UITheme.make_label("+0", 30, Color("a35a00"), 800)
	amount.add_theme_font_override("font", UITheme.font(800, true))
	amount.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(amount)
	row.add_child(CoinIcon.new(34))
	# count up
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_method(func(v: float) -> void: amount.text = "+%d" % int(v), 0.0, float(earned), 0.8)

	var reward: Dictionary = _result.get("reward", {})
	var parts := PackedStringArray()
	var names := {"picked": "Plukket", "finish": "I mål", "medal": "Medalje", "record": "Rekord", "daily": "Dagens bane"}
	for k in ["picked", "finish", "medal", "record", "daily"]:
		if int(reward.get(k, 0)) > 0:
			parts.append("%s %d" % [tr(names[k]), int(reward[k])])
	if not parts.is_empty():
		var l := UITheme.make_label("  ·  ".join(parts), 15, UITheme.MUTED, 500)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(l)


## Fastest and slowest time on today's course.
func _build_daily() -> void:
	_online_box = VBoxContainer.new()
	_online_box.add_theme_constant_override("separation", 2)
	content.add_child(_online_box)
	if not Online.is_enabled():
		return
	var wait := UITheme.make_label("Henter toppliste …", 16, UITheme.MUTED, 500)
	_online_box.add_child(wait)
	Online.fetch_daily_then(str(_result["daily"]), _on_daily_data)


func _on_daily_data(data: Dictionary) -> void:
	for c in _online_box.get_children():
		c.queue_free()
	if not data.get("ok", false):
		_online_box.add_child(UITheme.make_label("Ingen kontakt med topplisten", 16, UITheme.MUTED, 500))
		return
	for pair in [["Raskeste", "record", UITheme.GOOD], ["Tregeste", "slowest", UITheme.BAD]]:
		var e: Dictionary = data.get(pair[1], {})
		if e.is_empty():
			continue
		var l := UITheme.make_label("%s: %s  %s" % [tr(pair[0]), e["name"], SaveManager.format_time(e["time"])], 18, pair[2], 700)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_online_box.add_child(l)


func _build_buttons(out: bool) -> void:
	var daily := str(_result.get("daily", "")) != ""
	var first: Button
	if out or daily:
		first = UITheme.make_green_button("Prøv igjen", 210)
		first.pressed.connect(func() -> void: GameManager.restart_level())
		footer.add_child(first)
		var board := UITheme.make_button("Toppliste", false, 190)
		board.pressed.connect(func() -> void: GameManager.open_daily())
		footer.add_child(board)
	else:
		first = UITheme.make_green_button("Ny bane", 200)
		first.pressed.connect(func() -> void: GameManager.new_level())
		footer.add_child(first)
		var again := UITheme.make_button("Spill igjen", false, 190)
		again.pressed.connect(func() -> void: GameManager.restart_level())
		footer.add_child(again)
	var menu := UITheme.make_button("Meny", true, 140)
	menu.pressed.connect(func() -> void: GameManager.goto_menu())
	footer.add_child(menu)
	first.grab_focus.call_deferred()


func _pop_in() -> void:
	panel.scale = Vector2(0.9, 0.9)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _next_medal_text(time: float) -> String:
	var medals: Dictionary = GameManager.get_level_info().get("medals", {})
	for m in ["bronze", "silver", "gold"]:
		if medals.has(m) and time > float(medals[m]):
			return tr("%s: under %s") % [tr(UITheme.medal_name(m)), SaveManager.format_time(float(medals[m]))]
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		GameManager.restart_level()
		get_viewport().set_input_as_handled()
