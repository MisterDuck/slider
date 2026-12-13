extends SceneTree
const Art = preload("res://art/jungle/v3/jungle_renderer.gd")
const Mascot = preload("res://art/jungle/v3/chameleon_frames.tres")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Art.OBJECTS.get_size() != Vector2(256, 64) or Art.BOUNDARIES.get_size() != Vector2(512, 128):
		_fail("Unexpected v3 texture dimensions.")
		return
	var rows: Array[String] = ["########", "#..#...#", "#......#", "########"]
	if Art.is_boundary(rows, Vector2i(3, 1)) or not Art.is_boundary(rows, Vector2i(0, 2)) or not Art.is_boundary(rows, Vector2i(3, 0)):
		_fail("Interior and boundary objects must be classified separately.")
		return
	var first := Art.source_origin(rows, Vector2i(0, 0))
	for x in range(4):
		if Art.source_origin(rows, Vector2i(x, 0)) != first + Vector2(x * 32, 0):
			_fail("Boundary panel must remain continuous across four cells.")
			return
	var obj := Art.source_origin(rows, Vector2i(3, 1))
	if obj.x < 0 or obj.x >= 256 or obj.y != 0:
		_fail("Interior atlas selection out of bounds.")
		return
	var dest := Rect2(104, 96, 64, 64)
	var clipped := dest.intersection(Rect2(128, 96, 768, 768))
	if Art.source_rect(Vector2(64, 32), dest, clipped) != Rect2(76, 32, 20, 32):
		_fail("Art clipping must preserve pixel geometry.")
		return
	for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
		for mode in ["idle", "walk"]:
			var name := StringName(mode + "_" + direction)
			if not Mascot.has_animation(name) or Mascot.get_frame_count(name) != (1 if mode == "idle" else 2):
				_fail("Missing mascot direction/frame.")
				return
			for i in range(Mascot.get_frame_count(name)):
				if Mascot.get_frame_texture(name, i).get_size() != Vector2(32, 32):
					_fail("Mascot frames must be 32px.")
					return
	var game = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	if game.CELL != 64 or game.VIEW_CELLS != 12:
		_fail("Gameplay view changed unexpectedly.")
		return
	game.phase = game.Phase.PLAYING
	game._update_hud()
	if game.hud.visible or game.player_visual.sprite_frames == null:
		_fail("Split HUD or mascot resource not enabled.")
		return
	game.phase = game.Phase.TITLE
	game._update_hud()
	if not game.hud.visible:
		_fail("Existing menu label must remain visible.")
		return
	print("PASS: v3 textures, wall mapping, clipping, 24 mascot frames, HUD phase visibility")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
