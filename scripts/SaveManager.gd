extends Node
## Local persistence for settings, personal records and run history.
##
## Everything is stored in a single ConfigFile under user://.

signal settings_changed(key: String, value: Variant)
signal records_changed(level_id: String)
## Coins, owned items or equipped items changed.
signal wallet_changed

## Tests point this at a separate file so they never touch real records.
var save_path := "user://hinderblob_save.cfg"
const SAVE_VERSION := 2
const HISTORY_SIZE := 15
const MAP_MEMORY := 60
const MEDAL_RANK := {"": 0, "bronze": 1, "silver": 2, "gold": 3}

const DEFAULT_SETTINGS := {
	"sfx_volume": 0.8,        # 0..1, all sound effects
	"ambience_volume": 0.6,   # 0..1, background wind
	"language": "",           # "nb", "en" or "" = follow the device language
	"aim_arrow": true,
	"fullscreen": false,
	"tutorial_seen": false,
}

var _cfg := ConfigFile.new()


func _ready() -> void:
	load_data()


# ------------------------------------------------------------------ file io
func load_data() -> void:
	_cfg = ConfigFile.new()
	var err := _cfg.load(save_path)
	if err != OK:
		_cfg = ConfigFile.new()
		_cfg.set_value("meta", "version", SAVE_VERSION)
		save_data()
	elif int(_cfg.get_value("meta", "version", 1)) < 2:
		# version 1 had one fixed level; its records do not apply to random maps
		for section in _cfg.get_sections():
			if section.begins_with("level_"):
				_cfg.erase_section(section)
		save_data()


func save_data() -> void:
	_cfg.set_value("meta", "version", SAVE_VERSION)
	var err := _cfg.save(save_path)
	if err != OK:
		push_warning("HINDERBLOB: could not save data (error %d)" % err)


# ------------------------------------------------------------------ settings
func get_setting(key: String) -> Variant:
	return _cfg.get_value("settings", key, DEFAULT_SETTINGS.get(key))


func set_setting(key: String, value: Variant) -> void:
	if get_setting(key) == value:
		return
	_cfg.set_value("settings", key, value)
	save_data()
	settings_changed.emit(key, value)


# ------------------------------------------------------------------ records
# Every course is random, so records are kept per map code ("map_48213") for
# the most recent maps, next to overall statistics, medal counts and a
# history of recent runs (section "stats").

func _section(level_id: String) -> String:
	return "map_" + level_id


func get_best_time(level_id: String) -> float:
	return float(_cfg.get_value(_section(level_id), "best_time", -1.0))


func has_best_time(level_id: String) -> bool:
	return get_best_time(level_id) > 0.0


## Most recent runs (newest first): [{time, date, map, medal, record, daily}].
## `daily` is the date ("YYYY-MM-DD") for runs on that day's course, else "".
func get_history() -> Array:
	return _cfg.get_value("stats", "history", [])


## Overall statistics: "attempts", "finishes", "falls", "maps", and the medal
## counts "gold", "silver", "bronze" (best medal per map).
func get_stat(stat: String) -> int:
	return int(_cfg.get_value("stats", stat, 0))


func increment_stat(stat: String, amount: int = 1) -> void:
	_cfg.set_value("stats", stat, get_stat(stat) + amount)
	save_data()


## Stores a finished run. Returns a summary used by the results screen.
## `is_record` means the run beat an earlier time on the same map.
func submit_run(level_id: String, time: float, medal: String = "", daily: String = "") -> Dictionary:
	var section := _section(level_id)
	var previous_best := get_best_time(level_id)
	var first_finish := previous_best <= 0.0
	var is_record := not first_finish and time < previous_best

	if first_finish or is_record:
		_cfg.set_value(section, "best_time", time)
		_cfg.set_value(section, "best_date", Time.get_unix_time_from_system())
	if first_finish:
		_cfg.set_value("stats", "maps", get_stat("maps") + 1)
		_remember_map(level_id)

	# medal counts: only the best medal per map counts
	var old_medal: String = _cfg.get_value(section, "medal", "")
	if MEDAL_RANK.get(medal, 0) > MEDAL_RANK.get(old_medal, 0):
		if old_medal != "":
			_cfg.set_value("stats", old_medal, get_stat(old_medal) - 1)
		_cfg.set_value("stats", medal, get_stat(medal) + 1)
		_cfg.set_value(section, "medal", medal)

	var history: Array = get_history().duplicate()
	history.push_front({"time": time, "date": Time.get_unix_time_from_system(), "map": level_id,
		"medal": medal, "record": is_record, "daily": daily})
	while history.size() > HISTORY_SIZE:
		history.pop_back()
	_cfg.set_value("stats", "history", history)
	_cfg.set_value("stats", "finishes", get_stat("finishes") + 1)
	save_data()
	records_changed.emit(level_id)

	return {
		"time": time,
		"is_record": is_record,
		"previous_best": previous_best,
		"best": time if first_finish or is_record else previous_best,
		"first_finish": first_finish,
	}


## Keeps per-map records only for the most recent MAP_MEMORY maps.
func _remember_map(level_id: String) -> void:
	var maps: Array = _cfg.get_value("stats", "recent_maps", []).duplicate()
	maps.erase(level_id)
	maps.push_front(level_id)
	while maps.size() > MAP_MEMORY:
		var old: String = maps.pop_back()
		if _cfg.has_section(_section(old)):
			_cfg.erase_section(_section(old))
	_cfg.set_value("stats", "recent_maps", maps)


## Deletes all records and statistics (settings are kept).
func reset_records() -> void:
	for section in _cfg.get_sections():
		if section == "stats" or section.begins_with("map_"):
			_cfg.erase_section(section)
	save_data()
	records_changed.emit("")


# ------------------------------------------------------------------ wallet & shop
# Section "wallet": coins, owned items ("ball:gold", "biome:jungle") and what
# is equipped. Free items (price 0) are always owned.

func get_coins() -> int:
	return int(_cfg.get_value("wallet", "coins", 0))


func add_coins(amount: int) -> void:
	if amount == 0:
		return
	_cfg.set_value("wallet", "coins", maxi(0, get_coins() + amount))
	_cfg.set_value("wallet", "earned", int(_cfg.get_value("wallet", "earned", 0)) + maxi(amount, 0))
	save_data()
	wallet_changed.emit()


func owns(category: String, id: String) -> bool:
	if not Catalog.items(category).has(id):
		return false
	if Catalog.price(category, id) == 0:
		return true
	return ("%s:%s" % [category, id]) in _cfg.get_value("wallet", "owned", [])


## Buys an item if there are enough coins. Returns true on success.
func buy(category: String, id: String) -> bool:
	if owns(category, id) or not Catalog.items(category).has(id):
		return false
	var cost := Catalog.price(category, id)
	if get_coins() < cost:
		return false
	var owned: Array = _cfg.get_value("wallet", "owned", []).duplicate()
	owned.append("%s:%s" % [category, id])
	_cfg.set_value("wallet", "owned", owned)
	_cfg.set_value("wallet", "coins", get_coins() - cost)
	save_data()
	wallet_changed.emit()
	return true


func equip(category: String, id: String) -> bool:
	if not owns(category, id):
		return false
	_cfg.set_value("wallet", "equipped_" + category, id)
	save_data()
	wallet_changed.emit()
	return true


func get_equipped(category: String) -> String:
	var id := str(_cfg.get_value("wallet", "equipped_" + category, Catalog.DEFAULTS.get(category, "")))
	return id if owns(category, id) else str(Catalog.DEFAULTS.get(category, ""))


## Random id that identifies this player on the online daily leaderboard.
func get_player_id() -> String:
	var id := str(_cfg.get_value("profile", "player_id", ""))
	if id == "":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 32:
			id += "0123456789abcdef"[rng.randi_range(0, 15)]
		_cfg.set_value("profile", "player_id", id)
		save_data()
	return id


func get_player_name() -> String:
	return str(_cfg.get_value("profile", "name", ""))


func set_player_name(n: String) -> void:
	_cfg.set_value("profile", "name", n.strip_edges().left(16))
	save_data()


## Best time on a day's course ("YYYY-MM-DD"), or -1.
func get_daily_best(day: String) -> float:
	return float(_cfg.get_value("daily", day, -1.0))


## Stores a daily time if it is the best of that day; returns true if it was.
func submit_daily(day: String, time: float) -> bool:
	var best := get_daily_best(day)
	if best > 0.0 and time >= best:
		return false
	_cfg.set_value("daily", day, time)
	# keep only the last 30 days
	var keys: PackedStringArray = _cfg.get_section_keys("daily") if _cfg.has_section("daily") else PackedStringArray()
	if keys.size() > 30:
		var sorted := Array(keys)
		sorted.sort()
		for k in sorted.slice(0, sorted.size() - 30):
			_cfg.erase_section_key("daily", k)
	save_data()
	return true


# ------------------------------------------------------------------ helpers
## Formats seconds as MM:SS.mmm (never rounded to whole seconds).
static func format_time(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--.---"
	var total_ms := int(round(seconds * 1000.0))
	var minutes := total_ms / 60000
	var secs := (total_ms / 1000) % 60
	var ms := total_ms % 1000
	return "%02d:%02d.%03d" % [minutes, secs, ms]


## Formats a time difference as +1.234 / -0.512.
static func format_delta(delta: float) -> String:
	var sign_char := "+" if delta >= 0.0 else "-"
	return "%s%.3f" % [sign_char, absf(delta)]
