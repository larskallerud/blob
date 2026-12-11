class_name Game
extends Node2D
## Gameplay screen. Builds the course, spawns the blob and wires together
## input -> player, level events -> timer/HUD, and the finish -> GameManager.
##
## There are no checkpoints: if the blob falls off the course, the run
## restarts from the start of the same map with the clock reset.

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
## Air time (s) before a "yeah!"/"yohoo!" may be shouted.
const VOICE_MIN_AIR := 0.3
## Average chance per second of a voice line while flying.
const VOICE_CHANCE := 1.6
const VOICE_COOLDOWN := 1.8

@onready var input_controller: InputController = $InputController
@onready var timer: TimerManager = $TimerManager
@onready var camera: Camera2D = $Camera
@onready var hud: HUD = $HUD
@onready var confetti: CPUParticles2D = $Confetti

var level: Level
var player: Player
var _air_time := 0.0
var _voiced_this_jump := false
var _voice_cooldown := 0.0
var _restarting := false
var _coins := 0
var _finished := false
var _cam_look := Vector2.ZERO


func _ready() -> void:
	level = LevelGenerator.generate(GameManager.current_seed)
	add_child(level)
	move_child(level, 0)
	GameManager.set_level_info(level.info)

	player = PLAYER_SCENE.instantiate()
	player.position = level.get_spawn_position()
	add_child(player)

	camera.limit_left = level.camera_limit_left
	camera.limit_right = level.camera_limit_right
	camera.limit_bottom = level.camera_limit_bottom
	camera.global_position = player.global_position
	_update_zoom()
	get_viewport().size_changed.connect(_update_zoom)
	camera.reset_smoothing()

	# input -> player
	input_controller.swipe_changed.connect(_on_swipe_changed)
	input_controller.swipe_released.connect(_on_swipe_released)
	input_controller.swipe_cancelled.connect(func() -> void: player.aim_arrow.hide_aim())
	# player feedback
	player.jumped.connect(_on_player_jumped)
	player.landed.connect(func(impact: float) -> void: AudioManager.play_impact(impact))
	# level events
	level.player_fell.connect(_on_player_fell)
	level.finish_crossed.connect(_on_finish_crossed)
	level.coin_collected.connect(_on_coin_collected)

	hud.setup(self)
	AudioManager.start_wind(self)


func _exit_tree() -> void:
	AudioManager.stop_wind(0.4, self)


func _process(delta: float) -> void:
	if player == null:
		return
	# Camera: follow with a little look-ahead in the direction of travel.
	var v := player.linear_velocity
	var target_look := Vector2(clampf(v.x * 0.28, -260.0, 260.0), clampf(v.y * 0.12, -80.0, 140.0))
	_cam_look = _cam_look.lerp(target_look, clampf(delta * 2.5, 0.0, 1.0))
	camera.global_position = player.global_position + _cam_look + Vector2(0, -40)
	AudioManager.set_wind_intensity(player.get_speed_ratio())
	hud.update_time(timer.get_time(), timer.running)
	# The daily course allows at most one minute.
	if GameManager.is_daily and timer.running and not _finished and timer.get_time() >= GameManager.DAILY_LIMIT:
		_time_out()


func _update_zoom() -> void:
	# Show roughly the same slice of the world on every screen shape.
	var size := get_viewport().get_visible_rect().size
	var visible_width := 1250.0 if size.x >= size.y else 820.0
	var z := minf(size.x / visible_width, size.y / 700.0)
	camera.zoom = Vector2(z, z)


func _physics_process(delta: float) -> void:
	if player == null or _finished or _restarting:
		return
	_maybe_shout(delta)


## Random "yeah!" / "yohoo!" while the blob is flying.
func _maybe_shout(delta: float) -> void:
	_voice_cooldown = maxf(0.0, _voice_cooldown - delta)
	if player.touching:
		_air_time = 0.0
		_voiced_this_jump = false
		return
	_air_time += delta
	if _voiced_this_jump or _voice_cooldown > 0.0 or _air_time < VOICE_MIN_AIR:
		return
	if player.linear_velocity.length() < 250.0:
		return
	if randf() < VOICE_CHANCE * delta:
		AudioManager.play_voice()
		_voiced_this_jump = true
		_voice_cooldown = VOICE_COOLDOWN


# ------------------------------------------------------------------ input
func _on_swipe_changed(direction: Vector2, power: float) -> void:
	if _finished or not SaveManager.get_setting("aim_arrow"):
		player.aim_arrow.hide_aim()
		return
	var mode := AimArrow.Mode.NONE
	if player.can_full_swipe():
		mode = AimArrow.Mode.FULL
	elif player.air_nudge_available:
		mode = AimArrow.Mode.AIR
	player.aim_arrow.set_aim(direction, power, mode)


func _on_swipe_released(direction: Vector2, power: float) -> void:
	player.aim_arrow.hide_aim()
	if _finished or _restarting:
		return
	if not timer.running:
		timer.start()
		GameManager.notify_run_started()
		hud.on_run_started()
	player.apply_swipe(direction, power)


func _on_player_jumped(power: float, on_ground: bool) -> void:
	AudioManager.play_jump(power if on_ground else power * 0.5)
	hud.on_player_swiped(on_ground)


# ------------------------------------------------------------------ level events
func _on_player_fell(_p: Player) -> void:
	if _restarting or _finished:
		return
	_restarting = true
	SaveManager.increment_stat("falls")
	input_controller.enabled = false
	player.controls_enabled = false
	player.aim_arrow.hide_aim()
	timer.stop(0.0)
	hud.flash()
	AudioManager.play("respawn", -6.0)
	# Back to the start of the same map, with a fresh clock.
	GameManager.restart_level()


func _on_finish_crossed(p: Player) -> void:
	if _finished:
		return
	_finished = true
	level.disable_coins()
	# Interpolate the exact moment the front of the blob reached the line.
	var overshoot := 0.0
	var vx := p.linear_velocity.x
	if vx > 1.0:
		var front := p.global_position.x + Player.RADIUS
		overshoot = clampf((front - level.get_finish_x()) / vx, 0.0, 1.0 / Engine.physics_ticks_per_second)
	if not timer.running:
		timer.start()  # (only possible in tests: crossing without swiping)
	var final_time := timer.stop(overshoot)
	input_controller.enabled = false
	player.controls_enabled = false
	player.aim_arrow.hide_aim()
	confetti.global_position = p.global_position + Vector2(0, -60)
	confetti.restart()
	confetti.emitting = true
	hud.on_finished(final_time)
	AudioManager.stop_wind(2.0)
	GameManager.finish_run(final_time, _coins)


func _on_coin_collected(_c: Coin) -> void:
	if _finished:
		return  # coins after the finish line do not count
	_coins += 1
	AudioManager.play("coin", -6.0, 0.03)
	hud.update_coins(_coins)


func _time_out() -> void:
	_finished = true
	level.disable_coins()
	timer.stop(0.0)
	input_controller.enabled = false
	player.controls_enabled = false
	player.aim_arrow.hide_aim()
	hud.flash()
	hud.on_time_out()
	AudioManager.play("respawn", -4.0, 0.0, 0.7)
	AudioManager.stop_wind(1.0)
	GameManager.fail_run("time")
