extends RefCounted
## Enemy simulation is independent of rendering and player restoration.
const Rules = preload("res://scripts/tile_rules.gd")
const PUFF_SPEED := 1.5
const DEFAULT_CAP := 10
const DEFAULT_INTERVAL := 15.0
const WARNING_SECONDS := 0.5
const HIT_RADIUS := 0.42
const CONTACT_RADIUS := 0.52
const DIRECTIONS := [Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1), Vector2.LEFT, Vector2(-1, -1), Vector2.UP, Vector2(1, -1)]

var enemies: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var cap := DEFAULT_CAP
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func clear() -> void:
	enemies.clear()
	portals.clear()


func reset(rows: Array[String], definitions: Array, portal_defs: Array, enemy_cap: int = DEFAULT_CAP) -> void:
	clear()
	cap = maxi(0, enemy_cap)
	for definition in definitions:
		if definition.get("kind", "puff") == "puff":
			spawn_puff(rows, definition.pos)
	for definition in portal_defs:
		var cell: Vector2i = definition.cell
		var pos := Vector2(cell) + Vector2(0.5, 0.5)
		if not Rules.can_occupy(rows, pos):
			continue
		var interval := maxf(WARNING_SECONDS, float(definition.get("interval", DEFAULT_INTERVAL)))
		portals.append({"cell": cell, "interval": interval, "remaining": interval, "warning": false})


func _choose_direction(rows: Array[String], pos: Vector2, previous: Vector2) -> Vector2:
	var valid: Array[Vector2] = []
	for raw in DIRECTIONS:
		var direction: Vector2 = raw.normalized()
		if Rules.can_occupy(rows, pos + direction * Rules.MAX_SWEEP):
			valid.append(direction)
	if valid.size() > 1:
		valid.erase(previous)
	if valid.is_empty():
		return Vector2.ZERO
	return valid[rng.randi_range(0, valid.size() - 1)]


func _turn(rows: Array[String], enemy: Dictionary) -> void:
	enemy.dir = _choose_direction(rows, enemy.pos, enemy.dir)
	enemy.turn_in = rng.randf_range(1.0, 3.0)


func spawn_puff(rows: Array[String], pos: Vector2) -> bool:
	if enemies.size() >= cap or not Rules.can_occupy(rows, pos):
		return false
	var enemy := {"kind": "puff", "pos": pos, "dir": Vector2.ZERO, "turn_in": 0.0}
	_turn(rows, enemy)
	enemies.append(enemy)
	return true


func tick_enemies(rows: Array[String], delta: float) -> void:
	for enemy in enemies:
		var left := maxf(0.0, delta)
		while left > 0.000001:
			if float(enemy.turn_in) <= 0.000001:
				_turn(rows, enemy)
			var dt := minf(left, minf(float(enemy.turn_in), Rules.MAX_SWEEP / PUFF_SPEED))
			var direction: Vector2 = enemy.dir
			var pos: Vector2 = enemy.pos
			var candidate := pos + direction * PUFF_SPEED * dt
			if direction != Vector2.ZERO and Rules.can_occupy(rows, candidate):
				enemy.pos = candidate
				enemy.turn_in = float(enemy.turn_in) - dt
			elif direction != Vector2.ZERO:
				# A blocked sweep step consumes its time; turn immediately.
				_turn(rows, enemy)
			else:
				enemy.turn_in = float(enemy.turn_in) - dt
			left -= dt


func _reserved_slots() -> int:
	var count := 0
	for portal in portals:
		if portal.warning:
			count += 1
	return count


func tick_portals(rows: Array[String], delta: float) -> void:
	# Chronological substeps shared across all portals so simultaneous
	# warnings reserve capacity before a spawn; stable definition order
	# resolves ties. While capped, hold at the start of the warning.
	var left := maxf(0.0, delta)
	while left > 0.000001:
		var dt := left
		var has_countdown := false
		for portal in portals:
			if not portal.warning and float(portal.remaining) <= WARNING_SECONDS + 0.000001:
				if enemies.size() + _reserved_slots() < cap:
					portal.warning = true
					portal.remaining = WARNING_SECONDS
				else:
					continue
			var until_event := float(portal.remaining) if portal.warning else float(portal.remaining) - WARNING_SECONDS
			dt = minf(dt, maxf(0.0, until_event))
			has_countdown = true
		if not has_countdown:
			return
		for portal in portals:
			if portal.warning or float(portal.remaining) > WARNING_SECONDS + 0.000001:
				portal.remaining = maxf(0.0, float(portal.remaining) - dt)
		left -= dt
		for portal in portals:
			if portal.warning and float(portal.remaining) <= 0.000001:
				portal.warning = false
				spawn_puff(rows, Vector2(portal.cell) + Vector2(0.5, 0.5))
				portal.remaining = float(portal.interval)
		# Start warnings at the exact interval boundary, even if delta ends.
		for portal in portals:
			if not portal.warning and float(portal.remaining) <= WARNING_SECONDS + 0.000001 and enemies.size() + _reserved_slots() < cap:
				portal.warning = true
				portal.remaining = WARNING_SECONDS
		if dt <= 0.000001:
			return


func portal_warning(cell: Vector2i) -> float:
	for portal in portals:
		if portal.cell == cell and portal.warning:
			return 0.4 + 0.6 * absf(sin(float(portal.remaining) * TAU * 4.0))
	return 0.0


func hit_at(pos: Vector2, visible_left: float, visible_right: float, visible_height: float) -> int:
	var hits := 0
	for i in range(enemies.size() - 1, -1, -1):
		var enemy_pos: Vector2 = enemies[i].pos
		if enemy_pos.x >= visible_left and enemy_pos.x < visible_right and enemy_pos.y >= 0.0 and enemy_pos.y < visible_height and pos.distance_to(enemy_pos) <= HIT_RADIUS:
			enemies.remove_at(i)
			hits += 1
	return hits


func touches(pos: Vector2) -> bool:
	for enemy in enemies:
		if pos.distance_to(enemy.pos) <= CONTACT_RADIUS:
			return true
	return false
