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
	print("PASS: puff speed, wall turns, movement bounds, portal warning/cap/resume, overlap hits")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
