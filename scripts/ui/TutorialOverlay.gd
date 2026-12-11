class_name TutorialOverlay
extends Control
## First-time tutorial. Shows an animated "finger" demonstrating the swipe,
## and short instructions that advance as the player tries things out.
## Never blocks input: swipes go straight through to the game.

signal finished

const STEPS := [
	"Dra og slipp for å skyte blobben avgårde.\nRetningen du drar = retningen. Lengre drag = mer kraft.",
	"Bra! Sveip oppover for å hoppe, sidelengs for å rulle.\nI lufta kan du styre én gang til – litt svakere.",
	"Faller du ned, starter du på nytt fra start.\nKom deg i mål så fort du kan!",
]

var _step := 0
var _t := 0.0
var _label: Label
var _panel: PanelContainer
var _swipes := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_bottom = -28
	column.alignment = BoxContainer.ALIGNMENT_END
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_panel)
	_label = UITheme.make_label("", 21, UITheme.INK, 500)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(minf(720.0, get_viewport_rect().size.x - 110.0), 0)
	_panel.add_child(_label)
	_show_step(0)


func notify_swipe(on_ground: bool) -> void:
	_swipes += 1
	if _step == 0:
		_show_step(1)
	elif _step == 1 and (not on_ground or _swipes >= 4):
		_show_step(2)


func _show_step(i: int) -> void:
	_step = i
	_t = 0.0
	_label.text = STEPS[i]
	UITheme.animate_in(_panel)
	if i == STEPS.size() - 1:
		var tw := create_tween()
		tw.tween_interval(5.0)
		tw.tween_property(self, "modulate:a", 0.0, 0.5)
		tw.tween_callback(func() -> void:
			finished.emit()
			queue_free())


func _process(delta: float) -> void:
	_t += delta
	if _step == 1 and _t > 7.0:
		_show_step(2)
	queue_redraw()


func _draw() -> void:
	if _step != 0:
		return
	# Animated finger: press, drag up-right, release, repeat.
	var cycle := fmod(_t, 2.2)
	var start := size * Vector2(0.5, 0.55)
	var end := start + Vector2(130, -150)
	var k := clampf((cycle - 0.4) / 0.9, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var p := start.lerp(end, k)
	var alpha := 1.0 if cycle < 1.6 else clampf(1.0 - (cycle - 1.6) / 0.4, 0.0, 1.0)
	if k > 0.0:
		draw_line(start, p, Color(1, 1, 1, 0.55 * alpha), 6.0, true)
		draw_circle(start, 10.0, Color(1, 1, 1, 0.4 * alpha))
	var pressed := cycle > 0.25 and cycle < 1.4
	draw_circle(p, 30.0 if pressed else 36.0, Color(1, 1, 1, 0.25 * alpha))
	draw_circle(p, 20.0, Color(1, 1, 1, 0.85 * alpha))
	draw_arc(p, 20.0, 0, TAU, 32, Color(0.17, 0.13, 0.25, 0.4 * alpha), 3.0, true)
