extends RefCounted
## Attempt-local destruction and platform paths. Original authored rows and
## terrain definitions never mutate. Center-cell support is provisional.
const Rules = preload("res://scripts/tile_rules.gd")
const ENTRY_FUSE := 1.0
const CHAIN_DELAY := 0.25
const CARDINAL := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const HALF_DECK := 0.5

var explosive: Dictionary = {}
var holes: Dictionary = {}
var fuses: Dictionary = {}
var platforms: Array[Dictionary] = []
var enabled := false


func reset(rows: Array[String], terrain: Dictionary, definitions: Array) -> void:
	explosive.clear()
	holes.clear()
	fuses.clear()
	platforms.clear()
	for cell in terrain:
		match terrain[cell].kind:
			"explosive":
				explosive[cell] = true
			"gap":
				holes[cell] = true
	for definition in definitions:
		var path: Array[Vector2] = []
		for point in definition.get("path", []):
			path.append(Vector2(point))
		if path.size() < 2:
			continue
		var loop := bool(definition.get("loop", false))
		var valid := true
		for i in range(path.size()):
			if not Rules.can_occupy(rows, path[i]):
				valid = false
			if i > 0 and not _clear_segment(rows, path[i - 1], path[i]):
				valid = false
		if loop and not _clear_segment(rows, path[-1], path[0]):
			valid = false
		if not valid:
			continue
		var speed := float(definition.get("speed", 2.0))
		var wait := float(definition.get("wait", 2.0))
		if not is_finite(speed) or speed <= 0.0 or not is_finite(wait) or wait < 0.0:
			continue
		platforms.append({"path": path, "pos": path[0], "index": 1, "step": 1, "loop": loop, "speed": speed, "wait": wait, "left": wait})
	enabled = not explosive.is_empty() or not holes.is_empty() or not platforms.is_empty()


static func _clear_segment(rows: Array[String], a: Vector2, b: Vector2) -> bool:
	if a.is_equal_approx(b):
		return false
	var steps := maxi(1, ceili(a.distance_to(b) / Rules.MAX_SWEEP))
	for i in range(steps + 1):
		if not Rules.can_occupy(rows, a.lerp(b, float(i) / steps)):
			return false
	return true


func arm(cell: Vector2i) -> bool:
	if not explosive.has(cell) or holes.has(cell) or fuses.has(cell):
		return false
	fuses[cell] = ENTRY_FUSE
	return true


func tick_fuses(delta: float) -> Array[Vector2i]:
	var destroyed: Array[Vector2i] = []
	var left := maxf(0.0, delta)
	while not fuses.is_empty():
		var next := INF
		for value in fuses.values():
			next = minf(next, float(value))
		var dt := minf(left, next)
		for cell in fuses:
			fuses[cell] = maxf(0.0, float(fuses[cell]) - dt)
		left -= dt
		var due: Array[Vector2i] = []
		for cell in fuses:
			if float(fuses[cell]) <= 0.000001:
				due.append(cell)
		if due.is_empty():
			break
		# Mark simultaneous blasts before scheduling their neighbors.
		for cell in due:
			fuses.erase(cell)
			holes[cell] = true
			destroyed.append(cell)
		for cell in due:
			for direction in CARDINAL:
				var neighbor: Vector2i = cell + direction
				if explosive.has(neighbor) and not holes.has(neighbor):
					fuses[neighbor] = minf(float(fuses.get(neighbor, INF)), CHAIN_DELAY)
		if left <= 0.000001:
			break
	return destroyed


func tick_platforms(delta: float) -> void:
	for platform in platforms:
		var left := maxf(0.0, delta)
		var path: Array = platform.path
		while left > 0.000001:
			if float(platform.left) > 0.000001:
				var pause := minf(left, float(platform.left))
				platform.left = maxf(0.0, float(platform.left) - pause)
				left -= pause
				continue
			var target: Vector2 = path[int(platform.index)]
			var pos: Vector2 = platform.pos
			var travel := pos.distance_to(target) / float(platform.speed)
			var dt := minf(left, travel)
			platform.pos = pos.move_toward(target, float(platform.speed) * dt)
			left -= dt
			if Vector2(platform.pos).distance_to(target) > 0.000001:
				break
			platform.pos = target
			platform.left = float(platform.wait)
			var next := int(platform.index) + int(platform.step)
			if platform.loop:
				next = posmod(next, path.size())
			elif next < 0 or next >= path.size():
				platform.step = -int(platform.step)
				next = int(platform.index) + int(platform.step)
			platform.index = next


func supporting_platform(pos: Vector2) -> int:
	# Prefer the closest deck when two overlap, with stable ties.
	var selected := -1
	var best := INF
	for i in range(platforms.size()):
		var relative: Vector2 = pos - Vector2(platforms[i].pos)
		if absf(relative.x) <= HALF_DECK and absf(relative.y) <= HALF_DECK and relative.length_squared() < best:
			best = relative.length_squared()
			selected = i
	return selected


func visual_state(cell: Vector2i) -> Dictionary:
	if holes.has(cell):
		return {"hole": true}
	if fuses.has(cell):
		return {"fuse": fuses[cell]}
	return {}
