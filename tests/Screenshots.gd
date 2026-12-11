extends Node
## Takes screenshots of key screens (needs a real display, e.g. xvfb-run):
##   xvfb-run godot --rendering-driver opengl3 res://tests/Screenshots.tscn -- <out_dir>

var out := "user://shots"
var main: Node


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("saved ", name)


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var portrait := args.size() > 1 and args[1] == "portrait"
	if args.size() > 1 and args[1] == "lang":
		await _lang_shots()
		return
	if args.size() > 1 and args[1] == "ui":
		await _ui_shots(args)
		return
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await wait(1.2)
	await snap("01_menu")
	SaveManager.save_path = "user://screenshot_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.load_data()
	SaveManager.set_setting("tutorial_seen", portrait)
	var seed_value := int(args[2]) if args.size() > 2 else 34488
	GameManager.start_level(seed_value)
	await wait(1.6)
	await snap("02_game_start")
	var g = main.get_node("ScreenRoot").get_child(0)
	var p: Player = g.player
	g.input_controller._begin(Vector2(500, 450))
	g.input_controller._move(Vector2(640, 330))
	await wait(0.2)
	await snap("03_aiming")
	g.input_controller._end(Vector2(640, 330))
	if portrait:
		await wait(1.0)
		get_tree().quit()
		return
	var i := 0
	for sec: Dictionary in g.level.sections:
		p.respawn_at(sec["start"] + Vector2(260, -20))
		await wait(0.9)
		await snap("1%d_%s" % [i, sec["name"]])
		i += 1
	GameManager.toggle_pause()
	await wait(0.4)
	await snap("20_pause")
	GameManager.resume()
	var line := g.level.find_children("*", "FinishLine", true, false)[0] as Node2D
	p.respawn_at(line.global_position + Vector2(-110, -40))
	await wait(0.3)
	p.apply_swipe(Vector2.RIGHT, 0.7)
	await wait(0.7)
	await snap("21_finish")
	await wait(1.8)
	await snap("22_results")
	GameManager.open_settings()
	await wait(0.5)
	await snap("23_settings")
	Localization.set_language("en")
	await wait(0.3)
	await snap("25_settings_en")
	Localization.set_language("ar")
	await wait(0.3)
	await snap("26_settings_ar")
	var picker := main.get_node("OverlayLayer").find_child("LanguagePicker", true, false) as OptionButton
	picker.show_popup()
	await wait(0.3)
	await snap("27_language_dropdown")
	picker.get_popup().hide()
	Localization.set_language("nb")
	main.get_node("OverlayLayer").get_child(main.get_node("OverlayLayer").get_child_count() - 1).close()
	GameManager.open_records()
	await wait(0.5)
	await snap("24_records")
	Localization.set_language("ar")
	GameManager.goto_menu()
	await wait(1.2)
	await snap("28_menu_ar")
	Localization.set_language("nb")
	get_tree().quit()


## Menus, shop, daily screen and every world:
##   ... res://tests/Screenshots.tscn -- <out_dir> ui [mock_port]
func _ui_shots(args: PackedStringArray) -> void:
	SaveManager.save_path = "user://screenshot_ui.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.load_data()
	SaveManager.set_setting("tutorial_seen", true)
	Localization.set_language("nb")
	SaveManager.add_coins(5000)
	for id in ["orange", "purple", "rainbow", "gold"]:
		SaveManager.buy("ball", id)
	SaveManager.buy("biome", "desert")
	SaveManager.add_coins(-SaveManager.get_coins() + 1234)
	if args.size() > 2:
		Online.configure("http://127.0.0.1:%s" % args[2], "test-key")
		SaveManager.set_player_name("Deg")
		Online.submit_daily(GameManager.daily_key(), 27.384)
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await wait(1.2)
	await snap("u01_menu")
	GameManager.open_shop()
	await wait(0.8)
	await snap("u02_shop_balls")
	var shop := main.get_node("OverlayLayer").get_child(0)
	shop.call("_show", "biome")
	await wait(0.5)
	await snap("u03_shop_worlds")
	shop.call("_show", "trail")
	await wait(0.5)
	await snap("u05_shop_trails")
	shop.close()
	GameManager.open_daily()
	await wait(1.5)
	await snap("u04_daily")
	main.get_node("OverlayLayer").get_child(0).close()
	var i := 0
	for b in Catalog.BIOMES:
		SaveManager.add_coins(Catalog.price("biome", b))
		SaveManager.buy("biome", b)
		SaveManager.equip("biome", b)
		SaveManager.equip("ball", ["coral", "orange", "purple", "rainbow", "gold"][i % 5])
		GameManager.goto_menu()
		await wait(1.0)
		await snap("u1%d_menu_%s" % [i, b])
		GameManager.start_level(34488)
		await wait(1.2)
		var g = main.get_node("ScreenRoot").get_child(0)
		var sec: Dictionary = g.level.sections[1 + i % (g.level.sections.size() - 1)]
		g.player.respawn_at(sec["start"] + Vector2(200, -30))
		await wait(0.8)
		await snap("u2%d_game_%s" % [i, b])
		if i < 3:
			# the ball flying fast with each trail
			var tr_id: String = ["classic", "stardust", "rainbow"][i]
			SaveManager.add_coins(Catalog.price("trail", tr_id))
			SaveManager.buy("trail", tr_id)
			SaveManager.equip("trail", tr_id)
			TrailStyle.apply(g.player.trail, tr_id, Catalog.ball_color(SaveManager.get_equipped("ball")))
			g.player.respawn_at(sec["start"] + Vector2(0, -260))
			await wait(0.1)
			g.player.linear_velocity = Vector2(1300, -200)
			await wait(0.28)
			await snap("u4%d_trail_%s" % [i, tr_id])
		i += 1
	# results after a run with a medal
	var g2 = main.get_node("ScreenRoot").get_child(0)
	g2.timer.start()
	g2.timer.elapsed = 17.0
	g2._coins = 7
	var line := g2.level.find_children("*", "FinishLine", true, false)[0] as Node2D
	g2.player.respawn_at(line.global_position + Vector2(-110, -40))
	await wait(0.3)
	g2.player.apply_swipe(Vector2.RIGHT, 0.7)
	await wait(3.6)
	await snap("u30_results")
	# out on the daily course
	GameManager.start_daily()
	await wait(1.2)
	var g3 = main.get_node("ScreenRoot").get_child(0)
	g3.timer.start()
	g3.timer.elapsed = 52.0
	await wait(0.2)
	await snap("u31_daily_hud")
	g3.timer.elapsed = 60.5
	await wait(2.0)
	await snap("u32_out")
	get_tree().quit()


## The menu, shop and daily screen in several languages, and the language list.
func _lang_shots() -> void:
	SaveManager.save_path = "user://screenshot_lang.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.load_data()
	Online.configure("", "")
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await wait(1.0)
	for code in ["zh", "hi", "bn", "he", "ur", "es"]:
		Localization.set_language(code)
		GameManager.goto_menu()
		await wait(1.0)
		await snap("l_%s_menu" % code)
		GameManager.open_shop()
		await wait(0.6)
		await snap("l_%s_shop" % code)
		main.get_node("OverlayLayer").get_child(0).close()
		GameManager.open_daily()
		await wait(0.6)
		await snap("l_%s_daily" % code)
		main.get_node("OverlayLayer").get_child(0).close()
	Localization.set_language("nb")
	GameManager.open_settings()
	await wait(0.5)
	var picker := main.get_node("OverlayLayer").find_child("LanguagePicker", true, false) as OptionButton
	picker.show_popup()
	await wait(0.3)
	await snap("l_dropdown")
	get_tree().quit()
