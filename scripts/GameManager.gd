extends Node
## Global game flow: which screen is shown, run state, pause and finishing.
##
## GameManager never touches scene nodes directly. It emits signals that the
## Main scene (screen switching) and the Game scene (gameplay) react to.

signal screen_requested(screen: String, data: Dictionary)
signal state_changed(new_state: int)
signal paused_changed(paused: bool)
signal run_finished(result: Dictionary)

enum State { MENU, READY, PLAYING, PAUSED, FINISHED }

## Every course is generated from a seed (see LevelGenerator). Seeds are
## five-digit numbers so they double as a readable map code ("Bane 48213").
const SEED_MIN := 10000
const SEED_MAX := 99999
## On the daily course you are out if you take longer than this (seconds).
const DAILY_LIMIT := 60.0

var state: int = State.MENU
var current_seed: int = SEED_MIN
## True while playing today's course (see daily_seed()).
var is_daily := false
var current_level_id: String = str(SEED_MIN)
var level_info: Dictionary = {}
var last_result: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_input_actions()
	_apply_fullscreen(SaveManager.get_setting("fullscreen"))
	SaveManager.settings_changed.connect(_on_settings_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen") and _is_desktop():
		SaveManager.set_setting("fullscreen", not SaveManager.get_setting("fullscreen"))
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ navigation
func goto_menu() -> void:
	_set_paused(false)
	_set_state(State.MENU)
	screen_requested.emit("menu", {})


## Starts a course. Without a seed a brand new random course is made.
func start_level(seed_value: int = -1) -> void:
	if seed_value < 0:
		seed_value = random_seed()
	current_seed = seed_value
	current_level_id = str(seed_value)
	is_daily = seed_value == daily_seed()
	level_info = {}
	_set_paused(false)
	_set_state(State.READY)
	screen_requested.emit("game", {"level": current_level_id})


## A new random course.
func new_level() -> void:
	start_level(-1)


## Today's course: the same for everyone on the same (UTC) date, with no
## server needed. An online daily leaderboard can use daily_key() as its id.
func start_daily() -> void:
	start_level(daily_seed())


## Date of the daily course, "YYYY-MM-DD" in UTC.
func daily_key(unix_time: float = -1.0) -> String:
	if unix_time < 0.0:
		unix_time = Time.get_unix_time_from_system()
	return Time.get_date_string_from_unix_time(int(unix_time))


## Seed of the daily course for a date (default: today).
func daily_seed(unix_time: float = -1.0) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hinderblob-daily-" + daily_key(unix_time))
	return rng.randi_range(SEED_MIN, SEED_MAX)


## Name shown in the HUD and on the results: "Dagens bane 11.12" or "Bane 48213".
func get_map_title() -> String:
	if is_daily:
		var d := Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_system()))
		return tr("Dagens bane %s") % ("%02d.%02d" % [d.day, d.month])
	return tr("Bane %s") % current_level_id


func random_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var s := rng.randi_range(SEED_MIN, SEED_MAX)
	while str(s) == current_level_id:
		s = rng.randi_range(SEED_MIN, SEED_MAX)
	return s


func restart_level() -> void:
	_set_paused(false)
	_set_state(State.READY)
	screen_requested.emit("game", {"level": current_level_id, "quick": true})


func open_records() -> void:
	screen_requested.emit("records", {})


func open_settings() -> void:
	screen_requested.emit("settings", {})


func open_shop() -> void:
	screen_requested.emit("shop", {})


func open_daily() -> void:
	screen_requested.emit("daily", {})


# ------------------------------------------------------------------ run state
## Called by the Game screen once the course is built.
func set_level_info(info: Dictionary) -> void:
	level_info = info


func notify_run_started() -> void:
	SaveManager.increment_stat("attempts")
	_set_state(State.PLAYING)


func toggle_pause() -> void:
	if state == State.PLAYING or state == State.READY:
		_set_paused(true)
	elif state == State.PAUSED:
		_set_paused(false)


func resume() -> void:
	if state == State.PAUSED:
		_set_paused(false)


## A finished run. `coins_picked` is how many coins were collected on the way.
func finish_run(time: float, coins_picked: int = 0) -> void:
	if state == State.FINISHED:
		return
	_set_state(State.FINISHED)
	var medal := get_medal(time)
	var day := daily_key() if is_daily else ""
	var first_daily := is_daily and SaveManager.get_daily_best(day) < 0.0
	var result := SaveManager.submit_run(current_level_id, time, medal, day)
	result["level_id"] = current_level_id
	result["level_name"] = get_level_info().get("name", "")
	result["medal"] = medal
	result["daily"] = day

	# coins: picked up + finishing + medal + record (+ first daily finish)
	var reward := {"picked": coins_picked, "finish": Catalog.REWARD_FINISH,
		"medal": int(Catalog.REWARD_MEDAL.get(medal, 0)),
		"record": Catalog.REWARD_RECORD if result.get("is_record", false) else 0,
		"daily": Catalog.REWARD_DAILY if first_daily else 0}
	var total := 0
	for k in reward:
		total += int(reward[k])
	SaveManager.add_coins(total)
	result["reward"] = reward
	result["coins_earned"] = total

	if is_daily:
		result["daily_improved"] = SaveManager.submit_daily(day, time)
		if result["daily_improved"] and Online.is_enabled():
			Online.submit_daily(day, time)  # fire and forget; the daily screen fetches later
	last_result = result
	AudioManager.play_finish_celebration()
	run_finished.emit(result)


## The run is over without finishing (the daily course allows at most one minute).
func fail_run(reason: String = "time") -> void:
	if state == State.FINISHED:
		return
	_set_state(State.FINISHED)
	var result := {"out": true, "reason": reason, "time": DAILY_LIMIT, "level_id": current_level_id,
		"daily": daily_key() if is_daily else "", "coins_earned": 0, "medal": ""}
	SaveManager.increment_stat("outs")
	last_result = result
	run_finished.emit(result)


func get_level_info() -> Dictionary:
	return level_info


## Returns "gold", "silver", "bronze" or "" for the given time on the current course.
func get_medal(time: float) -> String:
	if time <= 0.0:
		return ""
	var medals: Dictionary = level_info.get("medals", {})
	for medal in ["gold", "silver", "bronze"]:
		if medals.has(medal) and time <= float(medals[medal]):
			return medal
	return ""


func is_paused() -> bool:
	return state == State.PAUSED


# ------------------------------------------------------------------ internals
var _state_before_pause: int = State.PLAYING


func _set_paused(paused: bool) -> void:
	if paused == get_tree().paused:
		return
	if paused:
		_state_before_pause = state
		_set_state(State.PAUSED)
	elif state == State.PAUSED:
		_set_state(_state_before_pause)
	get_tree().paused = paused
	paused_changed.emit(paused)


func _set_state(new_state: int) -> void:
	if new_state == state:
		return
	state = new_state
	state_changed.emit(state)


func _register_input_actions() -> void:
	_add_key_action("pause", [KEY_ESCAPE, KEY_P])
	_add_key_action("restart", [KEY_R])
	_add_key_action("toggle_fullscreen", [KEY_F11])
	# Make Space/Enter also confirm in menus (ui_accept has them by default).


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)


func _is_desktop() -> bool:
	return OS.has_feature("pc") and not OS.has_feature("web_android") and not OS.has_feature("web_ios")


func _apply_fullscreen(on: bool) -> void:
	if not _is_desktop() or DisplayServer.get_name() == "headless":
		return
	if on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _on_settings_changed(key: String, value: Variant) -> void:
	if key == "fullscreen":
		_apply_fullscreen(bool(value))
