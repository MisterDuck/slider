extends SceneTree
const EnemySystem = preload("res://scripts/enemy_system.gd")
const Rules = preload("res://scripts/tile_rules.gd")
const HUD = preload("res://art/jungle/v4/jungle_polish.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(0)
	game.phase = 1
	game.lives = 2
	game.remaining = 30.0
	game._update_hud()
	if game.warning_tier != 1:
		_fail("30-second threshold must be yellow tier.")
		return
	game.remaining = 15.0
	game._update_hud()
	if game.warning_tier != 2:
		_fail("15-second threshold must be orange tier.")
		return
	game.remaining = 10.0
	game._update_hud()
	if game.warning_tier != 3:
		_fail("10-second threshold must be red tier.")
		return
	game.remaining = 5.0
	game._update_hud()
	if game.warning_tier != 4 or HUD.clock_color(5.0, Color.WHITE) == HUD.clock_color(4.875, Color.WHITE):
		_fail("Final five seconds must pulse.")
		return
	game._apply_pickup("gold")
	game._update_hud()
	if game.warning_tier != 0:
		_fail("Added time must revert warning tier.")
		return
	game.dirty_count = 0
	game._check_restoration_complete()
	var time: float = game.remaining
	if game.phase != 3 or game.celebration_left != 2.0 or not game.enemy_system.enemies.is_empty():
		_fail("Victory must commit once, clear enemies and begin celebration.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	game._physics_process(1.0)
	if game.campaign_level != 0 or game.remaining != time:
		_fail("Celebration must block input and gameplay.")
		return
	game._process(1.0)
	if game._result_visible():
		_fail("Completion screen must wait the full two seconds.")
		return
	game._process(1.0)
	if not game._result_visible() or not game.hud.text.contains("G7KM") or not game.hud.text.contains("Lives remaining: 2"):
		_fail("Result must show next code and lives.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.campaign_level != 1 or game.lives != 2 or game.phase != 1:
		_fail("Continue must retain life stock.")
		return
	game.lives = 1
	game._lose_life()
	game._update_hud()
	if game.phase != 7 or not game.hud.text.contains("G7KM"):
		_fail("Game over must show reached level code.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.campaign_level != 0 or game.lives != 3:
		_fail("Start New Game must start a fresh level one.")
		return
	game.lives = 1
	game._lose_life()
	game._unhandled_input(_key(KEY_DOWN))
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 0:
		_fail("Game over must allow Main Menu selection.")
		return
	game._load_campaign(0)
	game.phase = 1
	var dirty: int = game.dirty_count
	game._apply_pickup("warp")
	if not game._result_visible() or not game.warped or game.dirty_count != dirty or game.celebration_left != 0.0:
		_fail("Warp result must not claim restoration or play normal celebration.")
		return
	var rows: Array[String] = ["#######", "#.....#", "#.....#", "#.....#", "#######"]
	var system := EnemySystem.new()
	system.reset(rows, [{"kind": "crawler", "pos": Vector2(1.5, 1.5), "mode": "wall_follow", "direction": Vector2.DOWN}], [])
	if system.enemies.size() != 1:
		_fail("Wall-follow crawler must spawn from definition.")
		return
	var crawler: Dictionary = system.enemies[0]
	system.tick_enemies(rows, 0.2, Vector2(5.5, 3.5))
	if Vector2(crawler.pos).distance_to(Vector2(1.5, 2.0)) > 0.001:
		_fail("Crawler must move cardinally at 2.5 tiles/sec along wall.")
		return
	for i in range(400):
		system.tick_enemies(rows, 0.05, Vector2(3.5, 2.5))
		var direction: Vector2 = crawler.dir
		if not Rules.can_occupy(rows, crawler.pos) or absf(direction.x * direction.y) > 0.001:
			_fail("Wall follower must avoid walls and never move diagonally.")
			return
	# Right-hand tracking on the left perimeter should round the
	# bottom-left corner toward the right, keeping the wall on its right.
	system.reset(rows, [{"kind": "crawler", "pos": Vector2(1.5, 3.5), "mode": "wall_follow", "direction": Vector2.DOWN}], [])
	system.tick_enemies(rows, 0.2, Vector2(5.5, 1.5))
	if Vector2(system.enemies[0].pos).distance_to(Vector2(2.0, 3.5)) > 0.001:
		_fail("Right-hand wall following must round the bottom-left corner.")
		return
	print("PASS: clock tiers, victory/warp results, fresh run, menu, wall-follow crawler")
	quit(0)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
