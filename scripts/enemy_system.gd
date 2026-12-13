extends RefCounted
## Enemy simulation is independent of rendering and player restoration.
const Rules = preload("res://scripts/tile_rules.gd")
const PUFF_SPEED := 1.5
const STALKER_SPEED := 3.0
const CRAWLER_SPEED := 2.5
const WISP_SPEED := 1.75
const CHARGER_SPEED := 2.0
const CHARGE_SPEED := 7.0
const CHARGE_DURATION := 1.0
const CHARGE_RECOVERY := 1.0
const CHARGE_COOLDOWN := 3.0
const CHARGE_ALIGNMENT := 0.25 # provisional perpendicular tolerance, tiles
const SPITTER_SPEED := 1.5
const SPIT_INTERVAL := 3.0
const SPIT_RANGE := 6.0
const SPIT_SPEED := 5.0
const SPIT_HIT_RADIUS := 0.42
const ATTACK_WARNING := 0.5
const KINDS := ["puff", "stalker", "crawler", "wisp", "charger", "spitter"]
const DEFAULT_CAP := 10
const DEFAULT_INTERVAL := 15.0
const WARNING_SECONDS := 0.5
const HIT_RADIUS := 0.42
const CONTACT_RADIUS := 0.52
const DIRECTIONS := [Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1), Vector2.LEFT, Vector2(-1, -1), Vector2.UP, Vector2(1, -1)]

var enemies: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var pending_mystery: Array[Dictionary] = []
var roster: Array[String] = []
var projectiles: Array[Dictionary] = []
var charge_contact := false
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
	pending_mystery.clear()
	roster.clear()
	projectiles.clear()
	charge_contact = false
	navigation_rows.clear()
	next_steps.clear()


func reset(rows: Array[String], definitions: Array, portal_defs: Array, enemy_cap: int = DEFAULT_CAP) -> void:
	clear()
	cap = maxi(0, enemy_cap)
	for definition in definitions:
		if spawn_enemy(rows, definition):
			var kind: String = definition.get("kind", "puff")
			if kind not in roster:
				roster.append(kind)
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
				if str(kind) not in roster:
					roster.append(str(kind))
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
		"charger", "spitter":
			enemy.turn_in = 0.0
			enemy.state = "roam"
			enemy.state_left = 0.0
			enemy.cooldown = 0.0 if kind == "charger" else SPIT_INTERVAL - ATTACK_WARNING
			enemy.aim = Vector2.ZERO
			_turn(rows, enemy)
		"stalker":
			enemy.waypoint = pos
		"crawler":
			if definition.get("mode", "") == "wall_follow":
				# Wall-follow turns at tile centers using a right-hand rule
				# (left-hand configurable). Start must be a cell center.
				if not pos.is_equal_approx(Vector2(_cell(pos)) + Vector2(0.5, 0.5)):
					return false
				var heading: Vector2 = definition.get("direction", Vector2.RIGHT)
				if heading not in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
					return false
				enemy.mode = "wall_follow"
				enemy.dir = heading
				enemy.waypoint = pos
				enemy.hand = -1.0 if definition.get("hand", "right") == "left" else 1.0
				enemies.append(enemy)
				return true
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
	if enemy.get("mode", "") == "wall_follow":
		_tick_wall_crawler(rows, enemy, delta)
		return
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


func _tick_wall_crawler(rows: Array[String], enemy: Dictionary, delta: float) -> void:
	var left := CRAWLER_SPEED * maxf(0.0, delta)
	while left > 0.000001:
		var pos: Vector2 = enemy.pos
		var target: Vector2 = enemy.waypoint
		if pos.distance_to(target) <= 0.00001:
			var forward: Vector2 = enemy.dir
			var side := Vector2(-forward.y, forward.x) * float(enemy.hand)
			var chosen := false
			for raw in [side, forward, -side, -forward]:
				var heading: Vector2 = raw
				if _cardinal_segment_clear(rows, pos, pos + heading):
					enemy.dir = heading
					target = pos + heading
					enemy.waypoint = target
					chosen = true
					break
			if not chosen:
				break
		var distance := minf(left, minf(Rules.MAX_SWEEP, pos.distance_to(target)))
		if distance <= 0.000001:
			break
		var candidate := pos.move_toward(target, distance)
		if not Rules.can_occupy(rows, candidate):
			# A newly destroyed floor can obstruct a previously chosen leg.
			enemy.waypoint = pos
			break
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


static func _open_point(rows: Array[String], pos: Vector2) -> bool:
	var cell := _cell(pos)
	return cell.y >= 0 and cell.y < rows.size() and cell.x >= 0 and cell.x < rows[cell.y].length() and rows[cell.y][cell.x] != "#"


static func _line_clear(rows: Array[String], a: Vector2, b: Vector2, footprint: bool = false) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / (Rules.MAX_SWEEP * 0.5)))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if footprint:
			if not Rules.can_occupy(rows, p):
				return false
		elif not _open_point(rows, p):
			return false
	return true


static func _nearest_heading(offset: Vector2) -> Vector2:
	return Vector2.from_angle(roundf(offset.angle() / (PI / 4.0)) * PI / 4.0)


func _attack_heading(rows: Array[String], enemy: Dictionary, target: Vector2, view: Rect2) -> Vector2:
	var pos: Vector2 = enemy.pos
	var offset := target - pos
	if not view.has_point(pos) or not view.has_point(target) or offset.length() <= 0.00001:
		return Vector2.ZERO
	var heading := _nearest_heading(offset)
	if enemy.kind == "charger":
		if absf(offset.cross(heading)) > CHARGE_ALIGNMENT or not _line_clear(rows, pos, target, true):
			return Vector2.ZERO
	elif offset.length() > SPIT_RANGE or not _line_clear(rows, pos, target):
		return Vector2.ZERO
	return heading


func _tick_attacker(rows: Array[String], enemy: Dictionary, delta: float, player_pos: Vector2, view: Rect2) -> void:
	var left := maxf(0.0, delta)
	while left > 0.000001:
		var charger: bool = enemy.kind == "charger"
		var state: String = enemy.state
		if state == "roam":
			if float(enemy.cooldown) <= 0.000001:
				var aim := _attack_heading(rows, enemy, player_pos, view)
				if aim != Vector2.ZERO:
					enemy.aim = aim
					enemy.state = "warning"
					enemy.state_left = ATTACK_WARNING
					continue
			var dt := minf(left, 0.02)
			if float(enemy.cooldown) > 0.000001:
				dt = minf(dt, float(enemy.cooldown))
			_tick_puff(rows, enemy, dt, CHARGER_SPEED if charger else SPITTER_SPEED)
			enemy.cooldown = maxf(0.0, float(enemy.cooldown) - dt)
			left -= dt
			continue
		var dt := minf(left, float(enemy.state_left))
		if state == "charge":
			# Swept charge cannot tunnel through walls or past player contact.
			dt = minf(dt, Rules.MAX_SWEEP / CHARGE_SPEED)
			var pos: Vector2 = enemy.pos
			var aim: Vector2 = enemy.aim
			var candidate := pos + aim * CHARGE_SPEED * dt
			if not Rules.can_occupy(rows, candidate):
				enemy.state = "recovery"
				enemy.state_left = CHARGE_RECOVERY
				continue
			enemy.pos = candidate
			enemy.dir = aim
			if candidate.distance_to(player_pos) <= CONTACT_RADIUS:
				charge_contact = true
		enemy.state_left = maxf(0.0, float(enemy.state_left) - dt)
		left -= dt
		if float(enemy.state_left) > 0.000001:
			continue
		match state:
			"warning":
				if charger:
					enemy.state = "charge"
					enemy.state_left = CHARGE_DURATION
				else:
					# Locked aim, no homing. A warning that scrolls offscreen
					# completes harmlessly instead of firing an offscreen shot.
					if view.has_point(enemy.pos):
						projectiles.append({"pos": enemy.pos, "dir": enemy.aim})
					enemy.state = "roam"
					enemy.cooldown = SPIT_INTERVAL - ATTACK_WARNING
			"charge":
				enemy.state = "recovery"
				enemy.state_left = CHARGE_RECOVERY
			"recovery":
				enemy.state = "roam"
				enemy.cooldown = CHARGE_COOLDOWN
				_turn(rows, enemy)


func tick_projectiles(rows: Array[String], delta: float, player_pos: Vector2, view: Rect2) -> bool:
	var hit := false
	for i in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[i]
		var pos: Vector2 = shot.pos
		var direction: Vector2 = shot.dir
		var spent := not view.has_point(pos) or not _open_point(rows, pos)
		var left := SPIT_SPEED * maxf(0.0, delta)
		if not spent and pos.distance_to(player_pos) <= SPIT_HIT_RADIUS:
			spent = true
			hit = true
		while not spent and left > 0.000001:
			var step := minf(left, Rules.MAX_SWEEP)
			var candidate := pos + direction * step
			if not view.has_point(candidate) or not _open_point(rows, candidate):
				spent = true
				break
			pos = candidate
			if pos.distance_to(player_pos) <= SPIT_HIT_RADIUS:
				spent = true
				hit = true
			left -= step
		if spent:
			projectiles.remove_at(i)
		else:
			shot.pos = pos
	return hit


func tick_enemies(rows: Array[String], delta: float, player_pos: Vector2 = Vector2(1.5, 1.5), view: Rect2 = Rect2(0, 0, 12, 12)) -> void:
	charge_contact = false
	for enemy in enemies:
		match enemy.kind:
			"stalker":
				_ensure_navigation(rows)
				_tick_stalker(rows, enemy, delta, player_pos)
			"crawler":
				_tick_crawler(rows, enemy, delta)
			"wisp":
				_tick_wisp(rows, enemy, delta, player_pos)
			"charger", "spitter":
				_tick_attacker(rows, enemy, delta, player_pos, view)
			_:
				_tick_puff(rows, enemy, delta)


func _tick_puff(rows: Array[String], enemy: Dictionary, delta: float, speed: float = PUFF_SPEED) -> void:
	var left := maxf(0.0, delta)
	while left > 0.000001:
		if float(enemy.turn_in) <= 0.000001:
			_turn(rows, enemy)
		var dt := minf(left, minf(float(enemy.turn_in), Rules.MAX_SWEEP / speed))
		var direction: Vector2 = enemy.dir
		var pos: Vector2 = enemy.pos
		var candidate := pos + direction * speed * dt
		if direction != Vector2.ZERO and Rules.can_occupy(rows, candidate):
			enemy.pos = candidate
			enemy.turn_in = float(enemy.turn_in) - dt
		elif direction != Vector2.ZERO:
			# A blocked sweep step consumes its time; turn immediately.
			_turn(rows, enemy)
		else:
			enemy.turn_in = float(enemy.turn_in) - dt
		left -= dt


func available_slots() -> int:
	return maxi(0, cap - enemies.size() - _reserved_slots())


func mystery_candidates(rows: Array[String], view: Rect2, player_pos: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for y in range(maxi(0, floori(view.position.y)), mini(rows.size(), ceili(view.end.y))):
		for x in range(maxi(0, floori(view.position.x)), mini(rows[y].length(), ceili(view.end.x))):
			var pos := Vector2(x + 0.5, y + 0.5)
			if rows[y][x] != "." or not view.has_point(pos) or pos.distance_to(player_pos) < 3.0 or not Rules.can_occupy(rows, pos):
				continue
			var occupied := false
			for pending in pending_mystery:
				if pos.distance_to(pending.pos) < 0.01:
					occupied = true
					break
			if not occupied:
				result.append(pos)
	return result


func queue_mystery(options: Array[Vector2]) -> int:
	var choices := options.duplicate()
	var count := mini(2, mini(available_slots(), choices.size()))
	if roster.is_empty():
		return 0
	for i in range(count):
		var index := rng.randi_range(0, choices.size() - 1)
		var pos: Vector2 = choices.pop_at(index)
		pending_mystery.append({"kind": roster[rng.randi_range(0, roster.size() - 1)], "pos": pos, "left": WARNING_SECONDS})
	return count


func tick_mystery(rows: Array[String], delta: float) -> void:
	for i in range(pending_mystery.size() - 1, -1, -1):
		var pending: Dictionary = pending_mystery[i]
		pending.left = maxf(0.0, float(pending.left) - delta)
		if float(pending.left) <= 0.000001:
			pending_mystery.remove_at(i)
			spawn_enemy(rows, pending)


func _reserved_slots() -> int:
	var count := pending_mystery.size()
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
	if charge_contact:
		return true
	for enemy in enemies:
		if pos.distance_to(enemy.pos) <= CONTACT_RADIUS:
			return true
	return false
