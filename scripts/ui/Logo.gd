class_name Logo
extends Control
## Clean wordmark: HINDERBLOB in bold Poppins, with the blob as the final "O".
## The name is the same in every language.

const TEXT := "HINDERBL"
const TAIL := "B"

var _t := 0.0
var _look := Vector2.ZERO


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var font := UITheme.font(800)
	var fs := 84
	var spacing := 2.0
	var o_w := fs * 0.62
	var w_main := _width(font, TEXT, fs, spacing)
	var w_tail := _width(font, TAIL, fs, spacing)
	var total := w_main + o_w + spacing * 2.0 + w_tail
	var s := minf(1.0, size.x / total)
	draw_set_transform(Vector2((size.x - total * s) * 0.5, size.y * 0.5 + fs * 0.36 * s), 0.0, Vector2(s, s))
	var x := _draw_spaced(font, TEXT, fs, spacing, 0.0)
	# the blob replaces the last "O" and gently breathes
	var r := o_w * 0.5
	var c := Vector2(x + spacing + r, -fs * 0.36)
	var breathe := 1.0 + sin(_t * 2.4) * 0.03
	draw_set_transform(Vector2((size.x - total * s) * 0.5, size.y * 0.5 + fs * 0.36 * s) + c * s, 0.0, Vector2(s / breathe, s * breathe))
	# same look as the blob in the game; its eyes follow the cursor too
	var r_in := r / 1.2
	var centre := Vector2((size.x - total * s) * 0.5, size.y * 0.5 + fs * 0.36 * s) + c * s
	var target := BlobVisual.look_target(get_local_mouse_position() - centre, r_in * s)
	_look = _look.lerp(target, 0.2)
	var ball := SaveManager.get_equipped("ball")
	BlobVisual.draw_blob(self, r_in, Catalog.ball_color(ball), _look, 0.0, Catalog.ball_special(ball), _t)
	draw_set_transform(Vector2((size.x - total * s) * 0.5, size.y * 0.5 + fs * 0.36 * s), 0.0, Vector2(s, s))
	_draw_spaced(font, TAIL, fs, spacing, x + o_w + spacing * 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _width(font: Font, text: String, fs: int, spacing: float) -> float:
	var w := 0.0
	for ch in text:
		w += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing
	return w


func _draw_spaced(font: Font, text: String, fs: int, spacing: float, x: float) -> float:
	for ch in text:
		draw_string(font, Vector2(x, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.INK)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spacing
	return x
