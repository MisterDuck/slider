extends SceneTree
## Basic attack: manual press, independent cooldown, viewport-limited lifetime.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("The game scene script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(0)
	game.phase = 1 # PLAYING
	game.enemy_system.enemies.clear()
	game._fire()
	if game.shots.size() != 1 or game.shot_cooldown != 0.5:
		_fail("One press must fire one shot and start a half-second cooldown.")
		return
	game._fire()
	if game.shots.size() != 1:
		_fail("Holding or pressing again during cooldown must not create a new shot.")
		return
	game._tick_projectile(0.125)
	if game.shots.is_empty() or absf(Vector2(game.shots[0].pos).x - 2.5) > 0.01:
		_fail("The basic projectile must travel eight tiles per second.")
		return
	game.phase = 2 # PAUSED
	game._physics_process(3.0)
	if absf(Vector2(game.shots[0].pos).x - 2.5) > 0.01 or absf(game.shot_cooldown - 0.5) > 0.0001:
		_fail("Pause must freeze both projectile movement and firing cooldown.")
		return
	game.phase = 1
	game._physics_process(0.5)
	game._fire()
	if game.shots.size() != 2:
		_fail("A new press after cooldown must fire while the earlier shot is still flying.")
		return
	game._tick_projectile(0.5)
	if game.shots.size() != 2:
		_fail("Shots must not disappear after an arbitrary time while still onscreen.")
		return
	game._tick_projectile(0.25)
	if game.shots.size() != 1 or Vector2(game.shots[0].pos).x >= game.VIEW_CELLS:
		_fail("The leading shot must stop at the visible right edge, not the map edge.")
		return
	game._load_campaign(0)
	game.phase = 1
	game.facing = Vector2(1, 1)
	game._fire()
	game._tick_projectile(0.125)
	if game.shots.is_empty() or absf(Vector2(game.shots[0].pos).distance_to(Vector2(1.5, 1.5)) - 1.0) > 0.01:
		_fail("Diagonal shots must move at the same speed as cardinal shots.")
		return
	game._load_campaign(0)
	game.phase = 1
	game.player_pos = Vector2(11.4, 1.5) # Visible world X range is now [5.4, 17.4).
	game.enemy_system.enemies[0].pos = Vector2(17.6, 1.5) # Center is offscreen, despite edge proximity.
	game.shots.append({"pos": Vector2(17.1, 1.5), "dir": Vector2.RIGHT})
	game._tick_projectile(0.05)
	if game.enemy_system.enemies.size() != 1 or not game.shots.is_empty():
		_fail("A partially overlapping offscreen enemy must not be hit past the viewport edge.")
		return
	game._load_campaign(1)
	game.phase = 1
	game.enemy_system.enemies[0].pos = Vector2(2.5, 1.5)
	game.player_pos = Vector2(1.5, 1.5)
	game.facing = Vector2.RIGHT
	game._fire()
	game.player_pos = Vector2(24.5, 1.5) # Camera scrolls away before the shot moves.
	game._tick_projectile(1.0)
	if not game.shots.is_empty() or game.enemy_system.enemies.size() != 1:
		_fail("A shot left outside the current viewport must vanish without hitting an offscreen enemy.")
		return
	game._load_campaign(0)
	game.phase = 1
	game.enemy_system.enemies.clear()
	game.enemy_system.spawn_puff(game.rows, Vector2(3.5, 1.5))
	game.enemy_system.spawn_puff(game.rows, Vector2(3.5, 1.5))
	game.enemy_system.spawn_puff(game.rows, Vector2(5.5, 1.5))
	game._fire()
	game._tick_projectile(0.5)
	if game.enemy_system.enemies.size() != 1 or game.enemy_system.enemies[0].pos != Vector2(5.5, 1.5) or not game.shots.is_empty():
		_fail("First impact must kill overlapping enemies but not pierce a separated one.")
		return
	print("PASS: manual shots, pause/cooldown, 8 tiles/s, viewport range, overlap hits")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
