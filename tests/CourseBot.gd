extends Node
## Course feasibility bot for the random courses. For a number of seeds it
## builds the course and, for every section, tries simple swipe strategies
## (angle, power, rhythm, optional air nudge) from a standing start until a
## few of them reach the section's goal. A section nobody can clear fails.
##   godot --headless --fixed-fps 120 res://tests/CourseBot.tscn -- [count] [first_seed]
## or a list of specific seeds:
##   godot --headless --fixed-fps 120 res://tests/CourseBot.tscn -- seeds 48213 10077

const ANGLES := [0.0, -20.0, -35.0, -50.0, -65.0]
const POWERS := [0.55, 0.8, 1.0]
const INTERVALS := [0.25, 0.7]
const NUDGES := [999.0, 0.0, -45.0]
## Strategies that clear most sections; tried first so the bot stays quick.
const FIRST := [[-20.0, 1.0, 0.25, 0.0], [-20.0, 0.8, 0.25, 0.0], [-20.0, 0.8, 0.7, 0.0], [0.0, 0.55, 0.25, 999.0], [-20.0, 1.0, 0.25, -45.0]]
const WINS_NEEDED := 2
const TIME_LIMIT := {"split": 10.0, "valley": 10.0, "ice_pit": 9.0, "boulders": 10.0, "conveyor": 9.0}

var game: Node
var player: Player


func _ready() -> void:
	SaveManager.save_path = "user://coursebot_save.cfg"
	SaveManager.load_data()
	SaveManager.set_setting("tutorial_seen", true)
	var args := OS.get_cmdline_user_args()
	var seeds: Array = []
	if args.size() > 0 and args[0] == "seeds":
		for a in args.slice(1):
			seeds.append(int(a))
	else:
		var count := int(args[0]) if args.size() > 0 else 12
		var first := int(args[1]) if args.size() > 1 else 10000
		var rng := RandomNumberGenerator.new()
		rng.seed = first
		for i in count:
			seeds.append(rng.randi_range(GameManager.SEED_MIN, GameManager.SEED_MAX))

	var strategies: Array = FIRST.duplicate()
	for a in ANGLES:
		for p in POWERS:
			for iv in INTERVALS:
				for n in NUDGES:
					var s := [a, p, iv, n]
					if not s in strategies:
						strategies.append(s)

	var all_ok := true
	var bad: Array = []
	for seed_value in seeds:
		GameManager.current_seed = seed_value
		game = load("res://scenes/Game.tscn").instantiate()
		add_child(game)
		await get_tree().physics_frame
		player = game.player
		game.input_controller.enabled = false
		game.level.player_fell.disconnect(game._on_player_fell)
		var lvl: Level = game.level
		print("seed %d  length %d  gold %.1fs  %s" % [seed_value, int(lvl.course_length), lvl.info["medals"]["gold"], ", ".join(lvl.section_order)])
		for sec: Dictionary in lvl.sections:
			var wins := 0
			var tries := 0
			var best := INF
			for s in strategies:
				tries += 1
				var t: float = await _attempt(sec, s[0], s[1], s[2], s[3])
				if t < INF:
					wins += 1
					best = minf(best, t)
					if wins >= WINS_NEEDED:
						break
			var ok := wins > 0
			if not ok:
				all_ok = false
				bad.append("%d:%s" % [seed_value, sec["name"]])
			print("    %-10s %s  after %2d tries   best %.2fs" % [sec["name"], "ok  " if ok else "FAIL", tries, best])
		game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("ALL COURSES OK" if all_ok else "IMPOSSIBLE SECTIONS: " + ", ".join(bad))
	get_tree().quit(0 if all_ok else 1)


func _attempt(sec: Dictionary, angle: float, power: float, interval: float, nudge: float) -> float:
	player.controls_enabled = true
	var start: Vector2 = sec["start"]
	player.respawn_at(start)
	for i in 50:
		await get_tree().physics_frame
	var dir := Vector2.RIGHT.rotated(deg_to_rad(angle))
	var t := 0.0
	var since := 99.0
	var prev_vy := 0.0
	var nudged := false
	var dt := 1.0 / Engine.physics_ticks_per_second
	var limit: float = TIME_LIMIT.get(sec["name"], 8.0)
	var fail_y := maxf(start.y, float(sec["max_goal_y"])) + 380.0
	while t < limit:
		if player.can_full_swipe() and since >= interval:
			player.apply_swipe(dir, power)
			since = 0.0
			nudged = false
		elif nudge < 900.0 and not nudged and not player.touching and prev_vy < 0.0 and player.linear_velocity.y >= 0.0:
			player.apply_swipe(Vector2.RIGHT.rotated(deg_to_rad(nudge)), 1.0)
			nudged = true
		prev_vy = player.linear_velocity.y
		await get_tree().physics_frame
		t += dt
		since += dt
		var pos := player.global_position
		if pos.y > fail_y:
			return INF
		if pos.x >= float(sec["goal_x"]) and pos.y <= float(sec["max_goal_y"]):
			return t
	return INF
