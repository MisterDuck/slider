extends RefCounted
## Jungle v2 — native 32px art. Presentation only; the board remains tile-based.
const ATLAS: Texture2D = preload("res://art/jungle/v2/terrain.png")
const PAIRS: Texture2D = preload("res://art/jungle/v2/canopy_pairs.png")
const TILE_SIZE := 32
const VARIANTS := 8

static func variant(cell: Vector2i) -> int:
	return posmod(cell.x * 17 + cell.y * 23 + cell.x * cell.y * 7, VARIANTS)


static func source_rect(origin: Vector2, destination: Rect2, clipped: Rect2) -> Rect2:
	var offset := (clipped.position - destination.position) / destination.size
	var fraction := clipped.size / destination.size
	return Rect2(origin + offset * TILE_SIZE, fraction * TILE_SIZE)


static func _draw_pair(canvas: CanvasItem, atlas: Texture2D, destination: Rect2, viewport: Rect2, muted_origin: Vector2, color_origin: Vector2, fade: float) -> void:
	var clipped := destination.intersection(viewport)
	if not clipped.has_area():
		return
	var amount := clampf(fade, 0.0, 1.0)
	if amount < 1.0:
		canvas.draw_texture_rect_region(atlas, clipped, source_rect(muted_origin, destination, clipped), Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(atlas, clipped, source_rect(color_origin, destination, clipped), Color(1.0, 1.0, 1.0, amount), false, true)


static func draw_base(canvas: CanvasItem, cell: Vector2i, destination: Rect2, viewport: Rect2, is_wall: bool, fade: float) -> void:
	var row := 2 if is_wall else 0
	var origin := Vector2(variant(cell) * TILE_SIZE, row * TILE_SIZE)
	_draw_pair(canvas, ATLAS, destination, viewport, origin, origin + Vector2(0, TILE_SIZE), fade)


static func paired_start(rows: Array[String], cell: Vector2i) -> int:
	# Stable even/odd grouping in world coordinates, not the scrolling viewport.
	# A two-cell canopy may only be drawn where both cells are already walls.
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0:
		return -1
	var start := cell.x - posmod(cell.x, 2)
	var row: String = rows[cell.y]
	if start + 1 < row.length() and row[start] == "#" and row[start + 1] == "#":
		return start
	return -1


static func draw_canopy(canvas: CanvasItem, rows: Array[String], cell: Vector2i, destination: Rect2, viewport: Rect2, fade: float) -> void:
	var start := paired_start(rows, cell)
	if start >= 0:
		var index := posmod(variant(Vector2i(start, cell.y)), 4)
		var origin := Vector2(index * 2 * TILE_SIZE + (cell.x - start) * TILE_SIZE, 0)
		_draw_pair(canvas, PAIRS, destination, viewport, origin, origin + Vector2(0, TILE_SIZE), fade)
	else:
		var origin := Vector2(variant(cell) * TILE_SIZE, 4 * TILE_SIZE)
		_draw_pair(canvas, ATLAS, destination, viewport, origin, origin + Vector2(0, TILE_SIZE), fade)
