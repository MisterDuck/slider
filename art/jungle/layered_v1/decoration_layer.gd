extends RefCounted
## Purely visual deterministic placement. Never reads or consumes gameplay RNG.
const ATLAS: Texture2D = preload("res://art/jungle/layered_v1/decorations.png")
const VINE_ATLAS: Texture2D = preload("res://art/jungle/layered_v1/vine_runs.png")
const PATCH_ATLAS: Texture2D = preload("res://art/jungle/layered_v1/floor_patches.png")
const PATCH_SPACING := 80
const PATCH_SIZES: Array[Vector2i] = [Vector2i(64, 64), Vector2i(64, 64), Vector2i(96, 64), Vector2i(64, 96)]
const FLOWER_PERCENT := 25
const PEBBLE_PERCENT := 18
const CLOVER_PERCENT := 12
const LITTER_PERCENT := 5
const MIXED_PERCENT := 10
const LONG_VINE_PERCENT := 85
const ROCK_PERCENT := 24
const VINE_PERCENT := 30
var atlas_image: Image
var sprites: Dictionary = {}
var vine_image: Image
var vine_sprites: Dictionary = {}
var patch_atlas_image: Image
var patch_images: Dictionary = {}


static func roll(cell: Vector2i, art_seed: int, salt: int, limit: int) -> int:
	# The seed and world cell are sufficient to reconstruct placement.
	# All arithmetic remains integer, independent of camera and frame order.
	var value: int = cell.x * 73856093 ^ cell.y * 19349663 ^ art_seed * 83492791 ^ salt * 2654435761
	# Bound the mixed value before multiplying to avoid signed 64-bit overflow.
	value = ((value ^ (value >> 13)) & 0x7fffffff) * 1274126177
	value = value ^ (value >> 16)
	return posmod(value, limit)


static func floor_patch_kind(anchor: Vector2i, art_seed: int) -> int:
	var chance: int = roll(anchor, art_seed, 101, 100)
	if chance < FLOWER_PERCENT:
		return 0
	chance -= FLOWER_PERCENT
	if chance < PEBBLE_PERCENT:
		return 1
	chance -= PEBBLE_PERCENT
	if chance < CLOVER_PERCENT:
		return 2
	chance -= CLOVER_PERCENT
	if chance < LITTER_PERCENT:
		return 3
	chance -= LITTER_PERCENT
	if chance < MIXED_PERCENT:
		return 4
	return -1


static func wall_kind(rows: Array[String], cell: Vector2i, art_seed: int) -> int:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return -1
	if rows[cell.y][cell.x] != "#":
		return -1
	var boundary: bool = cell.y == 0 or cell.y == rows.size() - 1 or cell.x == 0 or cell.x == rows[cell.y].length() - 1
	if not boundary and roll(cell, art_seed, 21, 100) < ROCK_PERCENT:
		return 4 + roll(cell, art_seed, 22, 2)
	if roll(cell, art_seed, 23, 100) < VINE_PERCENT:
		return 6 + roll(cell, art_seed, 24, 2)
	return -1


static func _is_wall(rows: Array[String], cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < rows.size() and cell.x >= 0 and cell.x < rows[cell.y].length() and rows[cell.y][cell.x] == "#"


static func _horizontal(rows: Array[String], cell: Vector2i) -> bool:
	return _is_wall(rows, cell + Vector2i.LEFT) or _is_wall(rows, cell + Vector2i.RIGHT)


static func _run_eligible(rows: Array[String], cell: Vector2i, vertical: bool) -> bool:
	if not _is_wall(rows, cell):
		return false
	# Horizontal runs own junctions. Vertical runs never compete with them.
	return not _horizontal(rows, cell) if vertical else true


static func vine_segment(rows: Array[String], cell: Vector2i, art_seed: int) -> Vector4i:
	# (length, segment index, variant, vertical flag). Zero means no run.
	# Partition maximal wall runs from their world-space start, not the
	# visible viewport. Every segment of a vine therefore shares one seed,
	# panel and orientation, regardless of traversal/cache order.
	if not _is_wall(rows, cell):
		return Vector4i.ZERO
	var vertical: bool = not _horizontal(rows, cell)
	var axis: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
	var start: Vector2i = cell
	while _run_eligible(rows, start - axis, vertical):
		start -= axis
	var total: int = 1
	while _run_eligible(rows, start + axis * total, vertical):
		total += 1
	if total < 2:
		return Vector4i.ZERO
	var index: int = cell.y - start.y if vertical else cell.x - start.x
	var offset: int = 0
	while total - offset >= 2:
		var remaining: int = total - offset
		var anchor: Vector2i = start + axis * offset
		var weight: int = roll(anchor, art_seed, 41 + int(vertical), 100)
		var preferred: int = 2 if weight < 20 else (3 if weight < 55 else 4)
		var length: int = mini(remaining, preferred)
		# Never strand a singleton at the end of a long eligible run.
		if remaining - length == 1:
			length += 1 if length < 4 else -1
		if index < offset + length:
			if roll(anchor, art_seed, 43 + int(vertical), 100) >= LONG_VINE_PERCENT:
				return Vector4i.ZERO
			return Vector4i(length, index - offset, roll(anchor, art_seed, 45, 2), int(vertical))
		offset += length
	return Vector4i.ZERO


func vine_sprite(segment: Vector4i, live: bool) -> Image:
	# Slice the same continuous panel for each cell, rotating each slice
	# clockwise for vertical chains. Adjacent edges share exact artwork.
	var key := Vector4i(segment.x, segment.y, segment.z * 2 + int(live), segment.w)
	if vine_sprites.has(key):
		return vine_sprites[key]
	if vine_image == null:
		vine_image = VINE_ATLAS.get_image()
		vine_image.convert(Image.FORMAT_RGBA8)
	var row: int = ((segment.x - 2) * 2 + segment.z) * 64 + (32 if live else 0)
	var img: Image = vine_image.get_region(Rect2i(segment.y * 32, row, 32, 32))
	if segment.w == 1:
		var rotated := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				rotated.set_pixel(31 - y, x, img.get_pixel(x, y))
		img = rotated
	vine_sprites[key] = img
	return img


func sprite(kind: int, live: bool) -> Image:
	var key: int = kind * 2 + int(live)
	if sprites.has(key):
		return sprites[key]
	if atlas_image == null:
		atlas_image = ATLAS.get_image()
		atlas_image.convert(Image.FORMAT_RGBA8)
	var img: Image = atlas_image.get_region(Rect2i(kind * 32, 32 if live else 0, 32, 32))
	sprites[key] = img
	return img


static func floor_patches(cell: Vector2i, art_seed: int) -> Array[Dictionary]:
	# Each world anchor owns a complete irregular patch image. Neighbors
	# intersect the same rectangle, never generate their own decorations.
	var result: Array[Dictionary] = []
	var tile := Rect2i(cell * 32, Vector2i(32, 32))
	var region := Vector2i(floori(float(tile.position.x) / PATCH_SPACING), floori(float(tile.position.y) / PATCH_SPACING))
	for by in range(region.y - 1, region.y + 2):
		for bx in range(region.x - 1, region.x + 2):
			var anchor := Vector2i(bx, by)
			var kind: int = floor_patch_kind(anchor, art_seed)
			if kind < 0:
				continue
			var shape_roll: int = roll(anchor, art_seed, 102, 100)
			var variant: int = 0 if shape_roll < 30 else (1 if shape_roll < 60 else (2 if shape_roll < 80 else 3))
			var size: Vector2i = PATCH_SIZES[variant]
			var center: Vector2i = anchor * PATCH_SPACING + Vector2i(40, 40)
			center += Vector2i(roll(anchor, art_seed, 103, 21) - 10, roll(anchor, art_seed, 104, 21) - 10)
			var half := Vector2i(size.x >> 1, size.y >> 1)
			var rect := Rect2i(center - half, size)
			if rect.intersects(tile):
				result.append({"kind": kind, "variant": variant, "rect": rect, "anchor": anchor})
	return result


func floor_patch_image(kind: int, variant: int) -> Image:
	# Twenty immutable source images, shared by every world anchor.
	var key: int = kind * 4 + variant
	if patch_images.has(key):
		return patch_images[key]
	if patch_atlas_image == null:
		patch_atlas_image = PATCH_ATLAS.get_image()
		patch_atlas_image.convert(Image.FORMAT_RGBA8)
	var img: Image = patch_atlas_image.get_region(Rect2i(Vector2i(kind * 96, variant * 96), PATCH_SIZES[variant]))
	patch_images[key] = img
	return img


func stamp_floor_patches(target: Image, cell: Vector2i, patches: Array[Dictionary]) -> void:
	var tile := Rect2i(cell * 32, Vector2i(32, 32))
	for patch in patches:
		var kind: int = int(patch["kind"])
		var variant: int = int(patch["variant"])
		var rect: Rect2i = patch["rect"]
		var overlap := rect.intersection(tile)
		if not overlap.has_area():
			continue
		var src := Rect2i(overlap.position - rect.position, overlap.size)
		target.blend_rect(floor_patch_image(kind, variant), src, overlap.position - tile.position)
