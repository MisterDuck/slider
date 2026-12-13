extends SceneTree
const Art = preload("res://art/jungle/floor_v5/connected_renderer.gd")
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Art.FLOOR.get_size() != Vector2(512, 64) or Art.PANELS.get_size() != Vector2(256, 128) or Art.BLOCKERS.get_size() != Vector2(256, 128) or Art.EDGES.get_size() != Vector2(256, 128):
		_fail("Unexpected connected artwork dimensions.")
		return
	for tex in [Art.FLOOR, Art.PANELS]:
		var img: Image = tex.get_image()
		var half := img.get_height() >> 1
		for y in range(half):
			for x in range(img.get_width()):
				var gray := img.get_pixel(x, y)
				var full := img.get_pixel(x, y + half)
				var luma := full.r * 0.299 + full.g * 0.587 + full.b * 0.114
				if gray.a < 0.99 or full.a < 0.99 or absf(gray.r - gray.g) > 0.004 or absf(gray.r - gray.b) > 0.004 or absf(gray.r - luma) > 0.006:
					_fail("Floor pairs must be opaque, matched grayscale states.")
					return
	var edges := Art.EDGES.get_image()
	for direction in range(4):
		for v in range(2):
			for y in range(32):
				for x in range(32):
					var column := (direction * 2 + v) * 32 + x
					var a := edges.get_pixel(column, 64 + y)
					var b := edges.get_pixel(column, 96 + y)
					if absf(a.a - b.a) > 0.004:
						_fail("Edge overlay masks must match.")
						return
					var distance := y if direction == 0 else (31 - x if direction == 1 else (31 - y if direction == 2 else x))
					if distance >= 8 and b.a > 0.01:
						_fail("Decorative edge extends too far into walkable floor.")
						return
	var rows: Array[String] = ["########", "#......#", "#.##...#", "#..#...#", "#..#...#", "#......#", "########"]
	if Art.horizontal_start(rows, Vector2i(2, 2)) != 2 or Art.horizontal_start(rows, Vector2i(3, 2)) != 2 or Art.vertical_start(rows, Vector2i(3, 2)) >= 0:
		_fail("Blocker pairs must stay on existing walls and not overlap.")
		return
	if Art.floor_anchor(rows, Vector2i(2, 2)).x >= 0 or Art.edge_variant(rows, Vector2i(0, 0), 0) >= 0:
		_fail("Floor art must exclude walls; edges require adjacent floor.")
		return
	var game = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	if not game.USE_CONNECTED_JUNGLE or game.CELL != 64 or game.VIEW_CELLS != 12:
		_fail("Connected art must preserve the current board geometry.")
		return
	print("PASS: connected jungle assets, state pairs, edge masks, safe grouping and board geometry")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
