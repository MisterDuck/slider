extends SceneTree
const DynamicFloor = preload("res://scripts/dynamic_floor.gd")
const Rules = preload("res://scripts/tile_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(6)
	game.phase = 1
	var floor_state: Variant = game.dynamic_floor
	if floor_state.explosive.size() != 6 or floor_state.holes.size() != 10 or floor_state.platforms.size() != 2:
		_fail("Fixture must have all explosives, gaps and platforms.")
		return
	var visited := {Vector2i(1, 1): true}
	var queue: Array[Vector2i] = [Vector2i(1, 1)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction in DynamicFloor.CARDINAL:
			var next: Vector2i = cell + direction
			if visited.has(next) or floor_state.holes.has(next) or floor_state.explosive.has(next):
				continue
			if not Rules.can_occupy(game.rows, Vector2(next) + Vector2(0.5, 0.5)):
				continue
			visited[next] = true
			queue.append(next)
	for y in range(game.rows.size()):
		for x in range(game.rows[y].length()):
			var cell := Vector2i(x, y)
			if Rules.is_required(game.rows, cell, game.terrain) and not floor_state.explosive.has(cell) and not visited.has(cell):
				_fail("All ordinary required floor must remain reachable after the chain.")
				return
	var dirty: int = game.dirty_count
	var first := Vector2i(5, 1)
	if not floor_state.arm(first) or floor_state.arm(first):
		_fail("Entry fuse must arm once.")
		return
	if not floor_state.tick_fuses(0.99).is_empty():
		_fail("Explosion must wait one second.")
		return
	var destroyed: Array[Vector2i] = floor_state.tick_fuses(0.01)
	if destroyed.size() != 1 or destroyed[0] != first:
		_fail("First explosion must occur at the one-second deadline.")
		return
	game._resolve_explosions(destroyed)
	if game.dirty_count != dirty - 1 or game.enemy_rows[1][5] != "#":
		_fail("Destruction must resolve objective and block ordinary enemy navigation.")
		return
	destroyed = floor_state.tick_fuses(0.25)
	if destroyed.size() != 2:
		_fail("Chain must spread cardinally after 0.25 seconds.")
		return
	game._resolve_explosions(destroyed)
	destroyed = floor_state.tick_fuses(1.0)
	game._resolve_explosions(destroyed)
	if floor_state.holes.size() != 16 or game.dirty_count != dirty - 6:
		_fail("Chain must resolve each explosive once and leave six holes.")
		return
	var repeated: Array[Vector2i] = [first]
	game._resolve_explosions(repeated)
	if game.dirty_count != dirty - 6:
		_fail("Repeated destruction must not double-count.")
		return
	game._reset_board()
	game.phase = 1
	if floor_state.holes.size() != 10 or not floor_state.fuses.is_empty() or game.dirty_count != dirty:
		_fail("Retry must restore all explosive tiles and objectives.")
		return
	game.player_pos = Vector2(5.5, 1.5)
	game._paint_overlap()
	var painted_count: int = game.dirty_count
	floor_state.arm(first)
	game.player_pos = Vector2(2.5, 1.5)
	game.enemy_system.spawn_puff(game.rows, Vector2(5.5, 1.5))
	game._resolve_explosions(floor_state.tick_fuses(1.0))
	if game.dirty_count != painted_count or not game.enemy_system.enemies.is_empty():
		_fail("Blast must kill enemy and not count previously painted floor twice.")
		return
	game._reset_board()
	game.phase = 1
	game.player_pos = Vector2(3.5, 8.5)
	game._advance_dynamic_floor(Vector2.ZERO, 2.0)
	if game.player_pos.distance_to(Vector2(3.5, 8.5)) > 0.015:
		_fail("Default platform must wait two seconds at its first stop.")
		return
	game._advance_dynamic_floor(Vector2.ZERO, 1.0)
	if game.player_pos.distance_to(Vector2(5.5, 8.5)) > 0.025 or game.phase != 1:
		_fail("Rider must be carried across gap at two tiles/sec.")
		return
	var before: Vector2 = game.player_pos
	var platform_before: Vector2 = floor_state.platforms[0].pos
	game.phase = 2
	game._physics_process(3.0)
	if game.player_pos != before or floor_state.platforms[0].pos != platform_before:
		_fail("Pause must freeze passenger and platforms.")
		return
	game.phase = 1
	game.effects["barrier"] = 20.0
	var stock: int = game.lives
	game.player_pos = Vector2(6.5, 9.5)
	if game._visit_dynamic_floor() or game.lives != stock - 1:
		_fail("Unsupported gap must cost one life even with shield.")
		return
	game._reset_board()
	game.phase = 1
	game.player_pos = Vector2(5.5, 1.5)
	game.effects["barrier"] = 20.0
	stock = game.lives
	game._visit_dynamic_floor()
	game._resolve_explosions(floor_state.tick_fuses(1.0))
	if game.lives != stock - 1 or game.phase != 6:
		_fail("Falling through detonated tile must cost exactly one life.")
		return
	print("PASS: explosive fuse, cardinal cascade, objectives, enemy blast, support, carry, fall, pause, retry")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
