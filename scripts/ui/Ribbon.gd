class_name Ribbon
extends Control
## A ribbon banner with a title (sits over the top edge of a panel).

var text := ""
var color_top := Color("4fb0ff")
var color_bottom := Color("1f78d6")
var font_size := 34


func _init(title: String = "") -> void:
	text = title
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1


func _ready() -> void:
	Localization.language_changed.connect(_update_size)
	_update_size()


func _update_size() -> void:
	var w := UITheme.font(800).get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	custom_minimum_size = Vector2(w + 150.0, 78)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := 62.0
	var y := 4.0
	var outline := UITheme.OUTLINE
	# tails behind the band, hanging a little lower, with a V cut at the end
	for side: float in [-1.0, 1.0]:
		var edge := w * 0.5 + side * (w * 0.5 - 4.0)  # outer end
		var inner := edge - side * 84.0
		var t0 := y + 18.0
		var t1 := y + h + 14.0
		var tail := PackedVector2Array([Vector2(inner, t0), Vector2(edge, t0), Vector2(edge - side * 20.0, (t0 + t1) * 0.5), Vector2(edge, t1), Vector2(inner, t1)])
		draw_colored_polygon(tail, color_bottom.darkened(0.2))
		var closed := tail.duplicate()
		closed.append(tail[0])
		draw_polyline(closed, outline, 3.0, true)
		# the fold where the band turns into the tail
		var fx := w * 0.5 + side * (w * 0.5 - 48.0)
		draw_colored_polygon(PackedVector2Array([Vector2(fx, y + h - 2.0), Vector2(inner, y + h - 2.0), Vector2(inner, t1)]), color_bottom.darkened(0.5))
	# band with a gentle arc
	var band := PackedVector2Array()
	var cols := PackedColorArray()
	var n := 16
	for i in n + 1:
		var t := float(i) / n
		band.append(Vector2(lerpf(48.0, w - 48.0, t), y - sin(t * PI) * 6.0))
		cols.append(color_top)
	for i in n + 1:
		var t := 1.0 - float(i) / n
		band.append(Vector2(lerpf(48.0, w - 48.0, t), y + h - sin(t * PI) * 6.0))
		cols.append(color_bottom)
	draw_polygon(band, cols)
	var closed_band := band.duplicate()
	closed_band.append(band[0])
	draw_polyline(closed_band, outline, 3.5, true)
	# title
	var font := UITheme.font(800)
	var label := tr(text)
	var pos := Vector2(0, y + h * 0.5 + font_size * 0.36 - 3.0)
	draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 8, outline)
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, Color.WHITE)
