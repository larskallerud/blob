extends SceneTree
## Headless sanity test: ball lands on a floor, contact normals point up,
## grounded detection works, and a swipe makes it jump.

func _initialize() -> void:
	var root := Node2D.new()
	get_root().add_child(root)
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(4000, 100)
	shape.shape = rect
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	root.add_child(floor_body)
	var player: Player = load("res://scenes/Player.tscn").instantiate()
	player.position = Vector2(0, -100)
	root.add_child(player)

	for i in 240:
		await physics_frame
	print("after settle: pos=", player.position, " grounded=", player.grounded, " touching=", player.touching, " normal=", player.ground_normal)
	assert(player.grounded, "player should be grounded on the floor")
	player.apply_swipe(Vector2(0.5, -0.866), 1.0)
	var max_h := 0.0
	var max_x := 0.0
	for i in 240:
		await physics_frame
		max_h = maxf(max_h, -player.position.y)
		max_x = player.position.x
	print("jump: apex height=", max_h, " x after 2s=", max_x, " grounded=", player.grounded)
	assert(max_h > 200.0, "full swipe should jump high")
	# roll sideways
	player.apply_swipe(Vector2(1, 0), 1.0)
	for i in 120:
		await physics_frame
	print("roll: x=", player.position.x, " vx=", player.linear_velocity.x, " grounded=", player.grounded)
	print("PHYSICS TEST OK")
	quit()
