extends Node3D
## MARROW — bootstrap. Builds the world, systems and UI, wires signals,
## flickers the lights, and runs the headless autotest when asked.

var world: PitWorld
var fx: Fx
var abilities: PitAbilities
var game: PitGame
var hud: PitHUD
var shop_ui: PitShop
var screens: PitScreens

var _flickers: Array = []
var _t := 0.0

func _ready() -> void:
	randomize()
	# Keep processing while the tree is paused so ESC can reach the pause menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	world = PitWorld.new()
	world.name = "World"
	add_child(world)
	var refs := world.build()
	_flickers = refs["flickers"]
	fx = Fx.new()
	fx.name = "Fx"
	add_child(fx)
	abilities = PitAbilities.new()
	abilities.name = "Abilities"
	add_child(abilities)
	game = PitGame.new()
	game.name = "Game"
	game.fx = fx
	game.abilities = abilities
	game.world = world
	fx.game = game
	abilities.game = game
	add_child(game)
	hud = PitHUD.new()
	hud.name = "HUD"
	add_child(hud)
	shop_ui = PitShop.new()
	shop_ui.name = "Shop"
	add_child(shop_ui)
	screens = PitScreens.new()
	screens.name = "Screens"
	add_child(screens)
	# wire everything
	hud.bind(game)
	shop_ui.bind(game)
	screens.bind(game)
	screens.shop_ui = shop_ui
	screens.start_requested.connect(_on_start_requested)
	Events.shop_opened.connect(_on_shop_opened)
	Events.shop_closed.connect(_on_shop_closed)
	# headless smoke test
	var env_weapon := OS.get_environment("MARROW_AUTOTEST")
	if env_weapon != "":
		game.autotest = true
		# The bot must keep ticking while the tree is paused in the shop.
		game.process_mode = Node.PROCESS_MODE_ALWAYS
		Engine.time_scale = 8.0
		# Watchdog: quit even if something deadlocks (scaled time: 700/8 = ~88s real).
		get_tree().create_timer(700.0, true, false, false).timeout.connect(func():
			print("AUTOTEST WATCHDOG TIMEOUT")
			get_tree().quit())
		screens.quick_start_for_autotest(env_weapon if Data.weapons.has(env_weapon) else "colossus")
	if OS.get_environment("MARROW_SHOT") != "":
		_screenshots(OS.get_environment("MARROW_SHOT"))

## Runs the game windowed briefly and saves screenshots (used to preview the game).
func _screenshots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.2).timeout
	_capture(dir + "/shot_1_title.png")
	screens.quick_start_for_autotest("colossus")
	await get_tree().create_timer(6.0).timeout
	if game.player != null:
		for i in 6:
			game.player.try_cast(i)
	_capture(dir + "/shot_2_fight.png")
	await get_tree().create_timer(4.0).timeout
	if game.player != null:
		game.player.try_roar()
		for i in 6:
			game.player.try_cast(i)
	_capture(dir + "/shot_3_action.png")
	await get_tree().create_timer(3.0).timeout
	_capture(dir + "/shot_4_late.png")
	get_tree().quit()

func _capture(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT saved ", path)

func _on_start_requested(weapon, tint, pname) -> void:
	game.start_run(weapon, tint, pname)

func _on_shop_opened() -> void:
	get_tree().paused = true

func _on_shop_closed() -> void:
	get_tree().paused = false

func _process(delta: float) -> void:
	_t += delta
	# brazier / vein flicker
	for i in _flickers.size():
		var l: OmniLight3D = _flickers[i]
		l.light_energy = 1.0 + 0.25 * sin(_t * 11.0 + i * 1.7) + 0.15 * sin(_t * 23.0 + i * 3.1)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if game == null or game.shop_open or game.run_over or game.state == "idle":
			return
		if get_tree().paused and screens.pause_visible:
			screens.hide_pause()
		elif not get_tree().paused:
			screens.show_pause()
			Audio.play("click", -8.0)
	elif event.is_action_pressed("help"):
		if game == null or game.shop_open:
			return
		screens.toggle_help()
		Audio.play("click", -8.0)
