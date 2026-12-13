extends RefCounted
## Visual-only 32px obstacle and boundary art. Source geometry never changes.
const OBJECTS: Texture2D = preload("res://art/jungle/v3/objects.png")
const BOUNDARIES: Texture2D = preload("res://art/jungle/v3/boundaries.png")
const TILE_SIZE := 32


static func variant(cell: Vector2i, count: int) -> int:
	# Integer mixing avoids the short repeating pattern of the original atlas.
	var mixed := cell.x * 73856093 ^ cell.y * 19349663
	mixed = mixed ^ (mixed >> 13)
	return posmod(mixed, count)


static func is_boundary(rows: Array[String], cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return false
	return cell.y == 0 or cell.y == rows.size() - 1 or cell.x == 0 or cell.x == rows[cell.y].length() - 1


static func source_origin(rows: Array[String], cell: Vector2i) -> Vector2:
	if not is_boundary(rows, cell):
		return Vector2(variant(cell, 8) * TILE_SIZE, 0)
	var horizontal := cell.y == 0 or cell.y == rows.size() - 1
	var along := cell.x if horizontal else cell.y
	var start := along - posmod(along, 4)
	var anchor := Vector2i(start, cell.y) if horizontal else Vector2i(cell.x, start)
	var panel := variant(anchor, 4)
	var column := panel * 4 + posmod(along, 4)
	return Vector2(column * TILE_SIZE, 0 if horizontal else 64)


static func source_rect(origin: Vector2, destination: Rect2, clipped: Rect2) -> Rect2:
	return Rect2(origin + (clipped.position - destination.position) / destination.size * TILE_SIZE, clipped.size / destination.size * TILE_SIZE)


static func draw_wall(canvas: CanvasItem, rows: Array[String], cell: Vector2i, destination: Rect2, viewport: Rect2, fade: float) -> void:
	# Caller invokes this only on existing blocked cells; no overlay reaches floor.
	var clipped := destination.intersection(viewport)
	if not clipped.has_area():
		return
	var texture := BOUNDARIES if is_boundary(rows, cell) else OBJECTS
	var origin := source_origin(rows, cell)
	var amount := clampf(fade, 0.0, 1.0)
	if amount < 1.0:
		canvas.draw_texture_rect_region(texture, clipped, source_rect(origin, destination, clipped), Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(texture, clipped, source_rect(origin + Vector2(0, TILE_SIZE), destination, clipped), Color(1, 1, 1, amount), false, true)
