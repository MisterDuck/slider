extends RefCounted
## Living jungle floor: five cosmetic materials with independent dormant/live art.
## Only rendering reads this helper. No tile type or simulation state changes.
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const ATLAS: Texture2D = preload("res://art/jungle/living_floor/materials.png")
const MATERIAL_COUNT := 5
const PATCH_CELLS := 3
const TILE_PIXELS := 32
const STATE_OFFSET := Vector2(0, 192)


static func patch_for(cell: Vector2i) -> Vector2i:
	# Nearest jittered patch center produces irregular broad regions, not a
	# checkerboard of single-cell variants or rigid three-cell rectangles.
	var block := Vector2i(floori(float(cell.x) / PATCH_CELLS), floori(float(cell.y) / PATCH_CELLS))
	var best := block
	var best_distance := 1000000
	for y in range(-1, 2):
		for x in range(-1, 2):
			var candidate := block + Vector2i(x, y)
			var center := candidate * PATCH_CELLS + Vector2i(
				V3.variant(candidate + Vector2i(19, 7), 3),
				V3.variant(candidate + Vector2i(7, 31), 3))
			var delta := cell - center
			var distance := delta.length_squared()
			if distance < best_distance:
				best_distance = distance
				best = candidate
	return best


static func material_for_patch(patch: Vector2i) -> int:
	# Distribute the five families across nearby regions. Stable through retries.
	return posmod(patch.x + 2 * patch.y, MATERIAL_COUNT)


static func source_origin(cell: Vector2i) -> Vector2:
	var patch := patch_for(cell)
	var material := material_for_patch(patch)
	var variant := V3.variant(patch, 2)
	# World-aligned 3x3 detail; neighboring cells in a patch use adjoining
	# slices except at the repeating atlas boundary.
	var local := Vector2i(posmod(cell.x, PATCH_CELLS), posmod(cell.y, PATCH_CELLS))
	return Vector2(material * 96 + local.x * TILE_PIXELS, variant * 96 + local.y * TILE_PIXELS)


static func draw_floor(canvas: CanvasItem, cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	var clipped := dest.intersection(viewport)
	if not clipped.has_area():
		return
	var src := V3.source_rect(source_origin(cell), dest, clipped)
	var amount := clampf(fade, 0.0, 1.0)
	if amount < 1.0:
		canvas.draw_texture_rect_region(ATLAS, clipped, src, Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(ATLAS, clipped, Rect2(src.position + STATE_OFFSET, src.size), Color(1, 1, 1, amount), false, true)
