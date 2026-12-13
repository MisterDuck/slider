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
	game.pickups.wait_left = 50.0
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
	# Exercise all patterns in the same controlled arena. Debug acquisition
	# uses the same equip method as the future pickup scheduler.
	game._load_campaign(0)
	game.phase = 1
	game.enemy_system.enemies.clear()
	game.facing = Vector2(1, 1)
	for fixture in [["basic", 1], ["triple", 3], ["four", 4], ["eight", 8], ["bouncing", 1]]:
		game.shots.clear()
		game.shot_cooldown = 0.0
		game._equip_weapon(fixture[0])
		game._fire()
		if game.shots.size() != fixture[1] or game.shot_cooldown != 0.5:
			_fail("Each weapon must create its specified volley on the shared cooldown.")
			return
		var seen: Dictionary = {}
		for shot in game.shots:
			var direction: Vector2 = shot.dir
			if absf(direction.length() - 1.0) > 0.001 or seen.has(Vector2i(roundi(direction.x), roundi(direction.y))):
				_fail("Volley headings must be normalized and distinct.")
				return
			seen[Vector2i(roundi(direction.x), roundi(direction.y))] = true
		if fixture[0] == "triple":
			var heading: Vector2 = game.facing.normalized()
			for i in range(3):
				var direction: Vector2 = game.shots[i].dir
				if absf(rad_to_deg(heading.angle_to(direction)) - float(i - 1) * 25.0) > 0.001:
					_fail("Triple must fan exactly 25 degrees on each side of facing.")
					return
		if fixture[0] == "four" and (not seen.has(Vector2i(1, 0)) or not seen.has(Vector2i(-1, 0)) or not seen.has(Vector2i(0, 1)) or not seen.has(Vector2i(0, -1))):
			_fail("Four-direction must use fixed cardinal headings.")
			return
	game._equip_weapon("triple")
	game._tick_weapon(7.0)
	if game.weapon_remaining != 13.0:
		_fail("Special weapon must have a 20-second active timer.")
		return
	game.phase = 2
	game._physics_process(5.0)
	game._tick_weapon(5.0)
	if game.weapon_remaining != 13.0:
		_fail("Pause must freeze the weapon timer.")
		return
	game.phase = 1
	game._equip_weapon("triple")
	if game.weapon_remaining != 20.0 or game.shot_cooldown != 0.5:
		_fail("Refresh must reset duration without resetting shared cooldown.")
		return
	game._equip_weapon("eight")
	if game.active_weapon != "eight" or game.weapon_remaining != 20.0:
		_fail("Different weapon replaces the previous slot.")
		return
	game._tick_weapon(20.0)
	if game.active_weapon != "basic" or game.weapon_remaining != 0.0 or game.shots[0].kind != "bouncing":
		_fail("Expiry returns basic but must not change already-fired shots.")
		return
	# Narrow lane, both ends are actual walls. Six impacts consume a shot.
	var lane: Array[String] = ["#####", "#...#", "#####"]
	game.rows = lane
	game.player_pos = Vector2(2.5, 1.5)
	game.shots.clear()
	game.shot_cooldown = 0.0
	game.facing = Vector2.RIGHT
	game._equip_weapon("bouncing")
	game._fire()
	game._tick_projectile(0.25)
	if game.shots.size() != 1 or game.shots[0].bounces != 1 or Vector2(game.shots[0].dir).x >= 0.0:
		_fail("Bouncing shot must reflect at an actual wall.")
		return
	game._tick_projectile(1.5)
	if game.shots.size() != 1 or game.shots[0].bounces != 5:
		_fail("Bouncing shot must survive exactly five wall rebounds.")
		return
	game._tick_projectile(0.5)
	if not game.shots.is_empty():
		_fail("Sixth wall impact must consume bouncing shot.")
		return
	game._load_campaign(0)
	game.phase = 1
	game.enemy_system.enemies.clear()
	game.player_pos = Vector2(11.4, 1.5)
	game.shots.append({"pos": Vector2(17.1, 1.5), "dir": Vector2.RIGHT, "kind": "bouncing", "bounces": 0})
	game._tick_projectile(0.1)
	if not game.shots.is_empty():
		_fail("Bouncing shot must disappear at viewport edge.")
		return
	game._equip_weapon("eight")
	game._reset_board()
	if game.active_weapon != "basic" or game.weapon_remaining != 0.0 or not game.shots.is_empty():
		_fail("Retry must clear weapon duration and projectiles.")
		return
	print("PASS: basic and special volleys, cooldown, timer, pause, wall bounce, viewport and overlap hits")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
