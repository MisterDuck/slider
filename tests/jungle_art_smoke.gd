extends SceneTree
## Run after Godot has imported the PNG. Tests artwork/adapter only.

const Art = preload("res://art/jungle/jungle_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var img := Art.ATLAS.get_image()
	if img == null or img.get_size() != Vector2i(128, 80):
		_fail("Jungle atlas must be 128x80 (8 columns, 5 rows, 16px cells).")
		return
	var transparent := 0
	var opaque_decoration := 0
	for y in range(80):
		for x in range(128):
			var pixel := img.get_pixel(x, y)
			if y < 64 and pixel.a < 0.99:
				_fail("Floor and wall states must be opaque.")
				return
			if y < 16 and (absf(pixel.r - pixel.g) > 0.004 or absf(pixel.g - pixel.b) > 0.004):
				_fail("Unrestored floor must be grayscale.")
				return
			if y < 16:
				var full := img.get_pixel(x, y + 16)
				var luma := 0.299 * full.r + 0.587 * full.g + 0.114 * full.b
				if absf(pixel.r - luma) > 0.006:
					_fail("Floor state pixels must be desaturated counterparts, not unrelated textures.")
					return
			if y >= 64:
				if pixel.a < 0.01:
					transparent += 1
				elif pixel.a > 0.99:
					opaque_decoration += 1
	if transparent == 0 or opaque_decoration == 0:
		_fail("Decoration row must include visible art and transparency.")
		return
	var cell := Vector2i(0, 0)
	var dest := Rect2(200, 132, 44, 44)
	var clipped := dest.intersection(Rect2(216, 132, 528, 528))
	var region := Art.source_rect(cell, 1, dest, clipped)
	if absf(region.position.x - 16.0 * 16.0 / 44.0) > 0.001 or absf(region.size.x - 16.0 * 28.0 / 44.0) > 0.001 or region.position.y != 16.0:
		_fail("Clipped draw must crop atlas UV proportionally, not stretch partial cells.")
		return
	for y in range(12):
		for x in range(34):
			var v := Art.variant(Vector2i(x, y))
			if v < 0 or v >= 8:
				_fail("Stable variant selection outside atlas.")
				return
	print("PASS: jungle atlas dimensions, palette pairs, alpha, stable variants and clipped UV geometry")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
