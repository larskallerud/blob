class_name BallPreview
extends Control
## A ball colour from the shop, drawn with its eyes following the cursor.

var ball := "coral"
var _t := 0.0
var _look := Vector2.ZERO


func _init(id: String = "coral", px: float = 76.0) -> void:
	ball = id
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	var target := BlobVisual.look_target(get_local_mouse_position() - size * 0.5, size.x * 0.2)
	_look = _look.lerp(target, 1.0 - exp(-delta * 12.0))
	queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5 / 1.2 * 0.92
	draw_set_transform(size * 0.5)
	BlobVisual.draw_blob(self, r, Catalog.ball_color(ball), _look, 0.0, Catalog.ball_special(ball), _t)
	draw_set_transform(Vector2.ZERO)
