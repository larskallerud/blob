class_name KillZone
extends Area2D
## Invisible area under the course. Touching it means the blob fell off.

signal player_fell(player: Player)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	body_entered.connect(func(body: Node) -> void:
		if body is Player:
			player_fell.emit(body))
