extends RefCounted
## Purely visual deterministic placement. Never reads or consumes gameplay RNG.
const ATLAS: Texture2D = preload("res://art/jungle/layered_v1/decorations.png")
const FLOWER_PERCENT := 20
const LITTER_PERCENT := 8
const ROCK_PERCENT := 24
const VINE_PERCENT := 30
var atlas_image: Image
var sprites: Dictionary = {}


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
		return roll(cell, art_seed, 12, 3)
	if chance < FLOWER_PERCENT + LITTER_PERCENT:
		return 3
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


func stamp_floor(target: Image, cell: Vector2i, art_seed: int, kind: int) -> void:
	# Floor motifs occupy only the middle 12×12 of the sprite. Shifting
	# by up to four pixels stays inside the cell, and avoids all corner
	# bleed patches. No raised rock/vine art can enter this method.
	if kind < 0 or kind > 3:
		return
	var img: Image = sprite(kind, true)
	var offset := Vector2i(roll(cell, art_seed, 31, 9) - 4, roll(cell, art_seed, 32, 9) - 4)
	# Crop transparent exterior before blend so the shifted rectangle
	# is guaranteed to fit the 32px destination.
	var src := Rect2i(8, 8, 16, 16)
	target.blend_rect(img, src, src.position + offset)
