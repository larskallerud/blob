extends OverlayScreen
## Today's course: the same map for everyone, with a one-minute limit.
## Shows three things: the fastest time, the slowest time (under a minute –
## slower is out) and the map id everyone plays today.

var _board: VBoxContainer
var _status: Label
var _countdown: Label
var _name_edit: LineEdit


func _ready() -> void:
	build_frame("Dagens bane", true, 560)
	var day := GameManager.daily_key()
	var d := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_system()))
	var date := UITheme.make_label("%02d.%02d.%d" % [d.day, d.month, d.year], 22, UITheme.INK, 800)
	date.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(date)
	_countdown = UITheme.make_label("", 16, UITheme.MUTED, 500)
	_countdown.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(_countdown)
	var rule := UITheme.make_label("Maks 1 minutt – bruker du lenger, er du ute!", 18, UITheme.BAD, 700)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(rule)

	_board = VBoxContainer.new()
	_board.add_theme_constant_override("separation", 4)
	content.add_child(_board)
	_info_row(tr("Raskeste"), "…", UITheme.GOOD, "Fastest")
	_info_row(tr("Tregeste"), "…", UITheme.BAD, "Slowest")
	_info_row(tr("Bane-ID"), str(GameManager.daily_seed()), UITheme.INK, "MapId")
	_status = UITheme.make_label("", 15, UITheme.MUTED, 500)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.name = "Status"
	content.add_child(_status)
	if Online.is_enabled():
		_status.text = tr("Henter toppliste …")
		Online.fetch_daily_then(day, _on_data)
	else:
		_show_offline()

	add_section("Ditt navn")
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = 16
	_name_edit.placeholder_text = "Blob%s" % SaveManager.get_player_id().left(4).to_upper()
	_name_edit.text = SaveManager.get_player_name()
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_name_edit.text_changed.connect(func(t: String) -> void: SaveManager.set_player_name(t))
	content.add_child(_name_edit)

	var play := UITheme.make_green_button("Spill", 220)
	play.name = "Play"
	play.add_theme_font_size_override("font_size", 28)
	play.pressed.connect(func() -> void: GameManager.start_daily())
	footer.add_child(play)
	footer.move_child(play, 0)
	play.grab_focus.call_deferred()
	_tick()


func _process(delta: float) -> void:
	super(delta)
	if Engine.get_process_frames() % 30 == 0:
		_tick()


## "Ny bane om 05:12:44"
func _tick() -> void:
	var now := int(Time.get_unix_time_from_system())
	var left := 86400 - now % 86400
	_countdown.text = tr("Ny bane om %s") % ("%02d:%02d:%02d" % [left / 3600, (left / 60) % 60, left % 60])


func _show_offline() -> void:
	_status.text = tr("Toppliste krever nett. Sett opp Supabase i online_config.cfg (se README).")
	_status.name = "Offline"


func _on_data(data: Dictionary) -> void:
	if not data.get("ok", false):
		_status.text = tr("Ingen kontakt med topplisten")
		_status.name = "Offline"
		return
	_set_value("Fastest", _who(data.get("record", {})))
	_set_value("Slowest", _who(data.get("slowest", {})))
	_status.text = "" if not (data.get("record", {}) as Dictionary).is_empty() else tr("Ingen har fullført i dag. Bli den første!")


func _set_value(row: String, text: String) -> void:
	(_board.get_node(row).get_node("Value") as Label).text = text


func _who(e: Dictionary) -> String:
	if e.is_empty():
		return "–"
	return "%s  %s" % [e["name"], SaveManager.format_time(e["time"])]


func _info_row(name: String, value: String, color: Color, id: String) -> void:
	var row := HBoxContainer.new()
	row.name = id
	row.custom_minimum_size.y = 46
	_board.add_child(row)
	var a := UITheme.make_label(name, 22, UITheme.INK, 700)
	a.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	var b := UITheme.make_label(value, 22, color, 800)
	b.name = "Value"
	b.add_theme_font_override("font", UITheme.font(800, true))
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(b)
