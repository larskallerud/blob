class_name CoinPill
extends PanelContainer
## Shows the player's coins (updates by itself when they change).

var _label: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.pill())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	row.add_child(CoinIcon.new(32))
	_label = UITheme.make_label("", 26, UITheme.INK, 800)
	_label.add_theme_font_override("font", UITheme.font(800, true))
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(_label)
	SaveManager.wallet_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_label.text = str(SaveManager.get_coins())
