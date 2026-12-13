extends SceneTree
const Art = preload("res://art/jungle/v2/jungle_renderer.gd")
const Candidate = preload("res://art/jungle/v2/chameleon_candidate_e.png")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var img := Art.ATLAS.get_image()
	var panels := Art.PAIRS.get_image()
	if img == null or img.get_size() != Vector2i(256, 256):
		_fail("Expected 8x8 atlas with 32px cells.")
		return
	if panels == null or panels.get_size() != Vector2i(256, 64):
		_fail("Expected 4 paired 64x32 canopy panels in two states.")
		return
	if Candidate.get_size() != Vector2(32, 32):
		_fail("Candidate canvas must be 32x32.")
		return
	var alpha_pixels := 0
	var visible_pixels := 0
	for y in range(192):
		for x in range(256):
			var pixel := img.get_pixel(x, y)
			if y < 128 and pixel.a < 0.99:
				_fail("Floor and wall bases must be opaque.")
				return
			if y < 32:
				var full := img.get_pixel(x, y + 32)
				var luma := 0.299 * full.r + 0.587 * full.g + 0.114 * full.b
				if absf(pixel.r - pixel.g) > 0.004 or absf(pixel.g - pixel.b) > 0.004 or absf(pixel.r - luma) > 0.006:
					_fail("Floor pairs must be matched grayscale and color.")
					return
			if y >= 128 and y < 160:
				if absf(pixel.a - img.get_pixel(x, y + 32).a) > 0.004:
					_fail("Canopy alpha must match across muted/full states.")
					return
				if pixel.a < 0.01:
					alpha_pixels += 1
				elif pixel.a > 0.99:
					visible_pixels += 1
	if alpha_pixels == 0 or visible_pixels == 0:
		_fail("Canopy layer must contain both transparent and visible pixels.")
		return
	for y in range(32):
		for x in range(256):
			if absf(panels.get_pixel(x, y).a - panels.get_pixel(x, y + 32).a) > 0.004:
				_fail("Paired canopy alpha must match.")
				return
	var rows: Array[String] = ["####.#", "#..###"]
	if Art.paired_start(rows, Vector2i(1, 0)) != 0 or Art.paired_start(rows, Vector2i(3, 0)) != 2 or Art.paired_start(rows, Vector2i(5, 0)) != -1 or Art.paired_start(rows, Vector2i(3, 1)) != -1 or Art.paired_start(rows, Vector2i(5, 1)) != 4:
		_fail("Paired foliage must only occupy adjacent blocked cells.")
		return
	var dest := Rect2(104, 96, 64, 64)
	var clipped := dest.intersection(Rect2(128, 96, 768, 768))
	var region := Art.source_rect(Vector2(64, 32), dest, clipped)
	if region != Rect2(76, 32, 20, 32):
		_fail("Viewport clipping must preserve source pixel geometry.")
		return
	var game = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	if game.CELL != 64 or game.VIEW_CELLS != 12 or game.VIEW_ORIGIN != Vector2(128, 96):
		_fail("Visual geometry changed unexpectedly.")
		return
	if game.player_visual.sprite_frames == null:
		_fail("Existing animated player must remain usable.")
		return
	print("PASS: v2 atlas and canopy pairs, matched states, clipping, 64px board integration")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
