extends RefCounted
## Visual-only adapter for the existing scrolling graybox.
## No tile IDs, collision, objective counts, timers or randomness are changed.

const ATLAS: Texture2D = preload("res://art/jungle/jungle_tiles.png")
const TILE_SIZE := 16
const VARIANTS := 8

static func variant(cell: Vector2i) -> int:
	# Coordinate-based, stable through scrolling, restoration, retry and seeding.
	return posmod(cell.x * 17 + cell.y * 23 + cell.x * cell.y * 7, VARIANTS)


static func source_rect(cell: Vector2i, row: int, destination: Rect2, clipped: Rect2) -> Rect2:
	var tile_origin := Vector2(variant(cell) * TILE_SIZE, row * TILE_SIZE)
	var offset := (clipped.position - destination.position) / destination.size
	var fraction := clipped.size / destination.size
	return Rect2(tile_origin + offset * TILE_SIZE, fraction * TILE_SIZE)


static func draw_cell(canvas: CanvasItem, cell: Vector2i, destination: Rect2, viewport: Rect2, is_wall: bool, fade: float) -> void:
	var clipped := destination.intersection(viewport)
	if not clipped.has_area():
		return
	var base_row := 2 if is_wall else 0
	var color_row := base_row + 1
	var amount := clampf(fade, 0.0, 1.0)
	# Draw matched base and full-color textures; alpha blending interpolates
	# each pixel without replacing the material, changing collision or adding particles.
	if amount < 1.0:
		canvas.draw_texture_rect_region(ATLAS, clipped, source_rect(cell, base_row, destination, clipped), Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(ATLAS, clipped, source_rect(cell, color_row, destination, clipped), Color(1.0, 1.0, 1.0, amount), false, true)
