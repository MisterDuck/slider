extends SceneTree
const Polish = preload("res://art/jungle/v4/jungle_polish.gd")
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Polish.BACKDROP.get_size() != Vector2(256, 128) or Polish.BOUNDARIES.get_size() != Vector2(512, 128):
		_fail("Unexpected jungle polish atlas dimensions.")
		return
	for texture in [Polish.BACKDROP, Polish.BOUNDARIES]:
		var img: Image = texture.get_image()
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				if img.get_pixel(x, y).a < 0.99:
					_fail("Backdrop and boundaries must be opaque.")
					return
	for glyph in Polish.GLYPHS.values():
		if glyph.size() != 7:
			_fail("Pixel glyph must have seven rows.")
			return
		for row in glyph:
			if row.length() != 5:
				_fail("Pixel glyph must have five columns.")
				return
	for label in ["LEVEL", "GENERATED", "SEED 4294967295", "01 / 03", "TIME", "2:08", "LIVES", "X 9", "TILES LEFT", "169"]:
		for i in range(label.length()):
			if not Polish.GLYPHS.has(label[i]):
				_fail("Missing glyph: " + label[i])
				return
	if Polish.pixel_text_width("TILES LEFT", 2) != 118 or Polish.pixel_text_width("", 2) != 0:
		_fail("Unexpected bitmap text width.")
		return
	var rows: Array[String] = ["########", "#..#...#", "#......#", "#......#", "########"]
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var cell := Vector2i(x, y)
			if V3.is_boundary(rows, cell):
				var origin := V3.source_origin(rows, cell)
				if origin.x < 0 or origin.x + 32 > 512 or origin.y < 0 or origin.y + 64 > 128:
					_fail("Boundary color pair outside v4 atlas.")
					return
	var game = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	if not game.USE_JUNGLE_V4 or game.CELL != 64 or game.VIEW_CELLS != 12:
		_fail("Polish must preserve board geometry.")
		return
	game.phase = game.Phase.PLAYING
	game._update_hud()
	if game.hud.visible:
		_fail("Split HUD must remain active.")
		return
	print("PASS: v4 texture dimensions, opacity, boundary UV ranges, HUD glyph coverage and board geometry")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
