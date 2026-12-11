extends Node
## Plays every sound in the game. There is deliberately no music: the only
## background sound is a soft wind loop, which plays only while you are on a
## course and fades out when you cross the finish line.
##
## Two volume sliders in the settings control two audio buses:
##   "SFX"      – all sound effects (jump, boing, impact, voices, applause, clicks)
##   "Ambience" – the background wind
## Every effect is played with a random pitch so repeated sounds stay lively.

const STREAMS := {
	"jump": preload("res://assets/audio/jump.wav"),
	"boing": preload("res://assets/audio/boing.ogg"),
	"impact": preload("res://assets/audio/impact.ogg"),
	"applause": preload("res://assets/audio/applause.ogg"),
	"yeah": preload("res://assets/audio/yeah.ogg"),
	"yohoo": preload("res://assets/audio/yohoo.ogg"),
	"pop": preload("res://assets/audio/pop.wav"),
	"coin": preload("res://assets/audio/coin.wav"),
	"respawn": preload("res://assets/audio/respawn.wav"),
	"whoosh": preload("res://assets/audio/whoosh.wav"),
}
const WIND_STREAM := preload("res://assets/audio/wind.wav")

## Random pitch range per sound [min, max].
const PITCH := {
	"jump": [0.85, 1.2],
	"boing": [0.8, 1.3],
	"impact": [0.75, 1.25],
	"applause": [0.95, 1.05],
	"yeah": [0.85, 1.25],
	"yohoo": [0.85, 1.25],
	"pop": [0.9, 1.15],
	"coin": [0.95, 1.12],
	"respawn": [0.9, 1.1],
	"whoosh": [0.85, 1.2],
}
const VOICES := ["yeah", "yohoo"]

const SFX_BUS := "SFX"
const AMBIENCE_BUS := "Ambience"
const POOL_SIZE := 12
const WIND_BASE_DB := -14.0

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _wind: AudioStreamPlayer
var _wind_boost := 0.0
var _wind_level := 0.0       # 0..1, faded in/out by start_wind()/stop_wind()
var _wind_target := 0.0
var _wind_fade_speed := 1.0
var _wind_owner: Object = null
var _last_play := {}
var _last_voice := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(SFX_BUS)
	_ensure_bus(AMBIENCE_BUS)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.bus = SFX_BUS
		add_child(p)
		_pool.append(p)

	var wind_stream: AudioStreamWAV = WIND_STREAM
	if wind_stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		# Fallback in case the loop chunk was not picked up by the importer.
		wind_stream = WIND_STREAM.duplicate()
		wind_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wind_stream.loop_begin = 0
		wind_stream.loop_end = wind_stream.data.size() / 2
	_wind = AudioStreamPlayer.new()
	_wind.name = "Wind"
	_wind.bus = AMBIENCE_BUS
	_wind.stream = wind_stream
	_wind.volume_db = WIND_BASE_DB
	add_child(_wind)

	SaveManager.settings_changed.connect(_on_settings_changed)
	_apply_volumes()


func _process(delta: float) -> void:
	# Gusts get slightly louder the faster the blob moves.
	_wind_level = move_toward(_wind_level, _wind_target, delta * _wind_fade_speed)
	if _wind_level <= 0.0:
		if _wind.playing:
			_wind.stop()
		return
	if not _wind.playing:
		_wind.play(randf() * _wind.stream.get_length())
	var gust := WIND_BASE_DB + _wind_boost * 6.0
	_wind.volume_db = gust + linear_to_db(maxf(_wind_level, 0.0001))


# ------------------------------------------------------------------ public api
## Plays a sound effect with a random pitch from its PITCH range.
func play(sound: String, volume_db: float = 0.0, min_interval: float = 0.04, pitch_mul: float = 1.0) -> void:
	if not STREAMS.has(sound):
		return
	# Avoid machine-gunning the same sample when many contacts happen at once.
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(sound, -10.0)) < min_interval:
		return
	_last_play[sound] = now
	var range_: Array = PITCH.get(sound, [1.0, 1.0])
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = STREAMS[sound]
	p.pitch_scale = randf_range(range_[0], range_[1]) * pitch_mul
	p.volume_db = volume_db
	p.play()


## Swipe jump. Stronger swipes sound a little deeper and louder.
func play_jump(strength: float = 1.0) -> void:
	var s := clampf(strength, 0.0, 1.0)
	play("jump", lerpf(-12.0, -4.0, s), 0.06, lerpf(1.12, 0.92, s))


## Bounce pads.
func play_boing(strength: float = 1.0) -> void:
	var s := clampf(strength, 0.0, 1.0)
	play("boing", lerpf(-10.0, -2.0, s), 0.06, lerpf(1.12, 0.92, s))


## Landing thud, louder for harder landings.
func play_impact(strength: float) -> void:
	var s := clampf(strength, 0.0, 1.0)
	play("impact", lerpf(-16.0, -3.0, s), 0.08, lerpf(1.15, 0.9, s))


## A random "yeah!" or "yohoo!" (never the same one twice in a row).
func play_voice() -> void:
	var options := VOICES.filter(func(v: String) -> bool: return v != _last_voice)
	_last_voice = options[randi() % options.size()]
	play(_last_voice, -2.0, 0.5)


func play_finish_celebration() -> void:
	play_voice()
	get_tree().create_timer(0.25, true, false, true).timeout.connect(
		func() -> void: play("applause", -3.0, 0.0))


func play_ui() -> void:
	play("pop", -6.0)


## Fades the wind in. `owner` is the game screen that wants it.
func start_wind(owner: Object, fade_time: float = 1.2) -> void:
	_wind_owner = owner
	_wind_target = 1.0
	_wind_fade_speed = 1.0 / maxf(fade_time, 0.01)


## Fades the wind out. With an owner, only if that owner started it (so an old
## game screen being freed cannot silence the new one).
func stop_wind(fade_time: float = 1.5, owner: Object = null) -> void:
	if owner != null and owner != _wind_owner:
		return
	_wind_target = 0.0
	_wind_fade_speed = 1.0 / maxf(fade_time, 0.01)


func is_wind_on() -> bool:
	return _wind_target > 0.0


## Called by the game with the player's speed (0..1) so gusts feel faster.
func set_wind_intensity(amount: float) -> void:
	_wind_boost = clampf(amount, 0.0, 1.0)


# ------------------------------------------------------------------ volumes
func _on_settings_changed(key: String, _value: Variant) -> void:
	if key == "sfx_volume" or key == "ambience_volume":
		_apply_volumes()


func _apply_volumes() -> void:
	_set_bus_volume(SFX_BUS, float(SaveManager.get_setting("sfx_volume")))
	_set_bus_volume(AMBIENCE_BUS, float(SaveManager.get_setting("ambience_volume")))


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	linear = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	# Squared curve feels more natural on a slider than plain linear.
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear * linear, 0.0001)))


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
