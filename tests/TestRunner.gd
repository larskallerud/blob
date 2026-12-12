extends Node
## Integration test. Run headless:
##   godot --headless res://tests/TestRunner.tscn
## Exits with code 0 if all checks pass, 1 otherwise.

var _failures := 0
var main: Node


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func game() -> Node:
	return main.get_node("ScreenRoot").get_child(0)


func _ready() -> void:
	# use a separate save file so the tests never touch real records
	SaveManager.save_path = "user://test_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.load_data()
	SaveManager.set_setting("tutorial_seen", false)
	Localization.set_language("nb")
	Online.configure("", "")  # never send test runs to the real leaderboard

	print("[random courses]")
	var a := LevelGenerator.generate(12345)
	var b := LevelGenerator.generate(12345)
	var c := LevelGenerator.generate(54321)
	check(a.section_order == b.section_order and _terrain_sig(a) == _terrain_sig(b), "same seed gives the same course")
	check(_terrain_sig(a) != _terrain_sig(c), "different seeds give different courses")
	check(a.sections.size() >= 5 and a.course_length > 6000.0, "course has several sections (%s, %d px)" % [", ".join(a.section_order), int(a.course_length)])
	var md: Dictionary = a.info["medals"]
	check(md["gold"] == 10.0 and md["silver"] == 20.0 and md["bronze"] == 30.0, "medals: gold 10 s, silver 20 s, bronze 30 s (%s)" % md)
	var lengths: Array = []
	for i in 30:
		var l := LevelGenerator.generate(20000 + i * 977)
		lengths.append(l.course_length)
		l.free()
	check(lengths.min() > 6000.0 and lengths.max() < 16000.0, "30 random courses have a sensible length (%d..%d px)" % [int(lengths.min()), int(lengths.max())])
	a.free()
	b.free()
	c.free()

	print("[sound]")
	var layout := load("res://default_bus_layout.tres") as AudioBusLayout
	check(layout != null and AudioServer.get_bus_name(1) == "SFX" and AudioServer.get_bus_name(2) == "Ambience", "sound buses come from the bus layout (adding buses at runtime silences the web version)")

	print("[fall-guys obstacles]")
	var wanted := {"conveyor": "Conveyor", "crumble": "CrumbleTile", "pistons": "Piston", "seesaw": "Seesaw"}
	var seen := {}
	var parts_ok := true
	for i in 80:
		var lv := LevelGenerator.generate(60000 + i * 131)
		for sec in wanted:
			if lv.section_order.has(sec):
				seen[sec] = true
				if lv.find_children("*", wanted[sec], true, false).is_empty():
					parts_ok = false
		lv.free()
	check(seen.size() == wanted.size(), "all new obstacles show up in random courses (%s)" % ", ".join(seen.keys()))
	check(parts_ok, "each new section really holds its obstacle")
	check(is_equal_approx(Piston.height_at(0.0), 0.0) and Piston.height_at(0.3) > 0.99 and Piston.height_at(0.9) < 0.01, "pistons rise, hold and sink back")
	var tile := CrumbleTile.new()
	add_child(tile)
	tile.state = CrumbleTile.State.SHAKING
	tile._timer = tile.shake_time
	await wait(tile.shake_time + 0.2)
	check(tile.state == CrumbleTile.State.FALLEN, "a crumbling tile falls after shaking")
	tile.return_time = 0.3
	tile._timer = 0.3
	await wait(0.5)
	check(tile.state == CrumbleTile.State.IDLE, "a fallen tile comes back")
	tile.queue_free()
	var saw_seed := -1
	for i in 200:
		var probe := LevelGenerator.generate(61000 + i)
		var saws := probe.find_children("*", "Seesaw", true, false)
		if not saws.is_empty():
			saw_seed = 61000 + i
			check((saws[0] as Seesaw).max_angle_deg >= 26.0, "the seesaw tips steeply enough to slide off (%.0f°)" % (saws[0] as Seesaw).max_angle_deg)
		probe.free()
		if saw_seed > 0:
			break
	var no_barrels := true
	for i in 60:
		var probe := LevelGenerator.generate(62000 + i * 7)
		no_barrels = no_barrels and not probe.section_order.has("boulders")
		probe.free()
	check(no_barrels, "no rolling barrels any more")
	var belt := Conveyor.new()
	check(belt.speed < 0.0, "conveyor belts push the blob backwards")
	belt.free()

	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await wait(0.6)
	print("[menu]")
	check(game().name == "MainMenu", "main menu is shown first")

	print("[game start]")
	GameManager.start_level(12345)
	await wait(1.2)
	var g := game()
	var map_id: String = GameManager.current_level_id
	check(map_id == "12345", "map code is the seed")
	check(AudioManager.is_wind_on(), "wind blows while playing")
	check(AudioManager.STREAMS.has("jump") and AudioManager.STREAMS.has("boing"), "separate jump and bounce-pad sounds")
	check(g.name == "Game", "game screen loaded")
	var player: Player = g.player
	check(player != null, "player spawned")
	check(player.grounded, "player rests on the ground at the start")
	check(not g.timer.running, "timer waits for the first swipe")

	print("[swipe]")
	var start_x := player.global_position.x
	_mouse(MOUSE_BUTTON_LEFT, true, Vector2(640, 420))
	_motion(Vector2(760, 320))
	await wait(0.05)
	_motion(Vector2(840, 260))
	_mouse(MOUSE_BUTTON_LEFT, false, Vector2(840, 260))
	await wait(0.3)
	check(g.timer.running, "timer started on first swipe")
	check(GameManager.state == GameManager.State.PLAYING, "state is PLAYING")
	check(player.linear_velocity.x > 100.0 or player.global_position.x > start_x + 20.0, "swipe pushed the blob forward")
	check(player.global_position.y < -40.0, "swipe made the blob jump")
	await wait(1.5)

	print("[fall -> restart from the start]")
	player.respawn_at(Vector2(350, 650))  # inside the kill zone under the start
	await wait(1.2)
	check(SaveManager.get_stat("falls") == 1, "fall was counted")
	check(game().name == "Game" and game() != g, "falling restarts the run")
	check(GameManager.current_level_id == map_id, "restart is on the same map")
	g = game()
	player = g.player
	check(not g.timer.running and g.timer.get_time() == 0.0, "clock reset after the fall")
	check(player.global_position.distance_to(g.level.get_spawn_position()) < 60.0, "blob back at the start")
	check(GameManager.state == GameManager.State.READY, "waiting for the first swipe again")
	_mouse(MOUSE_BUTTON_LEFT, true, Vector2(640, 420))
	_motion(Vector2(840, 260))
	_mouse(MOUSE_BUTTON_LEFT, false, Vector2(840, 260))
	await wait(0.3)
	check(g.timer.running, "new run starts on the next swipe")

	print("[pause]")
	GameManager.toggle_pause()
	var t0: float = g.timer.get_time()
	await wait(0.5)
	check(get_tree().paused, "tree paused")
	check(is_equal_approx(g.timer.get_time(), t0), "timer frozen while paused")
	GameManager.resume()
	await wait(0.2)
	check(not get_tree().paused, "resumed")

	print("[finish]")
	var sig := _terrain_sig(g.level)
	_go_to_finish(g)
	await wait(0.6)
	player.apply_swipe(Vector2.RIGHT, 1.0)
	await wait(1.0)
	check(GameManager.state == GameManager.State.FINISHED, "crossing the line finishes the run")
	var t: float = g.timer.get_time()
	check(t > 1.0, "final time measured (%s)" % SaveManager.format_time(t))
	check(SaveManager.get_best_time(map_id) > 0.0, "map record saved")
	check(absf(SaveManager.get_best_time(map_id) - t) < 0.0001, "record equals final time exactly")
	check(not AudioManager.is_wind_on(), "wind fades out at the finish")
	await wait(1.5)
	var overlays := main.get_node("OverlayLayer").get_children()
	check(overlays.size() == 1 and overlays[0].name == "ResultsScreen", "results screen shown")
	check(GameManager.last_result.get("first_finish", false), "first finish on this map is flagged")
	check(SaveManager.get_stat("maps") == 1 and SaveManager.get_stat("finishes") == 1, "stats count the map and the finish")

	print("[restart]")
	GameManager.restart_level()
	await wait(1.0)
	check(game().name == "Game" and game() != g, "restart reloads the level")
	check(GameManager.current_level_id == map_id and _terrain_sig(game().level) == sig, "restart keeps the same map")
	check(AudioManager.is_wind_on(), "wind starts again")
	check(main.get_node("OverlayLayer").get_child_count() == 0, "results overlay closed")
	check(not game().timer.running, "timer reset on restart")

	print("[second run, slower -> no record]")
	var g2 := game()
	g2.timer.start()
	g2.timer.elapsed = t + 5.0
	_go_to_finish(g2)
	await wait(0.6)
	g2.player.apply_swipe(Vector2.RIGHT, 1.0)
	await wait(1.0)
	check(not GameManager.last_result.get("is_record", true), "slower run is not a record")
	check(absf(SaveManager.get_best_time(map_id) - t) < 0.0001, "record kept")
	check(SaveManager.get_history().size() == 2, "history has two runs")

	print("[third run, faster -> new record]")
	GameManager.restart_level()
	await wait(1.0)
	var g3 := game()
	g3.timer.start()
	g3.timer.elapsed = 0.5
	_go_to_finish(g3)
	await wait(0.6)
	g3.player.apply_swipe(Vector2.RIGHT, 1.0)
	await wait(1.0)
	check(GameManager.last_result.get("is_record", false), "faster run is a new map record")
	check(SaveManager.get_best_time(map_id) < t, "record improved")

	print("[new course]")
	GameManager.new_level()
	await wait(1.0)
	check(game().name == "Game" and GameManager.current_level_id != map_id, "new course gets a new map code (%s)" % GameManager.current_level_id)
	check(_terrain_sig(game().level) != sig, "new course looks different")

	print("[medals]")
	check(GameManager.get_medal(9.99) == "gold" and GameManager.get_medal(10.0) == "gold", "10 s or less is gold")
	check(GameManager.get_medal(15.0) == "silver" and GameManager.get_medal(20.0) == "silver", "20 s or less is silver")
	check(GameManager.get_medal(25.0) == "bronze" and GameManager.get_medal(30.0) == "bronze", "30 s or less is bronze")
	check(GameManager.get_medal(30.01) == "", "slower than 30 s gives no medal")

	print("[daily course]")
	var noon := Time.get_unix_time_from_datetime_string("2026-12-11T12:00:00")
	check(GameManager.daily_seed(noon) == GameManager.daily_seed(noon + 3600.0), "daily seed is the same all day")
	check(GameManager.daily_seed(noon) != GameManager.daily_seed(noon + 86400.0), "next day gives a new daily course")
	GameManager.start_daily()
	await wait(1.0)
	check(GameManager.is_daily and GameManager.current_seed == GameManager.daily_seed(), "daily course started")
	check(GameManager.get_map_title().begins_with("Dagens bane"), "HUD shows today's course (%s)" % GameManager.get_map_title())
	GameManager.restart_level()
	await wait(1.0)
	check(GameManager.is_daily, "restart stays on today's course")
	GameManager.new_level()
	await wait(1.0)
	check(not GameManager.is_daily, "new course is not the daily one")

	print("[menus]")
	GameManager.goto_menu()
	await wait(0.8)
	var menu := game()
	check(menu.find_child("Daily", true, false) != null and menu.find_child("Play", true, false) != null, "menu has today's course and a normal game")
	check((menu.find_child("Daily", true, false) as Control).global_position.y < (menu.find_child("Play", true, false) as Control).global_position.y, "today's course is at the top")
	GameManager.goto_menu()
	await wait(0.8)
	check(game().name == "MainMenu", "back to menu")
	check(not AudioManager.is_wind_on(), "no wind in the menu")
	GameManager.open_settings()
	await wait(0.4)
	check(main.get_node("OverlayLayer").get_child_count() == 1, "settings overlay opens")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	var amb_bus := AudioServer.get_bus_index("Ambience")
	check(sfx_bus >= 0 and amb_bus >= 0, "SFX and Ambience buses exist")
	SaveManager.set_setting("sfx_volume", 0.0)
	check(AudioServer.is_bus_mute(sfx_bus), "sound effects slider at 0 mutes effects")
	SaveManager.set_setting("sfx_volume", 0.5)
	check(not AudioServer.is_bus_mute(sfx_bus) and AudioServer.get_bus_volume_db(sfx_bus) < -1.0, "sound effects slider at 50% lowers the volume")
	SaveManager.set_setting("ambience_volume", 0.0)
	check(AudioServer.is_bus_mute(amb_bus), "background slider at 0 mutes the wind")
	SaveManager.set_setting("ambience_volume", 0.6)
	check(not AudioServer.is_bus_mute(amb_bus), "background slider unmutes the wind")
	check((AudioManager._wind.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED, "wind loops")
	AudioManager.play_voice()
	AudioManager.play_voice()
	check(AudioManager._last_voice in ["yeah", "yohoo"], "voice lines play")
	print("[language]")
	Localization.set_language("en")
	check(tr("Spill") == "Play" and tr("Innstillinger") == "Settings", "English translation active")
	check(SaveManager.get_setting("language") == "en", "language saved")
	Localization.set_language("ar")
	check(tr("Spill") == "العب" and Localization.is_rtl(), "Arabic translation active")
	check(TextServerManager.get_primary_interface().is_locale_right_to_left(TranslationServer.get_locale()), "Arabic is right-to-left")
	var picker := main.get_node("OverlayLayer").get_child(0).find_child("LanguagePicker", true, false) as OptionButton
	check(picker != null and picker.get_item_icon(2) != null, "languages have flags")
	var arabic_font: Font = UITheme.font(500)
	check(arabic_font.has_char("ع".unicode_at(0)) or arabic_font.fallbacks.size() > 0 and arabic_font.fallbacks[0].has_char("ع".unicode_at(0)), "font can draw Arabic letters")
	check(picker != null and picker.item_count == Localization.LANGUAGES.size() and Localization.LANGUAGES.size() == 17, "language dropdown has all 17 languages")
	for code in Localization.FILE_LANGUAGES:
		var texts := Localization.load_texts(code)
		var missing := Localization.EN.keys().filter(func(k: String) -> bool: return not texts.has(k))
		check(missing.is_empty(), "%s has every text (%d)" % [code, texts.size()])
		Localization.set_language(code)
		check(tr("Butikk") == texts["Butikk"] and Localization.is_rtl() == (code in ["ur", "he"]), "%s is active (%s)" % [code, tr("Butikk")])
	var samples := {"zh": "商", "ja": "の", "ko": "한", "hi": "ख", "bn": "খ", "he": "ש", "ur": "ے"}
	for code in samples:
		var ch: int = samples[code].unicode_at(0)
		var drawable := false
		for fb: Font in UITheme.font(500).fallbacks:
			drawable = drawable or fb.has_char(ch)
		check(drawable, "a font can draw %s letters" % code)
	Localization.set_language("nb")
	check(tr("Spill") == "Spill", "Norwegian shows Norwegian text")
	main.get_node("OverlayLayer").get_child(0).close()
	await wait(0.4)
	GameManager.open_records()
	await wait(0.4)
	check(main.get_node("OverlayLayer").get_child_count() == 1, "records overlay opens")

	print("[economy]")
	main.get_node("OverlayLayer").get_child(0).close()
	await wait(0.3)
	var coins_before := SaveManager.get_coins()
	check(coins_before > 0, "finishing courses earned coins (%d)" % coins_before)
	var r: Dictionary = GameManager.last_result
	check(r.has("reward") and int(r["coins_earned"]) >= Catalog.REWARD_FINISH, "results list the coins earned (%s)" % r.get("reward", {}))
	SaveManager.add_coins(-SaveManager.get_coins())
	check(not SaveManager.buy("ball", "orange"), "can't buy without coins")
	check(not SaveManager.owns("ball", "orange"), "orange not owned yet")
	check(SaveManager.owns("ball", "coral") and SaveManager.owns("biome", "meadow"), "coral ball and meadow are free")
	check(Catalog.price("ball", "orange") <= 50 and Catalog.price("ball", "rainbow") >= 2000, "plain colours are cheap, rainbow is expensive")
	for id in ["orange", "yellow", "light_green", "dark_green", "light_blue", "dark_blue", "purple", "pink", "gold", "rainbow"]:
		check(Catalog.BALLS.has(id), "shop has the %s ball" % id)
	SaveManager.add_coins(100)
	check(SaveManager.buy("ball", "orange") and SaveManager.get_coins() == 100 - Catalog.price("ball", "orange"), "buying takes the price")
	check(not SaveManager.buy("ball", "orange"), "can't buy the same thing twice")
	check(not SaveManager.equip("ball", "rainbow"), "can't use what you don't own")
	check(SaveManager.equip("ball", "orange") and SaveManager.get_equipped("ball") == "orange", "orange ball equipped")
	SaveManager.load_data()
	check(SaveManager.get_equipped("ball") == "orange" and SaveManager.owns("ball", "orange"), "purchases and choices are saved to disk")
	SaveManager.add_coins(1000)
	check(SaveManager.buy("biome", "christmas") and SaveManager.equip("biome", "christmas"), "Christmas world bought and chosen")
	check(Biome.current() == "christmas", "current world is Christmas")

	print("[shop]")
	GameManager.open_shop()
	await wait(0.5)
	var shop := main.get_node("OverlayLayer").get_child(0)
	check(shop.name == "Shop", "shop overlay opens")
	var cards := shop.find_children("orange", "PanelContainer", true, false)
	check(cards.size() == 1 and cards[0].theme_type_variation == "CardSelected", "equipped ball is highlighted")
	var lb := shop.find_children("light_blue", "PanelContainer", true, false)
	var coins_now := SaveManager.get_coins()
	(lb[0].find_child("Action", true, false) as Button).pressed.emit()
	await wait(0.2)
	check(SaveManager.owns("ball", "light_blue") and SaveManager.get_coins() == coins_now - 40, "buying in the shop works")
	check(SaveManager.get_equipped("ball") == "light_blue", "a bought ball is put on right away")
	shop.close()
	await wait(0.3)

	print("[worlds]")
	var ice_seed := -1
	for i in 200:
		var probe := LevelGenerator.generate(30000 + i, "meadow")
		var has_ice: bool = probe.section_order.has("ice_pit") or probe.section_order.has("ice_slide")
		probe.free()
		if has_ice:
			ice_seed = 30000 + i
			break
	check(ice_seed > 0, "found a course with ice sections (%d)" % ice_seed)
	var meadow := LevelGenerator.generate(ice_seed, "meadow")
	var xmas := LevelGenerator.generate(ice_seed, "christmas")
	check(_count_ice(meadow) == 0, "no ice outside the Christmas world")
	check(_count_ice(xmas) > 0, "the Christmas world has ice")
	check(_surface_sig(meadow) == _surface_sig(xmas), "same seed gives the same course shape in every world")
	check(meadow.coin_count > 5 and meadow.coin_count == xmas.coin_count, "courses have coins (%d), the same in every world" % meadow.coin_count)
	var coins_same := true
	for sd in [ice_seed, 777, 4242, 9001, 31337]:
		var ref := ""
		for world in Catalog.BIOMES:
			var lv := LevelGenerator.generate(sd, world)
			var pos: Array = []
			for cn: Coin in lv.find_children("*", "Coin", true, false):
				pos.append(Vector2i(cn.position))
			lv.free()
			if ref == "":
				ref = str(pos)
			elif str(pos) != ref:
				coins_same = false
				print("    coins differ: seed %d world %s" % [sd, world])
	check(coins_same, "coins are in exactly the same places in every world")
	var kinds := {}
	for d in xmas.find_children("*", "Decor", true, false):
		kinds[(d as Decor).kind] = true
	check(kinds.has(Decor.Kind.SNOWMAN) or kinds.has(Decor.Kind.CABIN) or kinds.has(Decor.Kind.XMAS_TREE), "Christmas world has snowmen, cabins or Christmas trees")
	meadow.free()
	xmas.free()
	for world in Catalog.BIOMES:
		var lv := LevelGenerator.generate(4242, world)
		check(lv.biome == world and lv.find_children("*", "Decor", true, false).size() > 5, "%s world builds with decorations" % world)
		lv.free()
	check(Catalog.price("biome", "city") == 1000, "Big city costs 1000")
	var city := LevelGenerator.generate(4242, "city")
	add_child(city)
	await wait(0.1)
	var city_kinds := {}
	for d: Decor in city.find_children("*", "Decor", true, false):
		city_kinds[d.kind] = true
	check(city_kinds.has(Decor.Kind.STREET_LAMP) or city_kinds.has(Decor.Kind.ROAD_SIGN), "Big city has street lamps or road signs")
	var road := 0
	var grass := 0
	var ends := 0
	var strata := 0
	for tb: TerrainBlock in city.find_children("*", "TerrainBlock", true, false):
		road += tb._road.size()
		grass += tb._blades.size()
		ends += tb._road_ends.size()
		strata += tb._strata.size()
	check(grass == 0 and strata == 0, "no grass or soil layers on city roads")
	check(road > 10, "Big city ground has an edge line and lane markings (%d)" % road)
	check(ends >= 2, "the road has a kerb down the side where it ends (%d)" % ends)
	var dash_ok := true
	for tb: TerrainBlock in city.find_children("*", "TerrainBlock", true, false):
		for mark: Array in tb._road:
			if (mark[2] as float) == 6.0:
				var line: PackedVector2Array = mark[0]
				var length := 0.0
				for i in range(1, line.size()):
					length += line[i].distance_to(line[i - 1])
				dash_ok = dash_ok and absf(length - 44.0) < 1.5
	check(dash_ok, "every lane dash is the same length, also on hills")
	check(city_kinds.has(Decor.Kind.CAMEL_SIGN) or city_kinds.has(Decor.Kind.PALM), "Big city has palms or camel signs")
	check(tr("Storby") != "" and Localization.LANGUAGES.size() == 17, "Big city is translated")
	city.free()
	print("[trails]")
	check(Catalog.TRAILS.size() == 3 and SaveManager.get_equipped("trail") == "classic", "three trails, classic is the default")
	var tp := CPUParticles2D.new()
	TrailStyle.apply(tp, "classic", Color("2f5fd0"))
	check(tp.color_ramp.get_color(1).is_equal_approx(Color(Color("2f5fd0"), 0.0)), "classic trail follows the ball colour")
	TrailStyle.apply(tp, "stardust", Color.RED)
	check(tp.texture != null and tp.texture.get_width() == 32, "stardust trail uses sparkles")
	TrailStyle.apply(tp, "rainbow", Color.RED)
	check(tp.color_ramp.get_point_count() >= 6, "rainbow trail has the colours of the rainbow")
	check(tp.texture != TrailStyle.star_texture(), "switching away from stardust drops the stars")
	tp.free()
	SaveManager.add_coins(300)
	check(SaveManager.buy("trail", "stardust") and SaveManager.equip("trail", "stardust"), "stardust trail bought and used")
	SaveManager.add_coins(40)
	SaveManager.buy("ball", "dark_blue")
	SaveManager.equip("ball", "dark_blue")
	check(Catalog.equipped_ball_color() == Catalog.ball_color("dark_blue"), "start and finish banners use the ball's colour")
	check((Catalog.banner_colors(Catalog.ball_color("ghost"))[2] as Color).a > 0.0, "light banners get outlined text")
	SaveManager.equip("ball", "coral")
	var xmas_bg := LevelBackground.new()
	xmas_bg.biome = "christmas"
	add_child(xmas_bg)
	await wait(0.2)
	check(xmas_bg.find_children("*", "Santa", false, false).size() == 1, "Santa flies in the Christmas sky")
	xmas_bg.queue_free()

	print("[coins in a run]")
	GameManager.start_level(12345)
	await wait(1.0)
	var gc := game()
	var coin: Coin = gc.level.find_children("*", "Coin", true, false)[0]
	gc.player.respawn_at(coin.global_position)
	await wait(0.3)
	check(coin.is_taken() and gc._coins >= 1, "rolling over a coin picks it up")
	check(gc.level.biome == "christmas", "the game uses the chosen world")
	check(gc.player.trail.amount == 40 and gc.player.trail.texture == TrailStyle.star_texture(), "the game uses the chosen trail")
	_go_to_finish(gc)
	await wait(0.6)
	gc.player.apply_swipe(Vector2.RIGHT, 1.0)
	await wait(1.0)
	check(GameManager.state == GameManager.State.FINISHED, "run finished")
	var picked: int = gc._coins
	var free_coin: Coin = null
	for cn: Coin in gc.level.find_children("*", "Coin", true, false):
		if not cn.is_taken():
			free_coin = cn
			break
	gc.player.respawn_at(free_coin.global_position)
	await wait(0.4)
	check(not free_coin.is_taken() and gc._coins == picked, "coins can't be picked up after the finish")

	print("[daily: one minute limit]")
	GameManager.start_daily()
	await wait(1.0)
	var gd := game()
	_mouse(MOUSE_BUTTON_LEFT, true, Vector2(640, 420))
	_motion(Vector2(760, 320))
	_mouse(MOUSE_BUTTON_LEFT, false, Vector2(760, 320))
	await wait(0.2)
	gd.timer.elapsed = GameManager.DAILY_LIMIT + 0.01
	await wait(0.3)
	check(GameManager.state == GameManager.State.FINISHED and GameManager.last_result.get("out", false), "over one minute on the daily course: you're out")
	await wait(1.6)
	var res := main.get_node("OverlayLayer").get_child(0)
	check(res.name == "ResultsScreen" and res.ribbon.text == "UTE!", "results say OUT")
	GameManager.start_daily()
	await wait(1.0)
	var gd2 := game()
	gd2.timer.start()
	gd2.timer.elapsed = 42.0
	_go_to_finish(gd2)
	await wait(0.6)
	gd2.player.apply_swipe(Vector2.RIGHT, 1.0)
	await wait(1.0)
	check(not GameManager.last_result.get("out", false) and GameManager.last_result.get("daily", "") == GameManager.daily_key(), "daily course finished under a minute")
	check(int(GameManager.last_result["reward"].get("daily", 0)) == Catalog.REWARD_DAILY, "first daily finish gives a bonus")
	check(absf(SaveManager.get_daily_best(GameManager.daily_key()) - gd2.timer.get_time()) < 0.001, "today's best is saved")

	print("[daily screen]")
	GameManager.goto_menu()
	await wait(0.8)
	GameManager.open_daily()
	await wait(0.5)
	var ds := main.get_node("OverlayLayer").get_child(0)
	check(ds.name == "DailyScreen", "daily screen opens")
	check(ds.find_child("Fastest", true, false) != null and ds.find_child("Slowest", true, false) != null, "daily screen shows fastest and slowest")
	var map_row := ds.find_child("MapId", true, false)
	check(map_row != null and (map_row.get_node("Value") as Label).text == str(GameManager.daily_seed()), "daily screen shows today's map id")
	check(not Online.is_enabled() and ds.find_child("Offline", true, false) != null, "without a server it says the leaderboard needs the internet")
	var off: Dictionary = await Online.fetch_daily(GameManager.daily_key())
	check(not off["ok"], "offline fetch fails cleanly")
	check(ds.find_child("NameEdit", true, false) == null and ds.find_children("*", "LineEdit", true, false).is_empty(), "no username to type in")
	(ds.find_child("Play", true, false) as Button).pressed.emit()
	await wait(1.0)
	check(game().name == "Game" and GameManager.is_daily, "play from the daily screen starts today's course")

	print("[phone sizes]")
	GameManager.goto_menu()
	await wait(0.8)
	GameManager.open_shop()
	await wait(0.5)
	var shop2 := main.get_node("OverlayLayer").get_child(0) as OverlayScreen
	var vp := shop2.get_viewport_rect().size
	check(shop2.panel.get_global_rect().size.x <= vp.x and shop2.panel.get_global_rect().size.y <= vp.y, "shop fits the screen (%s in %s)" % [shop2.panel.get_global_rect().size, vp])
	print("[drag to scroll]")
	var coins_before_drag := SaveManager.get_coins()
	var sc: ScrollContainer = shop2._scroll
	# events are sent in window pixels; the UI is scaled to the window
	var to_win := get_tree().root.get_final_transform()
	var top_y := sc.get_global_rect().position.y + 60.0
	var x := sc.get_global_rect().get_center().x
	_mouse(MOUSE_BUTTON_LEFT, true, to_win * Vector2(x, top_y + 200.0))
	for k in 8:
		_motion(to_win * Vector2(x, top_y + 200.0 - k * 25.0))
		await get_tree().process_frame
	_mouse(MOUSE_BUTTON_LEFT, false, to_win * Vector2(x, top_y + 25.0))
	await wait(0.1)
	var after_drag := sc.scroll_vertical
	check(after_drag > 100, "dragging the list scrolls it (%d px)" % after_drag)
	await wait(0.4)
	check(sc.scroll_vertical >= after_drag, "the list glides on after letting go")
	check(SaveManager.get_coins() == coins_before_drag and shop2.is_inside_tree(), "a drag that starts on a button does not press it")
	var bar_w := sc.get_v_scroll_bar().get_combined_minimum_size().x
	check(bar_w >= 20.0, "scroll bar is wide enough for a finger (%d px)" % bar_w)
	shop2.close()
	await wait(0.4)
	print("[iPhone Safari touch]")
	# Safari gives every touch event a new, huge index (godot#95941)
	TouchInput.active = true
	var idx := [1738566069]
	var touch := func(pressed: bool, pos: Vector2) -> void:
		var e := InputEventScreenTouch.new()
		idx[0] += 1
		e.index = idx[0]
		e.pressed = pressed
		e.position = get_tree().root.get_final_transform() * pos
		Input.parse_input_event(e)
	var drag := func(pos: Vector2, rel: Vector2) -> void:
		var e := InputEventScreenDrag.new()
		idx[0] += 1
		e.index = idx[0]
		e.position = get_tree().root.get_final_transform() * pos
		e.relative = rel
		Input.parse_input_event(e)
	GameManager.goto_menu()
	await wait(0.8)
	var play_btn := game().find_child("Play", true, false) as Control
	var pc := play_btn.get_global_rect().get_center()
	touch.call(true, pc)
	await wait(0.1)
	touch.call(false, pc)
	await wait(1.2)
	check(game().name == "Game" and not GameManager.is_daily, "tapping Play works with Safari's touch numbers")
	var tg := game()
	var vs := get_viewport().get_visible_rect().size
	var p0 := vs * 0.5
	touch.call(true, p0)
	for k in 6:
		await wait(0.03)
		drag.call(p0 + Vector2(-40, -20) * (k + 1), Vector2(-40, -20))
	await wait(0.05)
	touch.call(false, p0 + Vector2(-240, -120))
	await wait(0.4)
	check(tg.player.linear_velocity.length() > 100.0 or tg.timer.elapsed > 0.0, "swiping works with Safari's touch numbers")
	# a second finger cancels a swipe instead of launching
	await wait(1.5)
	tg.player.respawn_at(tg.player.global_position)
	await wait(1.0)
	var cancelled := [false]
	tg.input_controller.swipe_cancelled.connect(func() -> void: cancelled[0] = true, CONNECT_ONE_SHOT)
	touch.call(true, p0)
	await wait(0.03)
	drag.call(p0 + Vector2(-80, -40), Vector2(-80, -40))
	await wait(0.03)
	touch.call(true, p0 + Vector2(100, 0))
	await wait(0.05)
	touch.call(false, p0)
	touch.call(false, p0 + Vector2(100, 0))
	await wait(0.1)
	check(cancelled[0] and TouchInput.fingers == 0, "a second finger cancels the swipe")
	TouchInput.active = false
	check(Input.emulate_mouse_from_touch, "normal touch emulation is back outside the web")

	await wait(0.3)

	print("")
	if _failures == 0:
		print("ALL TESTS PASSED")
	else:
		printerr("%d TEST(S) FAILED" % _failures)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	get_tree().quit(1 if _failures else 0)


func _surface_sig(lvl: Node) -> String:
	var pts := {}
	for t in lvl.find_children("*", "TerrainBlock", true, false):
		var ymax := -INF
		for p: Vector2 in t.points:
			ymax = maxf(ymax, p.y)
		for p: Vector2 in t.points:
			if p.y < ymax - 1.0:
				pts["%d,%d" % [roundi(p.x + t.global_position.x), roundi(p.y + t.global_position.y)]] = true
	var k := pts.keys()
	k.sort()
	return "|".join(k)


func _count_ice(lvl: Level) -> int:
	var n := 0
	for tb in lvl.find_children("*", "TerrainBlock", true, false):
		if (tb as TerrainBlock).surface == TerrainBlock.Surface.ICE:
			n += 1
	return n


func _go_to_finish(g: Node) -> void:
	var line := g.level.find_children("*", "FinishLine", true, false)[0] as Node2D
	g.player.respawn_at(line.global_position + Vector2(-170, -40))


## A short fingerprint of a course's ground shape.
func _terrain_sig(lvl: Level) -> String:
	var parts: Array = []
	for t in lvl.find_children("*", "TerrainBlock", true, false):
		var pts: PackedVector2Array = t.points
		parts.append("%d:%s:%s" % [pts.size(), pts[0], pts[pts.size() - 3] if pts.size() > 3 else pts[-1]])
	return "|".join(parts)


func _mouse(button: int, pressed: bool, pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e)


func _motion(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
