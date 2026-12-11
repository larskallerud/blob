@tool
class_name FinishLine
extends Area2D
## The finish: a chequered arch. Emits `crossed` when the blob touches the line.

signal crossed(player: Player)

@export var height: float = 220.0

var _done := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 2400)
	cs.shape = rect
	cs.position = Vector2(0, -1100)
	add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _done or not body is Player:
		return
	_done = true
	crossed.emit(body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := 16.0
	var cell := 16.0
	# posts
	for x in [-90.0, 90.0]:
		var rows := int(height / cell)
		for r in rows:
			for c in 2:
				var dark := (r + c) % 2 == 0
				draw_rect(Rect2(x - w * 0.5 + c * w * 0.5, -height + r * cell, w * 0.5, cell), Color("2b2140") if dark else Color.WHITE)
	# banner
	var bh := 44.0
	var by := -height - bh + 6.0 + sin(_t * 2.0) * 2.0
	# the banner takes the colour of the player's ball (the rainbow ball's keeps changing)
	var col := Catalog.equipped_ball_color()
	var tree := Engine.get_main_loop() as SceneTree
	var save := tree.root.get_node_or_null("SaveManager") if tree else null
	if save and Catalog.ball_special(str(save.get_equipped("ball"))) == "rainbow":
		col = Color.from_hsv(fmod(_t * 0.25, 1.0), 0.62, 1.0)
	var bc := Catalog.banner_colors(col)
	draw_rect(Rect2(-110, by, 220, bh), bc[0])
	draw_rect(Rect2(-110, by + bh - 6, 220, 6), bc[1])
	var font := UITheme.font(700)
	if (bc[2] as Color).a > 0.0:
		draw_string_outline(font, Vector2(-110, by + 33), tr("MÅL"), HORIZONTAL_ALIGNMENT_CENTER, 220, 30, 6, bc[2])
	draw_string(font, Vector2(-110, by + 33), tr("MÅL"), HORIZONTAL_ALIGNMENT_CENTER, 220, 30, Color.WHITE)
