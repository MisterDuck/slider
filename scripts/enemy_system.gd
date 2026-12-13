extends RefCounted
## Enemy simulation is independent of rendering and player restoration.
const Rules = preload("res://scripts/tile_rules.gd")
const PUFF_SPEED := 1.5
const STALKER_SPEED := 3.0
const CRAWLER_SPEED := 2.5
const WISP_SPEED := 1.75
const KINDS := ["puff", "stalker", "crawler", "wisp"]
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
var navigation := AStarGrid2D.new()
var navigation_rows: Array[String] = []
var next_steps: Dictionary = {}


func _init() -> void:
	rng.randomize()


func clear() -> void:
	enemies.clear()
	portals.clear()
	navigation_rows.clear()
	next_steps.clear()


func reset(rows: Array[String], definitions: Array, portal_defs: Array, enemy_cap: int = DEFAULT_CAP) -> void:
	clear()
	cap = maxi(0, enemy_cap)
	for definition in definitions:
		spawn_enemy(rows, definition)
	for definition in portal_defs:
		var cell: Vector2i = definition.cell
		var pos := Vector2(cell) + Vector2(0.5, 0.5)
		if not Rules.can_occupy(rows, pos):
			continue
		var interval := maxf(WARNING_SECONDS, float(definition.get("interval", DEFAULT_INTERVAL)))
		var pool: Dictionary = {}
		var configured: Dictionary = definition.get("pool", {"puff": 1.0})
		for kind in configured:
			var weight := float(configured[kind])
			if kind in KINDS and is_finite(weight) and weight > 0.0:
				pool[kind] = weight
		if not pool.is_empty():
			portals.append({"cell": cell, "interval": interval, "remaining": interval, "warning": false, "pool": pool})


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
	return spawn_enemy(rows, {"kind": "puff", "pos": pos})


func spawn_enemy(rows: Array[String], definition: Dictionary) -> bool:
	var pos: Vector2 = definition.pos
	var kind: String = definition.get("kind", "puff")
	if kind not in KINDS or enemies.size() + _reserved_slots() >= cap or not Rules.can_occupy(rows, pos):
		return false
	var enemy := {"kind": kind, "pos": pos, "dir": Vector2.ZERO}
	match kind:
		"puff":
			enemy.turn_in = 0.0
			_turn(rows, enemy)
		"stalker":
			enemy.waypoint = pos
		"crawler":
			var route: Array[Vector2] = [pos]
			for raw in definition.get("waypoints", []):
				var point: Vector2 = raw
				if not _cardinal_segment_clear(rows, route[-1], point):
					return false
				route.append(point)
			if route.size() == 1:
				# A portal-created crawler gets a simple valid two-point route.
				for direction in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
					var point: Vector2 = pos + direction
					if _cardinal_segment_clear(rows, pos, point):
						route.append(point)
						break
			var loop := bool(definition.get("loop", false))
			if loop and route.size() > 1 and not _cardinal_segment_clear(rows, route[-1], route[0]):
				return false
			enemy.route = route
			enemy.route_index = 1 if route.size() > 1 else 0
			enemy.route_step = 1
			enemy.loop = loop
	enemies.append(enemy)
	return true


static func _cardinal_segment_clear(rows: Array[String], a: Vector2, b: Vector2) -> bool:
	if a.is_equal_approx(b) or (not is_equal_approx(a.x, b.x) and not is_equal_approx(a.y, b.y)):
		return false
	var count := maxi(1, ceili(a.distance_to(b) / Rules.MAX_SWEEP))
	for i in range(count + 1):
		if not Rules.can_occupy(rows, a.lerp(b, float(i) / count)):
			return false
	return true


func _ensure_navigation(rows: Array[String]) -> void:
	if rows == navigation_rows:
		return
	navigation_rows = rows.duplicate()
	next_steps.clear()
	var width := 0
	for row in rows:
		width = maxi(width, row.length())
	navigation.region = Rect2i(0, 0, width, rows.size())
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	navigation.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	navigation.update()
	for y in range(rows.size()):
		for x in range(width):
			# AStarGrid2D.update can be a no-op for equal-sized maps. Explicitly
			# assign both solid and open cells so a prior map cannot leave walls.
			var solid := x >= rows[y].length() or not Rules.can_occupy(rows, Vector2(x + 0.5, y + 0.5))
			navigation.set_point_solid(Vector2i(x, y), solid)


static func _cell(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x), floori(pos.y))


func _next_cell(from: Vector2i, goal: Vector2i) -> Vector2i:
	if not navigation.is_in_boundsv(from) or not navigation.is_in_boundsv(goal) or navigation.is_point_solid(from) or navigation.is_point_solid(goal):
		return from
	var key := Vector4i(from.x, from.y, goal.x, goal.y)
	if not next_steps.has(key):
		if next_steps.size() >= 4096:
			next_steps.clear()
		var path := navigation.get_id_path(from, goal)
		next_steps[key] = path[1] if path.size() > 1 else from
	return next_steps[key]


func _tick_stalker(rows: Array[String], enemy: Dictionary, delta: float, player_pos: Vector2) -> void:
	var left := STALKER_SPEED * maxf(0.0, delta)
	while left > 0.000001:
		var pos: Vector2 = enemy.pos
		var waypoint: Vector2 = enemy.waypoint
		if pos.distance_to(waypoint) <= 0.00001:
			var cell := _cell(pos)
			var center := Vector2(cell) + Vector2(0.5, 0.5)
			var goal := _cell(player_pos)
			if goal == cell:
				# At close range, still use one of eight headings.
				if pos.distance_to(player_pos) <= CONTACT_RADIUS:
					break
				var offset := player_pos - pos
				var heading := Vector2.from_angle(roundf(offset.angle() / (PI / 4.0)) * PI / 4.0)
				waypoint = pos + heading * minf(offset.length(), Rules.MAX_SWEEP)
			elif not pos.is_equal_approx(center):
				# Recenter on cardinal segments after a close-range pursuit.
				waypoint = Vector2(center.x, pos.y) if not is_equal_approx(pos.x, center.x) else center
			else:
				var next := _next_cell(cell, goal)
				if next == cell:
					break
				waypoint = Vector2(next) + Vector2(0.5, 0.5)
			enemy.waypoint = waypoint
		var distance := minf(left, minf(Rules.MAX_SWEEP, pos.distance_to(waypoint)))
		if distance <= 0.000001:
			break
		var candidate := pos.move_toward(waypoint, distance)
		if not Rules.can_occupy(rows, candidate):
			enemy.waypoint = pos
			break
		enemy.dir = (candidate - pos).normalized()
		enemy.pos = candidate
		left -= distance


func _tick_crawler(rows: Array[String], enemy: Dictionary, delta: float) -> void:
	var route: Array = enemy.route
	if route.size() < 2:
		return
	var left := CRAWLER_SPEED * maxf(0.0, delta)
	while left > 0.000001:
		var pos: Vector2 = enemy.pos
		var target: Vector2 = route[int(enemy.route_index)]
		if pos.is_equal_approx(target):
			var next := int(enemy.route_index) + int(enemy.route_step)
			if enemy.loop:
				next = posmod(next, route.size())
			elif next < 0 or next >= route.size():
				enemy.route_step = -int(enemy.route_step)
				next = int(enemy.route_index) + int(enemy.route_step)
			enemy.route_index = next
			continue
		var distance := minf(left, minf(Rules.MAX_SWEEP, pos.distance_to(target)))
		var candidate := pos.move_toward(target, distance)
		if not Rules.can_occupy(rows, candidate):
			break
		enemy.dir = (candidate - pos).normalized()
		enemy.pos = candidate
		left -= distance


func _tick_wisp(rows: Array[String], enemy: Dictionary, delta: float, player_pos: Vector2) -> void:
	if rows.is_empty():
		return
	var width := 0
	for row in rows:
		width = maxi(width, row.length())
	var margin := Rules.PLAYER_RADIUS
	var target := Vector2(clampf(player_pos.x, margin, width - margin), clampf(player_pos.y, margin, rows.size() - margin))
	var pos: Vector2 = enemy.pos
	enemy.dir = pos.direction_to(target)
	enemy.pos = pos.move_toward(target, WISP_SPEED * maxf(0.0, delta))


func tick_enemies(rows: Array[String], delta: float, player_pos: Vector2 = Vector2(1.5, 1.5)) -> void:
	for enemy in enemies:
		match enemy.kind:
			"stalker":
				_ensure_navigation(rows)
				_tick_stalker(rows, enemy, delta, player_pos)
			"crawler":
				_tick_crawler(rows, enemy, delta)
			"wisp":
				_tick_wisp(rows, enemy, delta, player_pos)
			_:
				_tick_puff(rows, enemy, delta)


func _tick_puff(rows: Array[String], enemy: Dictionary, delta: float) -> void:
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


func _pool_kind(pool: Dictionary) -> String:
	var total := 0.0
	for weight in pool.values():
		total += float(weight)
	var roll := rng.randf() * total
	var last := "puff"
	for kind in pool:
		last = str(kind)
		roll -= float(pool[kind])
		if roll < 0.0:
			return last
	return last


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
				spawn_enemy(rows, {"kind": _pool_kind(portal.pool), "pos": Vector2(portal.cell) + Vector2(0.5, 0.5)})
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
