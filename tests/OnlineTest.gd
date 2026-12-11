extends Node
## Tests the online daily leaderboard against tests/mock_supabase.py:
##   python3 tests/mock_supabase.py 8765 &
##   godot --headless res://tests/OnlineTest.tscn -- 8765

var _failures := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func _ready() -> void:
	SaveManager.save_path = "user://test_online.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.load_data()
	var args := OS.get_cmdline_user_args()
	var port := args[0] if args.size() > 0 else "8765"
	var day := GameManager.daily_key()

	print("[online leaderboard]")
	Online.configure("http://127.0.0.1:%s/" % port, "wrong-key")
	var bad: Dictionary = await Online.fetch_daily(day)
	check(not bad["ok"], "wrong key is refused")
	Online.configure("http://127.0.0.1:%s/" % port, "test-key")
	check(Online.is_enabled(), "online is enabled with a url and key")

	var d: Dictionary = await Online.fetch_daily(day)
	check(d["ok"], "fetch works")
	check(d["record"]["name"] == "Rask" and is_equal_approx(d["record"]["time"], 21.5), "fastest is Rask 21.5 s")
	check(d["slowest"]["name"] == "Treig" and is_equal_approx(d["slowest"]["time"], 58.9), "slowest is Treig 58.9 s")
	var empty: Dictionary = await Online.fetch_daily("1999-01-01")
	check(empty["ok"] and empty["record"].is_empty() and empty["slowest"].is_empty(), "a day without times gives empty values")

	SaveManager.set_player_name("Tester")
	Online.submit_daily(day, 59.5)  # not awaited: fetch must wait for it
	d = await Online.fetch_daily(day)
	check(d["slowest"]["name"] == "Tester" and d["slowest"]["me"], "a new slowest time shows up right away")
	check(await Online.submit_daily(day, 12.0), "faster time accepted")
	d = await Online.fetch_daily(day)
	check(d["record"]["name"] == "Tester" and is_equal_approx(d["record"]["time"], 12.0) and d["record"]["me"], "faster time is the new fastest")
	check(d["slowest"]["name"] == "Treig", "the server keeps only your best time")
	check(not await Online.submit_daily(day, 61.0), "over one minute is refused (out)")

	var done := [false]
	var cb := func(data: Dictionary) -> void: done[0] = data["ok"]
	Online.fetch_daily_then(day, cb)
	await get_tree().create_timer(1.0).timeout
	check(done[0], "callback version delivers the data")

	print("")
	print("ALL ONLINE TESTS PASSED" if _failures == 0 else "%d ONLINE TEST(S) FAILED" % _failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	get_tree().quit(1 if _failures else 0)
