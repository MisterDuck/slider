extends SceneTree
const Mascot = preload("res://art/chameleon/snes_v1/chameleon_frames.tres")
const Atlas = preload("res://art/chameleon/snes_v1/chameleon.png")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Atlas.get_size() != Vector2(96, 352):
		_fail("Unexpected mascot atlas size.")
		return
	var image := Atlas.get_image()
	if image == null or not image.detect_alpha():
		_fail("Mascot must have transparent background.")
		return
	for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
		for mode in ["idle", "walk"]:
			var name := StringName(mode + "_" + direction)
			var count := 1 if mode == "idle" else 2
			if not Mascot.has_animation(name) or Mascot.get_frame_count(name) != count:
				_fail("Missing mascot frame: " + str(name))
				return
			for i in range(count):
				var texture := Mascot.get_frame_texture(name, i)
				if texture.get_size() != Vector2(32, 32):
					_fail("Wrong native frame size.")
					return
	var north := image.get_region(Rect2i(0, 0, 32, 32))
	var south := image.get_region(Rect2i(0, 128, 32, 32))
	if north.get_data() == south.get_data():
		_fail("North and south must be distinct.")
		return
	if Mascot.get_frame_count(&"victory") != 8 or Mascot.get_animation_speed(&"victory") != 4.0 or Mascot.get_animation_loop(&"victory"):
		_fail("Victory must be eight nonlooping frames at 4 fps.")
		return
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	if game.player_visual.sprite_frames != Mascot or game.player_visual.scale != Vector2(2, 2) or game.player_visual.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		_fail("Default mascot must use native 2x nearest-neighbor artwork.")
		return
	game.phase = 1
	game.facing = Vector2.DOWN
	game._process(0.01)
	if game.player_visual.animation != &"idle_s":
		_fail("South-facing mapping incorrect.")
		return
	game.dirty_count = 0
	game._check_restoration_complete()
	game._process(1.0)
	if game.player_visual.animation != &"victory" or game.player_visual.frame != 4:
		_fail("Victory animation must follow celebration clock.")
		return
	print("PASS: mascot atlas, eight directions, frame sizes, nearest filter and victory sequence")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
