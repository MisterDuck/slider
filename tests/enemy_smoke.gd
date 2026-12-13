extends SceneTree
const Enemies = preload("res://scripts/enemy_system.gd")
const Rules = preload("res://scripts/tile_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var system := Enemies.new()
	system.rng.seed = 1234
	var rows: Array[String] = ["#########", "#.......#", "#.......#", "#.......#", "#.......#", "#.......#", "#########"]
	system.reset(rows, [{"kind": "puff", "pos": Vector2(3.5, 3.5)}], [])
	var enemy: Dictionary = system.enemies[0]
	enemy.dir = Vector2(1, 1).normalized()
	enemy.turn_in = 2.0
	system.tick_enemies(rows, 0.5)
	if absf(Vector2(enemy.pos).distance_to(Vector2(3.5, 3.5)) - 0.75) > 0.001 or absf(float(enemy.turn_in) - 1.5) > 0.001:
		_fail("Puff must move at normalized 1.5 tiles/sec and count down its turn.")
		return
	enemy.pos = Vector2(1.35, 2.5)
	enemy.dir = Vector2.LEFT
	enemy.turn_in = 2.0
	system.tick_enemies(rows, 0.1)
	if enemy.dir == Vector2.LEFT or not Rules.can_occupy(rows, enemy.pos) or float(enemy.turn_in) < 0.8 or float(enemy.turn_in) > 3.0:
		_fail("Puff must turn at walls and remain in valid floor space.")
		return
	for i in range(600):
		system.tick_enemies(rows, 0.05)
		if not Rules.can_occupy(rows, enemy.pos) or absf(Vector2(enemy.dir).length() - 1.0) > 0.001:
			_fail("Roaming puff must remain inside the map with normalized direction.")
			return
	var portal_defs := [{"cell": Vector2i(2, 2)}, {"cell": Vector2i(6, 2)}]
	system.reset(rows, [], portal_defs, 1)
	system.tick_portals(rows, 14.5)
	if not system.enemies.is_empty() or not system.portals[0].warning or system.portals[1].warning:
		_fail("Simultaneous portal warnings must reserve one available slot.")
		return
	system.tick_portals(rows, 0.5)
	if system.enemies.size() != 1 or system.portals[1].warning:
		_fail("Portal cap must prevent a second spawn.")
		return
	system.tick_portals(rows, 20.0)
	if system.enemies.size() != 1:
		_fail("Full portal cap must hold.")
		return
	system.enemies.clear()
	system.tick_portals(rows, 0.5)
	if system.enemies.size() != 1:
		_fail("Portal must resume after capacity becomes available.")
		return
	system.reset(rows, [], [], 10)
	system.spawn_puff(rows, Vector2(3.5, 3.5))
	system.spawn_puff(rows, Vector2(3.5, 3.5))
	system.spawn_puff(rows, Vector2(4.1, 3.5))
	if not system.touches(Vector2(3.5, 3.5)) or system.hit_at(Vector2(3.5, 3.5), 0.0, 9.0, 7.0) != 2 or system.enemies.size() != 1:
		_fail("Overlap hit must kill every touched enemy without piercing.")
		return
	var obstacle: Array[String] = ["#########", "#...#...#", "#...#...#", "#...#...#", "#.......#", "#.......#", "#########"]
	var target := Vector2(6.5, 2.5)
	system.reset(obstacle, [{"kind": "stalker", "pos": Vector2(2.5, 2.5)}], [])
	var stalker: Dictionary = system.enemies[0]
	var previous: Vector2 = stalker.pos
	system.tick_enemies(obstacle, 0.2, target)
	if absf(previous.distance_to(stalker.pos) - 0.6) > 0.001:
		_fail("Stalker must move at 3 tiles/sec.")
		return
	for i in range(160):
		system.tick_enemies(obstacle, 0.05, target)
		if not Rules.can_occupy(obstacle, stalker.pos):
			_fail("Stalker must not cross walls or blocked corners.")
			return
	if Vector2(stalker.pos).distance_to(target) > Enemies.CONTACT_RADIUS:
		_fail("Stalker must find a route around the wall without line of sight.")
		return
	# The open map has the same size as the previous wall map; old solid
	# cells must be explicitly cleared even if the grid region is unchanged.
	system.reset(rows, [{"kind": "stalker", "pos": Vector2(2.5, 2.5)}], [])
	system.tick_enemies(rows, 1.0, target)
	if Vector2(system.enemies[0].pos).distance_to(Vector2(5.5, 2.5)) > 0.001:
		_fail("Stalker navigation must forget walls from the previous same-sized map.")
		return
	system.reset(rows, [{"kind": "crawler", "pos": Vector2(2.5, 3.5), "waypoints": [Vector2(4.5, 3.5)]}], [])
	var crawler: Dictionary = system.enemies[0]
	system.tick_enemies(rows, 0.4, target)
	if Vector2(crawler.pos).distance_to(Vector2(3.5, 3.5)) > 0.001:
		_fail("Crawler must patrol cardinally at 2.5 tiles/sec.")
		return
	system.tick_enemies(rows, 0.8, Vector2(1.5, 1.5))
	if Vector2(crawler.pos).distance_to(Vector2(3.5, 3.5)) > 0.001:
		_fail("Crawler must reverse at its waypoint rather than chase.")
		return
	if system.spawn_enemy(rows, {"kind": "crawler", "pos": Vector2(2.5, 3.5), "waypoints": [Vector2(3.5, 4.5)]}):
		_fail("Crawler must reject diagonal routes.")
		return
	system.reset(obstacle, [{"kind": "wisp", "pos": Vector2(2.5, 2.5)}], [])
	var wisp: Dictionary = system.enemies[0]
	system.tick_enemies(obstacle, 1.0, target)
	if Vector2(wisp.pos).distance_to(Vector2(4.25, 2.5)) > 0.001 or Rules.can_occupy(obstacle, wisp.pos):
		_fail("Wisp must move directly through walls at 1.75 tiles/sec.")
		return
	system.tick_enemies(obstacle, 20.0, Vector2(100.0, -100.0))
	if Vector2(wisp.pos).x >= 9.0 or Vector2(wisp.pos).y < 0.0:
		_fail("Wisp must respect map boundaries.")
		return
	system.reset(rows, [], [{"cell": Vector2i(2, 2), "pool": {"wisp": 1.0, "puff": 0.0}}])
	system.tick_portals(rows, 15.0)
	if system.enemies.size() != 1 or system.enemies[0].kind != "wisp":
		_fail("Portal must use its configured positive-weight enemy pool.")
		return
	var arena: Array[String] = ["##############", "#............#", "#............#", "#............#", "#............#", "#............#", "##############"]
	var view := Rect2(0, 0, 14, 7)
	var prey := Vector2(10.5, 2.5)
	system.reset(arena, [{"kind": "charger", "pos": Vector2(2.5, 2.5)}], [])
	var charger: Dictionary = system.enemies[0]
	system.tick_enemies(arena, 0.25, prey, view)
	if charger.state != "warning" or charger.pos != Vector2(2.5, 2.5):
		_fail("Charger must stop for its warning.")
		return
	system.tick_enemies(arena, 0.25, Vector2(10.5, 4.5), view)
	if charger.state != "charge":
		_fail("Charger must charge after half a second.")
		return
	system.tick_enemies(arena, 0.5, Vector2(10.5, 4.5), view)
	if Vector2(charger.pos).distance_to(Vector2(6.0, 2.5)) > 0.001:
		_fail("Charge must lock direction and move at 7 tiles/sec.")
		return
	system.tick_enemies(arena, 0.5, prey, view)
	if charger.state != "recovery":
		_fail("Charge must end after one second.")
		return
	var stopped: Vector2 = charger.pos
	system.tick_enemies(arena, 1.0, prey, view)
	if charger.state != "roam" or charger.pos != stopped or absf(float(charger.cooldown) - 3.0) > 0.001:
		_fail("Charger must recover for one second and get a three-second cooldown.")
		return
	system.reset(obstacle, [{"kind": "charger", "pos": Vector2(2.5, 2.5)}], [])
	if system._attack_heading(obstacle, system.enemies[0], target, view) != Vector2.ZERO:
		_fail("Charger must not initiate through walls.")
		return
	system.reset(arena, [{"kind": "charger", "pos": Vector2(2.5, 2.5)}], [])
	if system._attack_heading(arena, system.enemies[0], prey, Rect2(5, 0, 9, 7)) != Vector2.ZERO:
		_fail("Offscreen enemy must not start an attack.")
		return
	charger = system.enemies[0]
	charger.pos = Vector2(11.5, 2.5)
	charger.state = "charge"
	charger.state_left = 1.0
	charger.aim = Vector2.RIGHT
	system.tick_enemies(arena, 0.5, prey, view)
	if charger.state != "recovery" or not Rules.can_occupy(arena, charger.pos):
		_fail("Charge must stop at walls without tunneling.")
		return
	system.reset(arena, [{"kind": "spitter", "pos": Vector2(2.5, 2.5)}], [])
	var spitter: Dictionary = system.enemies[0]
	spitter.cooldown = 0.0
	var spit_target := Vector2(6.5, 2.5)
	system.tick_enemies(arena, 0.5, spit_target, view)
	if system.projectiles.size() != 1 or spitter.pos != Vector2(2.5, 2.5) or Vector2(system.projectiles[0].dir).distance_to(Vector2.RIGHT) > 0.001:
		_fail("Spitter must stop, warn and fire along the locked heading.")
		return
	if system.tick_projectiles(arena, 0.4, spit_target, view) or Vector2(system.projectiles[0].pos).distance_to(Vector2(4.5, 2.5)) > 0.001:
		_fail("Hostile projectile must travel at 5 tiles/sec.")
		return
	if not system.tick_projectiles(arena, 0.4, spit_target, view) or not system.projectiles.is_empty():
		_fail("Hostile shot must hit player and disappear.")
		return
	system.projectiles.append({"pos": Vector2(3.5, 2.5), "dir": Vector2.RIGHT})
	if system.tick_projectiles(obstacle, 1.0, target, view) or not system.projectiles.is_empty():
		_fail("Hostile projectile must stop at walls.")
		return
	system.projectiles.append({"pos": Vector2(3.5, 2.5), "dir": Vector2.RIGHT})
	if system.tick_projectiles(arena, 1.0, prey, Rect2(5, 0, 9, 7)) or not system.projectiles.is_empty():
		_fail("Offscreen hostile projectile must be removed.")
		return
	system.projectiles.append({"pos": Vector2(2.5, 2.5), "dir": Vector2.RIGHT})
	system.reset(arena, [], [])
	if not system.projectiles.is_empty():
		_fail("Reset must clear hostile projectiles.")
		return
	print("PASS: six enemy behaviors, attack timing, wall and viewport collision, portal pools/cap, overlap hits")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
