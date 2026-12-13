extends RefCounted
## Native art crossing cell boundaries, without altering tile identity or collision.
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const LivingFloor = preload("res://art/jungle/living_floor/living_renderer.gd")
const USE_LIVING_FLOOR := true # false restores v6 floor; other art is unchanged
const USE_MATCHED_PALETTE := true # false compares original v5 floor and corner joins
const FLOOR_V5: Texture2D = preload("res://art/jungle/floor_v5/floor.png")
const FLOOR: Texture2D = preload("res://art/jungle/palette_v6/floor.png")
const PANELS_V5: Texture2D = preload("res://art/jungle/floor_v5/floor_panels.png")
const PANELS: Texture2D = preload("res://art/jungle/palette_v6/floor_panels.png")
const BLOCKERS: Texture2D = preload("res://art/jungle/floor_v5/blocker_pairs.png")
const EDGES_V5: Texture2D = preload("res://art/jungle/floor_v5/edge_overlays.png")
const EDGES: Texture2D = preload("res://art/jungle/palette_v6/edge_overlays.png")
const CORNERS: Texture2D = preload("res://art/jungle/palette_v6/corners.png")
const DIRS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]


static func tile_at(rows: Array[String], cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return ""
	return rows[cell.y][cell.x]


static func interior_wall(rows: Array[String], cell: Vector2i) -> bool:
	return tile_at(rows, cell) == "#" and not V3.is_boundary(rows, cell)


static func floor_anchor(rows: Array[String], cell: Vector2i) -> Vector2i:
	var anchor := cell - Vector2i(posmod(cell.x, 2), posmod(cell.y, 2))
	if V3.variant(anchor, 3) == 0:
		return Vector2i(-1, -1)
	for y in range(2):
		for x in range(2):
			if tile_at(rows, anchor + Vector2i(x, y)) != ".":
				return Vector2i(-1, -1)
	return anchor


static func horizontal_start(rows: Array[String], cell: Vector2i) -> int:
	var start := cell.x - posmod(cell.x, 2)
	if interior_wall(rows, Vector2i(start, cell.y)) and interior_wall(rows, Vector2i(start + 1, cell.y)):
		return start
	return -1


static func vertical_start(rows: Array[String], cell: Vector2i) -> int:
	var start := cell.y - posmod(cell.y, 2)
	var top := Vector2i(cell.x, start)
	var bottom := top + Vector2i.DOWN
	# Horizontal pairs take priority, preventing inconsistent or overlapping art.
	if interior_wall(rows, top) and interior_wall(rows, bottom) and horizontal_start(rows, top) < 0 and horizontal_start(rows, bottom) < 0:
		return start
	return -1


static func draw_state_pair(canvas: CanvasItem, texture: Texture2D, dest: Rect2, viewport: Rect2, origin: Vector2, color_offset: Vector2, fade: float) -> void:
	var clipped := dest.intersection(viewport)
	if not clipped.has_area():
		return
	var src := V3.source_rect(origin, dest, clipped)
	var amount := clampf(fade, 0.0, 1.0)
	if amount < 1.0:
		canvas.draw_texture_rect_region(texture, clipped, src, Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(texture, clipped, Rect2(src.position + color_offset, src.size), Color(1, 1, 1, amount), false, true)


static func draw_floor(canvas: CanvasItem, rows: Array[String], cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	if USE_LIVING_FLOOR:
		LivingFloor.draw_floor(canvas, cell, dest, viewport, fade)
		return
	var anchor := floor_anchor(rows, cell)
	if anchor.x >= 0:
		var local := cell - anchor
		var origin := Vector2(V3.variant(anchor, 4) * 64 + local.x * 32, local.y * 32)
		# Every cell samples only its own 32px part of a shared 64px image.
		draw_state_pair(canvas, PANELS if USE_MATCHED_PALETTE else PANELS_V5, dest, viewport, origin, Vector2(0, 64), fade)
	else:
		var origin := Vector2(V3.variant(cell, 16) * 32, 0)
		draw_state_pair(canvas, FLOOR if USE_MATCHED_PALETTE else FLOOR_V5, dest, viewport, origin, Vector2(0, 32), fade)


static func draw_blocker(canvas: CanvasItem, rows: Array[String], cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	var h := horizontal_start(rows, cell)
	if h >= 0:
		var index := V3.variant(Vector2i(h, cell.y), 4)
		draw_state_pair(canvas, BLOCKERS, dest, viewport, Vector2((index * 2 + cell.x - h) * 32, 0), Vector2(0, 32), fade)
		return
	var v := vertical_start(rows, cell)
	if v >= 0:
		var index := V3.variant(Vector2i(cell.x, v), 4)
		draw_state_pair(canvas, BLOCKERS, dest, viewport, Vector2((index * 2 + cell.y - v) * 32, 64), Vector2(0, 32), fade)
		return
	V3.draw_wall(canvas, rows, cell, dest, viewport, fade)


static func edge_variant(rows: Array[String], wall: Vector2i, direction: int) -> int:
	if tile_at(rows, wall) != "#" or tile_at(rows, wall + DIRS[direction]) != ".":
		return -1
	if V3.variant(wall + Vector2i(direction * 17, 0), 3) == 0:
		return -1
	return V3.variant(wall + Vector2i(0, direction * 7), 2)


static func draw_edges(canvas: CanvasItem, rows: Array[String], cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	var kind := tile_at(rows, cell)
	if kind != "#" and kind != ".":
		return
	var is_wall := kind == "#"
	for d in range(DIRS.size()):
		var wall := cell if is_wall else cell - DIRS[d]
		var variant := edge_variant(rows, wall, d)
		if variant < 0:
			continue
		var origin := Vector2((d * 2 + variant) * 32, 0 if is_wall else 64)
		# Transparent wall/floor continuation. Floor portion follows only that
		# cell's own gray-to-green fade; wall portion follows scenery fade.
		draw_state_pair(canvas, EDGES if USE_MATCHED_PALETTE else EDGES_V5, dest, viewport, origin, Vector2(0, 32), fade)


static func corner_index(rows: Array[String], cell: Vector2i) -> int:
	# Actual world corners only. A viewport edge must never select a corner.
	if tile_at(rows, cell) != "#" or rows.size() < 2 or rows[cell.y].length() < 2:
		return -1
	var top := cell.y == 0
	var bottom := cell.y == rows.size() - 1
	var left := cell.x == 0
	var right := cell.x == rows[cell.y].length() - 1
	if not (top or bottom) or not (left or right):
		return -1
	return (2 if bottom else 0) + (1 if right else 0)


static func draw_corner(canvas: CanvasItem, rows: Array[String], cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> bool:
	if not USE_MATCHED_PALETTE:
		return false
	var index := corner_index(rows, cell)
	if index < 0:
		return false
	draw_state_pair(canvas, CORNERS, dest, viewport, Vector2(index * 32, 0), Vector2(0, 32), fade)
	return true
