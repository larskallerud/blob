extends Node
## Root of the game. Swaps screens with a short fade and hosts overlays
## (results, settings, records). Listens to GameManager for what to show.

const SCREENS := {
	"menu": preload("res://scenes/MainMenu.tscn"),
	"game": preload("res://scenes/Game.tscn"),
}
const OVERLAYS := {
	"results": preload("res://scenes/ResultsScreen.tscn"),
	"settings": preload("res://scenes/Settings.tscn"),
	"records": preload("res://scenes/Records.tscn"),
	"shop": preload("res://scenes/Shop.tscn"),
	"daily": preload("res://scenes/DailyScreen.tscn"),
}

@onready var screen_root: Node = $ScreenRoot
@onready var overlay_layer: CanvasLayer = $OverlayLayer
@onready var fade_rect: ColorRect = $FadeLayer/Fade

var _current: Node
var _switching := false
var _results_delay: SceneTreeTimer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_update_content_scale)
	_update_content_scale()
	GameManager.screen_requested.connect(_on_screen_requested)
	GameManager.run_finished.connect(_on_run_finished)
	fade_rect.color = Color(0.43, 0.76, 0.96, 1.0)
	_show_screen("menu", {}, 0.0)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 0.4)


func _on_screen_requested(screen: String, data: Dictionary) -> void:
	if OVERLAYS.has(screen):
		_open_overlay(screen, data)
	else:
		_switch(screen, data)


func _switch(screen: String, data: Dictionary) -> void:
	if _switching:
		return
	_switching = true
	var quick: bool = data.get("quick", false)
	var t := 0.12 if quick else 0.22
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, t)
	await tw.finished
	_close_overlays()
	_show_screen(screen, data, t)
	var tw2 := create_tween()
	tw2.tween_property(fade_rect, "color:a", 0.0, t * 1.3)
	await tw2.finished
	_switching = false


func _show_screen(screen: String, _data: Dictionary, _t: float) -> void:
	if _current:
		_current.queue_free()
		screen_root.remove_child(_current)
	_current = (SCREENS[screen] as PackedScene).instantiate()
	# Gameplay must stop when the tree is paused; menus never pause.
	_current.process_mode = Node.PROCESS_MODE_PAUSABLE if screen == "game" else Node.PROCESS_MODE_ALWAYS
	screen_root.add_child(_current)


func _open_overlay(name: String, data: Dictionary) -> void:
	var o: Node = (OVERLAYS[name] as PackedScene).instantiate()
	if o.has_method("setup"):
		o.call("setup", data)
	overlay_layer.add_child(o)


func _close_overlays() -> void:
	for c in overlay_layer.get_children():
		c.queue_free()


func _on_run_finished(result: Dictionary) -> void:
	# Let the player enjoy the finish (joho + applause + confetti) for a moment.
	await get_tree().create_timer(1.3).timeout
	if GameManager.state == GameManager.State.FINISHED and _current and _current.name == "Game":
		_open_overlay("results", result)


## Keeps UI a comfortable size on both landscape and portrait screens by
## switching the stretch base resolution with the orientation.
func _update_content_scale() -> void:
	var win := get_tree().root
	var size := Vector2(win.size)
	if size.x <= 0 or size.y <= 0:
		return
	var target := Vector2i(1280, 720) if size.x >= size.y else Vector2i(720, 1280)
	if win.content_scale_size != target:
		win.content_scale_size = target
