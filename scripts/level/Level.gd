class_name Level
extends Node2D
## Root of a course (built by LevelGenerator). Collects the finish line and
## kill zones and forwards their events as signals so the Game scene does not
## need to know the course's internal layout.

signal finish_crossed(player: Player)
signal player_fell(player: Player)
signal coin_collected(coin: Coin)

@export var level_id: String = "01"
## Camera limits for this level.
@export var camera_limit_left: int = -460
@export var camera_limit_right: int = 10300
@export var camera_limit_bottom: int = 1150

## Filled in by LevelGenerator: name, seed and medal targets.
var info: Dictionary = {}
## Section metadata for the course bot: [{name, start, goal_x, max_goal_y}].
var sections: Array = []
var section_order: Array = []
var course_length := 0.0
var coin_count := 0
var coins_enabled := true
var biome := Biome.DEFAULT


func _ready() -> void:
	for f in find_children("*", "FinishLine", true, false):
		(f as FinishLine).crossed.connect(func(p: Player) -> void: finish_crossed.emit(p))
	for k in find_children("*", "KillZone", true, false):
		(k as KillZone).player_fell.connect(func(p: Player) -> void: player_fell.emit(p))
	for c in find_children("*", "Coin", true, false):
		(c as Coin).collected.connect(func(coin: Coin) -> void: coin_collected.emit(coin))


func get_spawn_position() -> Vector2:
	var spawn := get_node_or_null("Spawn") as Node2D
	return spawn.global_position if spawn else Vector2.ZERO


func get_finish_x() -> float:
	var finishes := find_children("*", "FinishLine", true, false)
	return (finishes[0] as Node2D).global_position.x if finishes.size() > 0 else INF


## After the finish (or when the run is over) the coins can no longer be taken.
func disable_coins() -> void:
	coins_enabled = false
	for c in find_children("*", "Coin", true, false):
		(c as Coin).set_deferred("monitoring", false)
