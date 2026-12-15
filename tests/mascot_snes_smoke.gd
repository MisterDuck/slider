extends SceneTree
const Mascot = preload("res://art/chameleon/snes_v1/chameleon_frames.tres")
const Atlas = preload("res://art/chameleon/snes_v1/chameleon.png")
const SouthAtlas = preload("res://art/chameleon/snes_v1/south_v2.png")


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
	if SouthAtlas.get_size() != Vector2(96, 32):
		_fail("South replacement must be a native three-frame strip.")
		return
	var south_image: Image = SouthAtlas.get_image()
	if south_image == null or south_image.detect_alpha() == Image.ALPHA_NONE:
		_fail("South replacement must have transparency.")
		return
	var north: Image = image.get_region(Rect2i(0, 0, 32, 32))
	var south: Image = south_image.get_region(Rect2i(0, 0, 32, 32))
	if north.get_data() == south.get_data():
		_fail("North and south must be distinct.")
		return
	for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
		for mode in ["idle", "walk"]:
			var name := StringName(mode + "_" + direction)
			for i in range(Mascot.get_frame_count(name)):
				var frame: AtlasTexture = Mascot.get_frame_texture(name, i) as AtlasTexture
				if frame == null or frame.atlas != (SouthAtlas if direction == "s" else Atlas):
					_fail("Only south-facing frames may use the replacement strip.")
					return
				if direction == "s":
					var expected_x: int = 0 if mode == "idle" else (i + 1) * 32
					if frame.region != Rect2(expected_x, 0, 32, 32):
						_fail("South animation must select the correct frame.")
						return
	var walk_a: Image = south_image.get_region(Rect2i(32, 0, 32, 32))
	var walk_b: Image = south_image.get_region(Rect2i(64, 0, 32, 32))
	if south.get_data() == walk_a.get_data() or south.get_data() == walk_b.get_data() or walk_a.get_data() == walk_b.get_data():
		_fail("South idle and walking frames must be distinct.")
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
	print("PASS: mascot atlas, isolated south replacement, eight directions, frame sizes, nearest filter and victory sequence")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
