extends RefCounted
## Static layouts only: every generated level carries a verified completion route.

const Rules = preload("res://scripts/tile_rules.gd")
const VERSION := 2 # Width/height presets changed; v1 seed layouts are not compatible.
const STEP_SECONDS := 0.32 # Conservative upper bound for one tile at 4 tiles per second.
const PRESETS := [Vector2i(18, 12), Vector2i(26, 12), Vector2i(34, 12)]
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


static func generate(seed: int, preset: int = 0) -> Dictionary:
	if preset < 0 or preset >= PRESETS.size():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var size: Vector2i = PRESETS[preset]
	var grid: Array[Array] = []
	for y in size.y:
		var row: Array = []
		for x in size.x:
			row.append("#" if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1 else ".")
		grid.append(row)
	var spawn := Vector2i(1, 1)
	var candidates: Array[Vector2i] = []
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var cell := Vector2i(x, y)
			if cell != spawn:
				candidates.append(cell)
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temp := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = temp
	var wall_target := int(candidates.size() * (0.18 + preset * 0.04))
	var walls := 0
	for cell in candidates:
		if walls >= wall_target:
			break
		grid[cell.y][cell.x] = "#"
		if _reachable(grid, spawn) == _floor_count(grid):
			walls += 1
		else:
			grid[cell.y][cell.x] = "."
	var witness: Array[Vector2i] = []
	var visited: Dictionary = {}
	_build_witness(grid, spawn, visited, witness)
	if visited.size() != _floor_count(grid):
		return {}
	var rows: Array[String] = []
	for row in grid:
		rows.append("".join(PackedStringArray(row)))
	if not verify(rows, spawn, witness):
		return _fallback(seed, preset, size, spawn)
	var seconds := maxi(25, ceili(float(witness.size()) * STEP_SECONDS * 2.0 + 5.0))
	return {"rows": rows, "spawn": spawn, "time": float(seconds), "witness": witness, "seed": seed, "preset": preset, "version": VERSION}


static func _fallback(seed: int, preset: int, size: Vector2i, spawn: Vector2i) -> Dictionary:
	var grid: Array[Array] = []
	for y in size.y:
		var row: Array = []
		for x in size.x:
			row.append("#" if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1 else ".")
		grid.append(row)
	var witness: Array[Vector2i] = []
	var visited: Dictionary = {}
	_build_witness(grid, spawn, visited, witness)
	var rows: Array[String] = []
	for row in grid:
		rows.append("".join(PackedStringArray(row)))
	if not verify(rows, spawn, witness):
		return {}
	var seconds := maxi(25, ceili(float(witness.size()) * STEP_SECONDS * 2.0 + 5.0))
	return {"rows": rows, "spawn": spawn, "time": float(seconds), "witness": witness, "seed": seed, "preset": preset, "version": VERSION}


static func verify(rows: Array[String], spawn: Vector2i, witness: Array[Vector2i]) -> bool:
	if rows.is_empty() or spawn.x < 0 or spawn.y < 0 or spawn.y >= rows.size() or spawn.x >= rows[0].length():
		return false
	var position := Vector2(spawn) + Vector2(0.5, 0.5)
	if not Rules.can_occupy(rows, position):
		return false
	var clean: Dictionary = {}
	Rules.paint_overlaps(rows, position, clean)
	for direction in witness:
		if not DIRECTIONS.has(direction):
			return false
		var traveled := 0.0
		while traveled < 0.99999:
			var step_size := minf(1.0 - traveled, Rules.MAX_SWEEP)
			var next := position + Vector2(direction) * step_size
			if not Rules.can_occupy(rows, next):
				return false
			position = next
			Rules.paint_overlaps(rows, position, clean)
			traveled += step_size
	var floor_total := 0
	for row in rows:
		for cell in row:
			if cell == ".":
				floor_total += 1
	return rows[spawn.y][spawn.x] == "." and clean.size() == floor_total


static func _floor_count(grid: Array[Array]) -> int:
	var total := 0
	for row in grid:
		for cell in row:
			if cell == ".":
				total += 1
	return total


static func _reachable(grid: Array[Array], spawn: Vector2i) -> int:
	var queue: Array[Vector2i] = [spawn]
	var seen: Dictionary = {spawn: true}
	var index := 0
	while index < queue.size():
		var current := queue[index]
		index += 1
		for direction in DIRECTIONS:
			var next: Vector2i = current + direction
			if next.y < 0 or next.y >= grid.size() or next.x < 0 or next.x >= grid[next.y].size():
				continue
			if grid[next.y][next.x] != "." or seen.has(next):
				continue
			seen[next] = true
			queue.append(next)
	return seen.size()


static func _build_witness(grid: Array[Array], cell: Vector2i, visited: Dictionary, route: Array[Vector2i]) -> void:
	visited[cell] = true
	for direction in DIRECTIONS:
		var next: Vector2i = cell + direction
		if next.y < 0 or next.y >= grid.size() or next.x < 0 or next.x >= grid[next.y].size():
			continue
		if grid[next.y][next.x] != "." or visited.has(next):
			continue
		route.append(direction)
		_build_witness(grid, next, visited, route)
		route.append(-direction)
