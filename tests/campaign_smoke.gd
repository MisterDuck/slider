extends SceneTree
## Validates progression and the first original score/combat loop.

const Generator = preload("res://scripts/level_generator.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("The game scene script did not compile.")
		return
	root.add_child(game)
	for level_index in 3:
		game._load_campaign(level_index)
		game.phase = 1 # PLAYING
		if game.preset != -1 or game.level_time <= 0.0:
			_fail("Campaign level configuration is invalid.")
			return
		var route: Array[Vector2i] = []
		var visited: Dictionary = {}
		_build_route(game.rows, game.player, visited, route)
		var expected_score: int = game.score_at_level_start + (game.dirty_count + 1) * game.TILE_POINTS
		if game.rows.size() != game.VIEW_CELLS or game.rows[0].length() <= game.VIEW_CELLS:
			_fail("Campaign stages must be wide and fit the fixed-height viewport.")
			return
		if game._camera_x() != 0.0:
			_fail("The camera must stop at the left edge of the world.")
			return
		game.player_pos = Vector2(game.rows[0].length() - 1.5, 1.5)
		if absf(game._camera_x() - (game.rows[0].length() - game.VIEW_CELLS) * game.CELL) > 0.01:
			_fail("The camera must stop at the right edge of the world.")
			return
		game._reset_board()
		game.phase = 1
		if route.size() * Generator.STEP_SECONDS > game.level_time:
			_fail("Campaign stage %d lacks time for a complete route." % [level_index + 1])
			return
		for direction in route:
			game._move(Vector2(direction), 1.0)
		if game.dirty_count != 0 or game.phase != 3:
			_fail("Campaign level %d has unreachable dirty tiles." % [level_index + 1])
			return
		if game.score < expected_score:
			_fail("Restored tiles in campaign level %d must award points." % [level_index + 1])
			return
	game.score = 0
	game._load_campaign(0)
	game.phase = 1
	game._move(Vector2.RIGHT, 1.0)
	game._move(Vector2.LEFT, 1.0)
	game._move(Vector2.RIGHT, 1.0)
	if game.score != 2 * game.TILE_POINTS:
		_fail("Restoring a tile must score once; repeated crossing must not farm points.")
		return
	game.phase = 3 # WON
	game._unhandled_input(_key(KEY_ENTER))
	if game.campaign_level != 1 or game.phase != 1 or game.score != 3 * game.TILE_POINTS or not game.enemy_active:
		_fail("Winning level one must advance with score intact.")
		return
	var enemy_start: Vector2 = game.enemy_pos
	game.phase = 2 # PAUSED
	game._physics_process(1.0)
	if game.enemy_pos != enemy_start:
		_fail("Enemy movement must stop while paused.")
		return
	game.phase = 1
	game._tick_enemy(0.25)
	if game.enemy_pos == enemy_start:
		_fail("The enemy must patrol during active play.")
		return
	game.player_pos = game.enemy_pos - Vector2(0.8, 0.0)
	game.facing = Vector2.RIGHT
	game._unhandled_input(_key(KEY_SPACE))
	if not game.shot_active:
		_fail("Space must fire in active campaign gameplay instead of confirming a menu.")
		return
	game._tick_projectile(0.12)
	if game.enemy_active or game.score != 3 * game.TILE_POINTS + 50:
		_fail("A projectile should defeat the enemy and award points.")
		return
	game._reset_board()
	game.phase = 1
	game.player_pos = game.enemy_pos
	game._check_contact()
	if game.phase != 6 or game.lives != 2: # HIT
		_fail("Contact must cost one life and end the attempt.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.campaign_level != 1 or game.score != 3 * game.TILE_POINTS or not game.enemy_active:
		_fail("Retry must restore the current stage and its starting score.")
		return
	game.remaining = 5.0
	game.player_pos = Vector2(game.time_pickup_pos) + Vector2(0.5, 0.5)
	game._collect_pickup()
	game._collect_pickup()
	if not game.time_pickup_collected or game.remaining != 5.0 + game.TIME_PICKUP_SECONDS:
		_fail("The time pickup must add seconds once and only once.")
		return
	game._load_campaign(2)
	game.phase = 1
	if game.rows[game.emitter_pos.y][game.emitter_pos.x] != "E" or game.spawned_enemy_active:
		_fail("The emitter must be a separate, initially empty tile on stage three.")
		return
	var dirty_before: int = game.dirty_count
	game.player_pos = Vector2(game.emitter_pos) + Vector2(0.5, 0.5)
	game._paint_overlap()
	if game.dirty_count != dirty_before:
		_fail("A non-paintable emitter must not count toward level completion.")
		return
	game.player_pos = Vector2(1.5, 1.5)
	game.phase = 2 # PAUSED
	game._physics_process(10.0)
	if game.spawned_enemy_active or game.spawn_timer != game.SPAWN_FIRST_DELAY:
		_fail("The spawn timer must stop while paused.")
		return
	game.phase = 1
	game._physics_process(game.SPAWN_FIRST_DELAY)
	if not game.spawned_enemy_active or game.phase != 1:
		_fail("The emitter must spawn a roaming enemy after its warning delay.")
		return
	game.player_pos = game.spawned_enemy_pos - Vector2(0.8, 0.0)
	game.facing = Vector2.RIGHT
	game._fire()
	game._tick_projectile(0.12)
	if game.spawned_enemy_active or game.spawn_timer != game.SPAWN_RETRY_DELAY:
		_fail("Shooting the roaming enemy must start its respawn timer.")
		return
	game.player_pos = Vector2(1.5, 1.5)
	game._physics_process(game.SPAWN_RETRY_DELAY)
	if not game.spawned_enemy_active:
		_fail("The roaming enemy must return after its respawn delay.")
		return
	game.player_pos = game.spawned_enemy_pos
	game._check_contact()
	if game.phase != 6 or game.lives != 1: # HIT
		_fail("Touching the roaming enemy must cost one life.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.spawned_enemy_active or game.spawn_timer != game.SPAWN_FIRST_DELAY or game.remaining != game.level_time:
		_fail("Retry must restart the emitter warning and level timer.")
		return
	game._tick_spawner(game.SPAWN_FIRST_DELAY)
	game.player_pos = game.spawned_enemy_pos
	game._check_contact()
	if game.phase != 7 or game.lives != 0: # GAME_OVER
		_fail("The third hit must end the run.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 0:
		_fail("Game over must return to the title, not silently retry.")
		return
	game.menu_index = 0
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.lives != game.RUN_LIVES or game.campaign_level != 0:
		_fail("Starting a new run must restore all three lives at level one.")
		return
	print("PASS: 3 campaign maps, tile scoring/time pickup, spawner, three-life game over")
	quit(0)


func _build_route(rows: Array[String], cell: Vector2i, visited: Dictionary, route: Array[Vector2i]) -> void:
	visited[cell] = true
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var next: Vector2i = cell + direction
		if next.y < 0 or next.y >= rows.size() or next.x < 0 or next.x >= rows[next.y].length():
			continue
		if rows[next.y][next.x] == "#" or visited.has(next):
			continue
		route.append(direction)
		_build_route(rows, next, visited, route)
		route.append(-direction)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
