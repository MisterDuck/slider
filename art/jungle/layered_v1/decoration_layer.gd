extends RefCounted
## Purely visual deterministic placement. Never reads or consumes gameplay RNG.
const ATLAS: Texture2D = preload("res://art/jungle/layered_v1/decorations.png")
const VINE_ATLAS: Texture2D = preload("res://art/jungle/layered_v1/vine_runs.png")
const FLOWER_KINDS: Array[int] = [0, 1, 2, 11, 12]
const FLOOR_KINDS: Array[int] = [0, 1, 2, 3, 8, 9, 10, 11, 12, 13]
const FLOWER_PERCENT := 32
const LITTER_PERCENT := 10
const PEBBLE_PERCENT := 26
const CLOVER_PERCENT := 10
const LONG_VINE_PERCENT := 85
const PATCH_SIZE := 64
const STAMP_SIZE := 16
const PATCH_OFFSETS: Array[Vector2i] = [Vector2i(-20, -11), Vector2i(-6, 5), Vector2i(9, -13), Vector2i(20, 9), Vector2i(-11, 22)]
const ROCK_PERCENT := 24
const VINE_PERCENT := 30
var atlas_image: Image
var sprites: Dictionary = {}
var vine_image: Image
var vine_sprites: Dictionary = {}


static func roll(cell: Vector2i, art_seed: int, salt: int, limit: int) -> int:
	# The seed and world cell are sufficient to reconstruct placement.
	# All arithmetic remains integer, independent of camera and frame order.
	var value: int = cell.x * 73856093 ^ cell.y * 19349663 ^ art_seed * 83492791 ^ salt * 2654435761
	# Bound the mixed value before multiplying to avoid signed 64-bit overflow.
	value = ((value ^ (value >> 13)) & 0x7fffffff) * 1274126177
	value = value ^ (value >> 16)
	return posmod(value, limit)


static func floor_kind(cell: Vector2i, art_seed: int) -> int:
	var chance: int = roll(cell, art_seed, 11, 100)
	if chance < FLOWER_PERCENT:
		return FLOWER_KINDS[roll(cell, art_seed, 12, FLOWER_KINDS.size())]
	chance -= FLOWER_PERCENT
	if chance < LITTER_PERCENT:
		return 3
	chance -= LITTER_PERCENT
	if chance < PEBBLE_PERCENT:
		return 8 + roll(cell, art_seed, 13, 3)
	chance -= PEBBLE_PERCENT
	if chance < CLOVER_PERCENT:
		return 13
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
		var length: int = mini(remaining, 2 + roll(anchor, art_seed, 41 + int(vertical), 3))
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


static func floor_stamps(cell: Vector2i, art_seed: int) -> Array[Dictionary]:
	# Shared 64px world patches, not one motif per tile. Each anchor
	# generates the same cluster regardless of requested tile or camera.
	var result: Array[Dictionary] = []
	var tile := Rect2i(cell * 32, Vector2i(32, 32))
	var region := Vector2i(floori(float(tile.position.x) / PATCH_SIZE), floori(float(tile.position.y) / PATCH_SIZE))
	for by in range(region.y - 1, region.y + 2):
		for bx in range(region.x - 1, region.x + 2):
			var anchor := Vector2i(bx, by)
			var kind: int = floor_kind(anchor, art_seed)
			if kind < 0:
				continue
			var center := anchor * PATCH_SIZE + Vector2i(32, 32)
			center += Vector2i(roll(anchor, art_seed, 51, 21) - 10, roll(anchor, art_seed, 52, 21) - 10)
			var count: int = 3 + roll(anchor, art_seed, 53, 3)
			for i in range(count):
				var offset: Vector2i = PATCH_OFFSETS[i]
				offset += Vector2i(roll(anchor, art_seed, 61 + i, 11) - 5, roll(anchor, art_seed, 71 + i, 11) - 5)
				# Similar motifs cluster, with occasional mixed flat details.
				var stamp_kind: int = kind
				if i > 0 and roll(anchor, art_seed, 81 + i, 100) < 25:
					stamp_kind = FLOOR_KINDS[roll(anchor, art_seed, 91 + i, FLOOR_KINDS.size())]
				var rect := Rect2i(center + offset - Vector2i(8, 8), Vector2i(STAMP_SIZE, STAMP_SIZE))
				if rect.intersects(tile):
					result.append({"kind": stamp_kind, "rect": rect, "anchor": anchor, "index": i})
	return result


func stamp_floor_cluster(target: Image, cell: Vector2i, stamps: Array[Dictionary]) -> void:
	# Intersect a continuous world-space stamp with the requested tile.
	# Neighbor tiles sample the identical source pixels, not new motifs.
	var tile := Rect2i(cell * 32, Vector2i(32, 32))
	for stamp in stamps:
		var kind: int = int(stamp["kind"])
		if kind not in FLOOR_KINDS:
			continue
		var rect: Rect2i = stamp["rect"]
		var overlap := rect.intersection(tile)
		if not overlap.has_area():
			continue
		var src := Rect2i(Vector2i(8, 8) + overlap.position - rect.position, overlap.size)
		target.blend_rect(sprite(kind, true), src, overlap.position - tile.position)
