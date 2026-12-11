extends OverlayScreen
## The shop: ball colours, trails and worlds, bought with coins from the courses.
## Bought items are saved (SaveManager "wallet") and can be switched freely.

signal purchased(category: String, id: String)

var _category := "ball"
var _grid: GridContainer
var _tabs := {}
var _message: Label


func _ready() -> void:
	build_frame("Butikk", true, 780)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 12)
	header.add_child(top)
	var names := {"ball": "Baller", "trail": "Spor", "biome": "Verdener"}
	for c in ["ball", "trail", "biome"]:
		var tab := UITheme.make_button(names[c], true, 150)
		tab.custom_minimum_size.y = 58
		tab.pressed.connect(_show.bind(c))
		top.add_child(tab)
		_tabs[c] = tab
	top.add_child(CoinPill.new())
	_message = UITheme.make_label("", 18, UITheme.BAD, 700)
	_message.custom_minimum_size.y = 24
	header.add_child(_message)

	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_grid)
	get_viewport().size_changed.connect(_update_columns)
	SaveManager.wallet_changed.connect(_queue_rebuild)
	_show("ball")
	focus_first()


func _show(category: String) -> void:
	_category = category
	for c in _tabs:
		(_tabs[c] as Button).theme_type_variation = "Button" if c == category else "SecondaryButton"
	_message.text = ""
	_rebuild()


var _rebuild_queued := false


func _queue_rebuild() -> void:
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild.call_deferred()


func _update_columns() -> void:
	if is_instance_valid(_grid):
		_grid.columns = maxi(2, int((content_width() + 14.0) / (_card_width() + 14.0)))


func _card_width() -> float:
	return 220.0 if _category == "biome" else 170.0


func _rebuild() -> void:
	_rebuild_queued = false
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_update_columns()
	var items := Catalog.items(_category)
	for id: String in items:
		_grid.add_child(_make_card(id, items[id]))


func _make_card(id: String, item: Dictionary) -> Control:
	var owned := SaveManager.owns(_category, id)
	var equipped := SaveManager.get_equipped(_category) == id
	var card := PanelContainer.new()
	card.name = id
	card.theme_type_variation = "CardSelected" if equipped else "Card"
	card.custom_minimum_size = Vector2(_card_width(), 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var preview: Control
	match _category:
		"ball":
			preview = BallPreview.new(id, 84)
		"trail":
			preview = TrailPreview.new(id, Vector2(_card_width() - 24.0, 84))
		_:
			preview = BiomePreview.new(id, Vector2(_card_width() - 24.0, 100))
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(preview)
	var title := UITheme.make_label(item["name"], 19, UITheme.INK, 800)
	title.clip_text = true
	box.add_child(title)
	var b: Button
	if equipped:
		b = UITheme.make_button("I bruk", true, 0)
		b.disabled = true
	elif owned:
		b = UITheme.make_button("Bruk", false, 0)
		b.pressed.connect(_equip.bind(id))
	else:
		b = _price_button(int(item["price"]))
		b.pressed.connect(_buy.bind(id, b))
	b.name = "Action"
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", 19)
	box.add_child(b)
	return card


func _price_button(price: int) -> Button:
	var b := UITheme.make_green_button("", 0)
	b.tooltip_text = tr("Kjøp")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -5  # the button's lip
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	row.add_child(CoinIcon.new(24))
	var l := UITheme.make_label(str(price), 21, Color.WHITE, 800)
	l.add_theme_font_override("font", UITheme.font(800, true))
	l.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(l)
	return b


func _buy(id: String, button: Button) -> void:
	var price := Catalog.price(_category, id)
	if SaveManager.get_coins() < price:
		_message.text = tr("Du trenger %d mynter til") % (price - SaveManager.get_coins())
		var x := button.position.x
		var tw := button.create_tween()
		for d in [8.0, -8.0, 5.0, -5.0, 0.0]:
			tw.tween_property(button, "position:x", x + d, 0.04)
		return
	if SaveManager.buy(_category, id):
		AudioManager.play("coin", -2.0)
		AudioManager.play("yeah", -8.0)
		SaveManager.equip(_category, id)
		_message.text = ""
		purchased.emit(_category, id)


func _equip(id: String) -> void:
	SaveManager.equip(_category, id)
