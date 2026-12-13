extends RefCounted
## Gameplay geometry is shared by the player and generated-level verifier.

const PLAYER_RADIUS := 0.34
const PAINT_THRESHOLD := 0.60
const MAX_SWEEP := 0.08


static func can_occupy(rows: Array[String], position: Vector2) -> bool:
	for y in range(floori(position.y - PLAYER_RADIUS), floori(position.y + PLAYER_RADIUS) + 1):
		for x in range(floori(position.x - PLAYER_RADIUS), floori(position.x + PLAYER_RADIUS) + 1):
			if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length() or rows[y][x] == "#":
				return false
	return true


static func is_required(rows: Array[String], cell: Vector2i, terrain: Dictionary = {}) -> bool:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return false
	if rows[cell.y][cell.x] != ".":
		return false
	var tile: Dictionary = terrain.get(cell, {})
	return tile.get("kind", "") not in ["slippery", "teleport", "trap", "gap"]


static func paint_overlaps(rows: Array[String], position: Vector2, clean_cells: Dictionary, terrain: Dictionary = {}) -> int:
	var painted := 0
	var area := pow(2.0 * PLAYER_RADIUS, 2.0)
	for y in range(floori(position.y - PLAYER_RADIUS), floori(position.y + PLAYER_RADIUS) + 1):
		for x in range(floori(position.x - PLAYER_RADIUS), floori(position.x + PLAYER_RADIUS) + 1):
			if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
				continue
			var cell := Vector2i(x, y)
			if not is_required(rows, cell, terrain) or clean_cells.has(cell):
				continue
			var width := maxf(0.0, minf(position.x + PLAYER_RADIUS, x + 1.0) - maxf(position.x - PLAYER_RADIUS, float(x)))
			var height := maxf(0.0, minf(position.y + PLAYER_RADIUS, y + 1.0) - maxf(position.y - PLAYER_RADIUS, float(y)))
			if width * height / area >= PAINT_THRESHOLD:
				clean_cells[cell] = true
				painted += 1
	return painted
