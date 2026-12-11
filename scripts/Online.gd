extends Node
## Online leaderboard for the daily course (autoload "Online").
##
## Uses a free Supabase project (Postgres + REST API). The project URL and its
## public "anon" key go in res://online_config.cfg:
##
##   [supabase]
##   url="https://xxxxxxxx.supabase.co"
##   anon_key="eyJ..."
##
## and the table is created with docs/supabase_setup.sql. Without a config
## the game works offline and the daily screen says so.
##
## Every call is a coroutine: `var data = await Online.fetch_daily(day)`.

const CONFIG_PATH := "res://online_config.cfg"
const TIMEOUT := 8.0

signal submits_done

var url := ""
var anon_key := ""
var _submits := 0  # submits still on their way (fetches wait for them)


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		configure(str(cfg.get_value("supabase", "url", "")), str(cfg.get_value("supabase", "anon_key", "")))


func configure(base_url: String, key: String) -> void:
	url = base_url.strip_edges().trim_suffix("/")
	anon_key = key.strip_edges()


func is_enabled() -> bool:
	return url != "" and anon_key != ""


## The day's leaderboard: the fastest and the slowest time (both under one
## minute, slower runs are out and never sent).
## {ok, record: {name, time, me}, slowest: {name, time, me}} – empty dicts if nobody has finished.
func fetch_daily(day: String) -> Dictionary:
	if not is_enabled():
		return {"ok": false, "error": "offline"}
	while _submits > 0:
		await submits_done  # so a time that was just sent shows up
	var base := "/rest/v1/daily_runs?select=name,time_ms,player_id&day=eq.%s&limit=1" % day
	var fast: Dictionary = await _request(HTTPClient.METHOD_GET, base + "&order=time_ms.asc,created_at.asc")
	if not fast["ok"]:
		return fast
	var slow: Dictionary = await _request(HTTPClient.METHOD_GET, base + "&order=time_ms.desc,created_at.asc")
	if not slow["ok"]:
		return slow
	return {"ok": true, "record": _entry(fast["data"]), "slowest": _entry(slow["data"])}


func _entry(rows: Variant) -> Dictionary:
	if not rows is Array or (rows as Array).is_empty():
		return {}
	var r: Dictionary = rows[0]
	return {"name": str(r.get("name", "?")), "time": float(r.get("time_ms", 0)) / 1000.0,
		"me": str(r.get("player_id", "")) == SaveManager.get_player_id()}


## Sends a time for the day. The server keeps each player's best time.
func submit_daily(day: String, time: float) -> bool:
	if not is_enabled():
		return false
	var name := SaveManager.get_player_name()
	if name == "":
		name = "Blob%s" % SaveManager.get_player_id().left(4).to_upper()
	var body := JSON.stringify({"day": day, "player_id": SaveManager.get_player_id(), "name": name,
		"time_ms": int(round(time * 1000.0))})
	_submits += 1
	var res: Dictionary = await _request(HTTPClient.METHOD_POST, "/rest/v1/daily_runs?on_conflict=day,player_id",
		["Content-Type: application/json", "Prefer: resolution=merge-duplicates,return=minimal"], body)
	_submits -= 1
	if _submits == 0:
		submits_done.emit()
	return res["ok"]


## Fetches the day's leaderboard and hands it to `callback` – unless the screen
## that asked has been closed in the meantime.
func fetch_daily_then(day: String, callback: Callable) -> void:
	var data: Dictionary = await fetch_daily(day)
	if callback.is_valid():
		callback.call(data)


# ------------------------------------------------------------------ http
func _request(method: int, path: String, extra_headers: Array = [], body: String = "") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	var headers := PackedStringArray(["apikey: " + anon_key, "Authorization: Bearer " + anon_key, "Accept: application/json"])
	for h in extra_headers:
		headers.append(h)
	var err := http.request(url + path, headers, method, body)
	if err != OK:
		http.queue_free()
		return {"ok": false, "error": "request %d" % err}
	var res: Array = await http.request_completed
	http.queue_free()
	var result: int = res[0]
	var code: int = res[1]
	var text := (res[3] as PackedByteArray).get_string_from_utf8()
	if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
		return {"ok": false, "error": "http %d/%d %s" % [result, code, text.left(200)]}
	return {"ok": true, "data": JSON.parse_string(text) if text != "" else null, "headers": res[2]}

