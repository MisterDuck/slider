extends SceneTree
## Validates progression, attempt outcomes and legacy combat fixtures.

const Generator = preload("res://scripts/level_generator.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("The game scene script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(0)
	game.phase = 1
	if game.enemy_system.enemies.size() != 1 or game.enemy_system.portals.size() != 1:
		_fail("Level one must begin with a puff and a spawn portal.")
		return
	var first_portal: Vector2i = game.enemy_system.portals[0].cell
	if first_portal.x >= game.VIEW_CELLS or game.rows[first_portal.y][first_portal.x] != "E":
		_fail("Level one portal must be visible and neutral.")
		return
	var initial_enemy: Vector2 = game.enemy_system.enemies[0].pos
	game._tick_enemy(0.25)
	if game.enemy_system.enemies[0].pos == initial_enemy:
		_fail("Level one puff must move.")
		return
	game._tick_spawner(14.5)
	if game.enemy_system.enemies.size() != 1 or not game.enemy_system.portals[0].warning:
		_fail("Portal must warn for its final half-second before spawn.")
		return
	game._tick_spawner(0.5)
	if game.enemy_system.enemies.size() != 2:
		_fail("Level one portal must produce another puff.")
		return
	game._reset_board()
	if game.enemy_system.enemies.size() != 1 or game.enemy_system.enemies[0].pos != initial_enemy or game.enemy_system.portals[0].remaining != 15.0:
		_fail("Retry must restore level one's initial enemy and portal state.")
		return
	for level_index in game.LEVELS.size():
		game._load_campaign(level_index)
		game.phase = 1 # PLAYING
		if game.preset != -1 or game.level_time <= 0.0:
			_fail("Campaign level configuration is invalid.")
			return
		var route: Array[Vector2i] = []
		var visited: Dictionary = {}
		_build_route(game.rows, game.player, visited, route)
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
		# Dynamic-floor fixture has destructive runtime state; its safe bypass
		# and objective accounting are exercised in dynamic_floor_smoke.
		if game.dynamic_floor.enabled:
			continue
		# Static geometry/objective check only. Dynamic terrain timing and
		# movement transitions are covered separately by terrain_smoke.
		for direction in route:
			game._move(Vector2(direction), 1.0)
		if game.dirty_count != 0 or game.phase != 3:
			_fail("Campaign level %d has unreachable dirty tiles." % [level_index + 1])
			return
	game.lives = game.RUN_LIVES
	game._load_campaign(0)
	game.phase = 1
	var count_before: int = game.dirty_count
	game._move(Vector2.RIGHT, 1.0)
	game._move(Vector2.LEFT, 1.0)
	game._move(Vector2.RIGHT, 1.0)
	if game.dirty_count != count_before - 1:
		_fail("Restoring a tile must resolve its objective exactly once.")
		return
	game.lives = 2
	game.phase = 3 # WON
	game._unhandled_input(_key(KEY_ENTER))
	if game.campaign_level != 1 or game.phase != 1 or game.lives != 2 or game.enemy_system.enemies.size() != 1:
		_fail("Winning level one must advance with lives intact.")
		return
	var enemy_start: Vector2 = game.enemy_system.enemies[0].pos
	game.phase = 2 # PAUSED
	game._physics_process(1.0)
	if game.enemy_system.enemies[0].pos != enemy_start:
		_fail("Enemy movement must stop while paused.")
		return
	game.phase = 1
	game._tick_enemy(0.25)
	if game.enemy_system.enemies[0].pos == enemy_start:
		_fail("The stalker must pursue during active play.")
		return
	game.player_pos = game.enemy_system.enemies[0].pos - Vector2(0.8, 0.0)
	game.facing = Vector2.RIGHT
	game._unhandled_input(_key(KEY_SPACE))
	if game.shots.is_empty():
		_fail("Space must fire in active campaign gameplay instead of confirming a menu.")
		return
	game._tick_projectile(0.12)
	if not game.enemy_system.enemies.is_empty():
		_fail("A projectile should defeat the enemy.")
		return
	game.lives = game.RUN_LIVES
	game._reset_board()
	game.phase = 1
	game.player_pos = game.enemy_system.enemies[0].pos
	game._check_contact()
	if game.phase != 6 or game.lives != 2: # HIT
		_fail("Contact must cost one life and end the attempt.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.campaign_level != 1 or game.lives != 2 or game.enemy_system.enemies.size() != 1:
		_fail("Retry must restore the current stage while retaining deducted lives.")
		return
	game.remaining = game.level_time + 10.0
	game.pickups.place("silver", game.player_pos)
	game._collect_pickup()
	game._collect_pickup()
	if not game.pickups.active.is_empty() or game.remaining != game.level_time + 30.0:
		_fail("Collected hourglass must add seconds once, without a timer cap.")
		return
	game._load_campaign(2)
	game.phase = 1
	var portal_cell: Vector2i = game.enemy_system.portals[0].cell
	if game.rows[portal_cell.y][portal_cell.x] != "E" or game.enemy_system.enemies.size() != 1:
		_fail("Stage three must start with one crawler and a neutral portal.")
		return
	var dirty_before: int = game.dirty_count
	game.player_pos = Vector2(portal_cell) + Vector2(0.5, 0.5)
	game._paint_overlap()
	if game.dirty_count != dirty_before:
		_fail("A portal must not count toward completion.")
		return
	game.player_pos = Vector2(1.5, 1.5)
	game.phase = 2
	game._physics_process(10.0)
	if game.enemy_system.enemies.size() != 1 or game.enemy_system.portals[0].remaining != 15.0:
		_fail("Portal timer must stop while paused.")
		return
	game.phase = 1
	game._tick_spawner(15.0)
	if game.enemy_system.enemies.size() != 2 or game.enemy_system.enemies[1].kind != "wisp":
		_fail("Portal must spawn a wisp after its interval.")
		return
	var spawned: Vector2 = game.enemy_system.enemies[1].pos
	game.player_pos = spawned - Vector2(0.8, 0.0)
	game.facing = Vector2.RIGHT
	game._fire()
	game._tick_projectile(0.12)
	if game.enemy_system.enemies.size() != 1:
		_fail("A spawned wisp must die in one shot.")
		return
	game._tick_spawner(15.0)
	if game.enemy_system.enemies.size() != 2:
		_fail("Portal must continue spawning on its interval.")
		return
	game.player_pos = game.enemy_system.enemies[1].pos
	game._check_contact()
	if game.phase != 6 or game.lives != 1:
		_fail("Contact with spawned wisp must cost one life.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.enemy_system.enemies.size() != 1 or game.enemy_system.portals[0].remaining != 15.0 or game.remaining != game.level_time:
		_fail("Retry must reset portal and level timer.")
		return
	game._tick_spawner(15.0)
	game.player_pos = game.enemy_system.enemies[1].pos
	game._check_contact()
	if game.phase != 7 or game.lives != 0:
		_fail("Third hit must end the run.")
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
	var initial_rows: Array[String] = game.rows.duplicate()
	game._move(Vector2.RIGHT, 1.0)
	var before_pause: int = game.dirty_count
	var before_pos: Vector2 = game.player_pos
	game.phase = 2
	game._unhandled_input(_key(KEY_R))
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.dirty_count != before_pause or game.player_pos != before_pos:
		_fail("Pause must resume without restoring the board or granting a free restart.")
		return
	game.remaining = 0.01
	game.enemy_system.enemies[0].pos = game.player_pos
	game._physics_process(0.02)
	game._check_contact()
	game._lose_life(true)
	if game.phase != 4 or game.lives != 2:
		_fail("Timeout wins the tick and costs one life even with simultaneous contact.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.lives != 2 or game.rows != initial_rows or game.remaining != game.level_time or game.dirty_count != count_before:
		_fail("Timeout retry must reset the same level and retain deducted lives.")
		return
	game.phase = 3
	game.enemy_system.enemies[0].pos = game.player_pos
	game._check_contact()
	if game.phase != 3 or game.lives != 2:
		_fail("A committed victory cannot be overwritten by contact.")
		return
	game.phase = 1
	game.lives = 1
	game.remaining = 0.01
	game._physics_process(0.02)
	if game.phase != 7 or game.lives != 0:
		_fail("Final timeout must end the run.")
		return
	game._load_campaign(3)
	game.phase = 1
	if game.enemy_system.enemies.size() != 2 or game.enemy_system.enemies[0].kind != "charger" or game.enemy_system.enemies[1].kind != "spitter":
		_fail("Fourth combat fixture must contain both new enemy types.")
		return
	game.enemy_system.projectiles.append({"pos": game.player_pos, "dir": Vector2.RIGHT})
	game.lives = 3
	game._physics_process(0.01)
	if game.lives != 2 or game.phase != 6:
		_fail("Hostile projectile must cost exactly one life.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if not game.enemy_system.projectiles.is_empty() or game.enemy_system.enemies.size() != 2 or game.lives != 2:
		_fail("Retry must clear hostile projectiles and restore enemies.")
		return
	print("PASS: campaign objectives, progression, contact/timeout, pause, uncapped clock and enemy fixtures")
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
