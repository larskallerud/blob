class_name CoinIcon
extends Control
## A coin drawn as a small icon (next to prices and coin counts).

func _init(px: float = 30.0) -> void:
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	Coin.draw_coin(self, size * 0.5, minf(size.x, size.y) * 0.46)
