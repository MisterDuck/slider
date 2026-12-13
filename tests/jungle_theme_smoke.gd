extends SceneTree
const Organic = preload("res://art/jungle/living_floor/organic_renderer.gd")
const Integrated = preload("res://art/jungle/integrated/scenery_renderer.gd")
const ClassicHUD = preload("res://art/jungle/v4/jungle_polish.gd")
const Materials: Texture2D = preload("res://art/jungle/snes_v2/materials.png")
const Foliage: Texture2D = preload("res://art/jungle/snes_v2/foliage.png")
const Backdrop: Texture2D = preload("res://art/jungle/snes_v2/backdrop.png")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Materials.get_size() != Vector2(480, 384) or Foliage.get_size() != Vector2(512, 384) or Backdrop.get_size() != Vector2(256, 128):
		_fail("Alternate theme must match the existing atlas geometry.")
		return
	var floor: Image = Materials.get_image()
	var plants: Image = Foliage.get_image()
	if floor.detect_alpha() != Image.ALPHA_NONE or plants.detect_alpha() == Image.ALPHA_NONE:
		_fail("Floor must be opaque; foliage must have transparent substrate edges.")
		return
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(1)
	game.phase = game.Phase.PLAYING
	game.pickups.wait_left = 50.0
	game._move(Vector2.RIGHT, 2.0)
	var pos: Vector2 = game.player_pos
	var remaining: float = game.remaining
	var lives: int = game.lives
	var dirty: int = game.dirty_count
	var clean: Dictionary = game.clean_cells.duplicate(true)
	var fades: Dictionary = game.visual_fades.duplicate(true)
	var rows: Array[String] = game.rows.duplicate()
	var enemies: Array[Dictionary] = game.enemy_system.enemies.duplicate(true)
	var cell := Vector2i(2, 1)
	var snes: Dictionary = game.organic_floor._base_for(cell)
	var snes_pixels: PackedByteArray = snes.image.get_data()
	if game.jungle_theme != game.JungleTheme.SNES or not game.organic_floor.clustered_materials or game.organic_floor.source_atlas != Materials or game.integrated_scenery.source_atlas != Foliage or game._jungle_backdrop() != Backdrop:
		_fail("Fresh game must default to SNES sources.")
		return
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.pressed = true
	game._unhandled_input(key)
	if game.jungle_theme != game.JungleTheme.LAYERED or not game.organic_floor.layered_materials:
		_fail("T must first select the new layered candidate.")
		return
	game._unhandled_input(key)
	var classic: Dictionary = game.organic_floor._base_for(cell)
	var classic_pixels: PackedByteArray = classic.image.get_data()
	if game.jungle_theme != game.JungleTheme.CLASSIC or game.organic_floor.clustered_materials or game.organic_floor.source_atlas != Organic.ATLAS or game.integrated_scenery.source_atlas != Integrated.ATLAS or game._jungle_backdrop() != ClassicHUD.BACKDROP or classic_pixels == snes_pixels:
		_fail("T must switch all sources and rebuild cached floor.")
		return
	if game.rows != rows or game.player_pos != pos or game.remaining != remaining or game.lives != lives or game.dirty_count != dirty or game.clean_cells != clean or game.visual_fades != fades or game.enemy_system.enemies != enemies or game.phase != game.Phase.PLAYING:
		_fail("Theme switch must preserve the current attempt.")
		return
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	game._unhandled_input(pad)
	var restored: Dictionary = game.organic_floor._base_for(cell)
	var restored_pixels: PackedByteArray = restored.image.get_data()
	if game.jungle_theme != game.JungleTheme.SNES or restored_pixels != snes_pixels:
		_fail("Y must switch back with deterministic SNES pixels.")
		return
	game.set_jungle_theme(game.JungleTheme.CLASSIC)
	game._reset_board()
	if game.jungle_theme != game.JungleTheme.CLASSIC:
		_fail("Retry must preserve selected theme.")
		return
	# Verify the new material sampler wraps rather than mirrors its phase.
	game.set_jungle_theme(game.JungleTheme.SNES)
	var anchor := Vector2i(0, 0)
	var pixel := Vector2i(12, 19)
	var original: Color = game.organic_floor._material_pixel(anchor, pixel, true)
	var wrapped: Color = game.organic_floor._material_pixel(anchor, pixel + Vector2i(96, 96), true)
	if original != wrapped:
		_fail("SNES material must wrap at native patch boundaries.")
		return
	print("PASS: three Jungle themes, native atlas geometry, source/cache switch, keyboard/controller and unchanged attempt")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
