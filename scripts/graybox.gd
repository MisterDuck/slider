extends Node2D
## Graybox campaign + certified seeded levels; art/menus are temporary.

const Generator = preload("res://scripts/level_generator.gd")
const Rules = preload("res://scripts/tile_rules.gd")
const Terrain = preload("res://scripts/terrain_rules.gd")
const Hazards = preload("res://scripts/hazard_system.gd")
const DynamicFloor = preload("res://scripts/dynamic_floor.gd")
const EnemySystem = preload("res://scripts/enemy_system.gd")
const Weapons = preload("res://scripts/weapon_rules.gd")
const Pickups = preload("res://scripts/pickup_system.gd")
const PickupArt = preload("res://scripts/pickup_art.gd")
const ENABLE_DEBUG_WEAPON_KEYS := true # editor/debug builds only; remove once pickups are testable
const ChameleonFrames = preload("res://art/chameleon/sprites/chameleon_frames.tres")
const JungleArt = preload("res://art/jungle/jungle_renderer.gd")
const JungleV2 = preload("res://art/jungle/v2/jungle_renderer.gd")
const JungleV3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const JungleV4 = preload("res://art/jungle/v4/jungle_polish.gd")
const JungleFloor = preload("res://art/jungle/floor_v5/connected_renderer.gd")
const OrganicFloor = preload("res://art/jungle/living_floor/organic_renderer.gd")
const IntegratedScenery = preload("res://art/jungle/integrated/scenery_renderer.gd")
const SNESMaterials: Texture2D = preload("res://art/jungle/snes_v2/materials.png")
const SNESFoliage: Texture2D = preload("res://art/jungle/snes_v2/foliage.png")
const SNESBackdrop: Texture2D = preload("res://art/jungle/snes_v2/backdrop.png")
const LayeredMaterials: Texture2D = preload("res://art/jungle/layered_v1/materials.png")
const LayeredFoliage: Texture2D = preload("res://art/jungle/layered_v1/foliage.png")
const LayeredBackdrop: Texture2D = preload("res://art/jungle/layered_v1/backdrop.png")
enum JungleTheme { CLASSIC, SNES, LAYERED }
const DEFAULT_JUNGLE_THEME: JungleTheme = JungleTheme.LAYERED
const USE_INTEGRATED_SCENERY := true # organic wall substrate and unframed perimeter
const USE_ORGANIC_FLOOR := true # blended materials and neighbor-aware restoration
const USE_CONNECTED_JUNGLE := true # floor, connected blockers and cross-edge scenery
const USE_JUNGLE_V4 := true # backdrop, connected boundaries, pixel shadows and HUD
const MascotV3 = preload("res://art/jungle/v3/chameleon_frames.tres")
const MascotSNES = preload("res://art/chameleon/snes_v1/chameleon_frames.tres")
const USE_MASCOT_SNES := true # concept-approved direction; native atlas needs gameplay review
const USE_JUNGLE_V3 := true # compare distinct objects and longer boundary panels
const USE_MASCOT_V3 := true # provisional animated art; false restores legacy
const USE_SPLIT_HUD := true
const USE_JUNGLE_ART := true # false restores the old rectangle renderer.
const USE_JUNGLE_V2 := true # false compares the previous 16px jungle artwork.

const CELL := 64 # presentation pixels only; simulation remains in tiles.
const VIEW_CELLS := 12
const VIEW_ORIGIN := Vector2(128, 96)
const CANVAS_SIZE := Vector2(1024, 896)
const SPEED := 4.0 # Tile widths per second; initial estimate from the reference video.
const RUN_LIVES := 3
const MAX_LIVES := 9
const DEFAULT_LEVEL_TIME := 120.0
const COLOR_FADE_SECONDS := 0.4 # Visual only; logical restoration remains immediate.
const SCENERY_FADE_SECONDS := 0.8
const FACING_NAMES := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const SHOT_SPEED := 8.0
const SHOT_COOLDOWN := 0.5
const START_TIME := 150.0
const MAP := [
	"##############",
	"#............#",
	"#...#........#",
	"#...#........#",
	"#............#",
	"#......###...#",
	"#............#",
	"#...###......#",
	"#............#",
	"#............#",
	"#............#",
	"##############",
]

const LEVELS := [
	{"width": 24, "walls": [Vector3i(17, 3, 3), Vector3i(18, 7, 2)], "time": 150.0,
		"enemies": [{"kind": "puff", "pos": Vector2(6.5, 4.5)}], "portals": [{"cell": Vector2i(6, 9)}]},
	{"width": 28, "walls": [Vector3i(17, 2, 3), Vector3i(20, 6, 4), Vector3i(16, 9, 3)],
		"time": 200.0,
		"enemies": [{"kind": "stalker", "pos": Vector2(18.5, 4.5)}]},
	{"width": 32, "walls": [Vector3i(16, 2, 4), Vector3i(22, 5, 5), Vector3i(17, 8, 3)],
		"time": 240.0,
		"enemies": [{"kind": "crawler", "pos": Vector2(19.5, 7.5), "waypoints": [Vector2(26.5, 7.5)]}], "portals": [{"cell": Vector2i(22, 9), "pool": {"wisp": 1.0}}]},
	# Temporary combat fixture, not a final authored campaign level.
	{"width": 24, "walls": [Vector3i(17, 3, 3), Vector3i(18, 7, 2)], "time": 150.0,
		"enemies": [{"kind": "charger", "pos": Vector2(7.5, 1.5)}, {"kind": "spitter", "pos": Vector2(3.5, 4.5)}],
		"portals": [{"cell": Vector2i(9, 9), "pool": {"charger": 1.0, "spitter": 1.0}}], "enemy_cap": 5},
	# Movement mechanics test fixture, not a production campaign layout.
	{"width": 24, "walls": [Vector3i(17, 3, 3), Vector3i(18, 7, 2)], "time": 240.0,
		"terrain": [
			{"kind": "slippery", "rect": Rect2i(3, 1, 4, 1)},
			{"kind": "slippery", "rect": Rect2i(1, 9, 3, 1)},
			{"kind": "slow", "rect": Rect2i(2, 4, 4, 1)},
			{"kind": "conveyor", "rect": Rect2i(2, 6, 5, 1), "direction": Vector2.RIGHT},
			{"kind": "conveyor", "rect": Rect2i(4, 9, 4, 1), "direction": Vector2.LEFT},
			{"kind": "conveyor", "rect": Rect2i(10, 2, 1, 3), "direction": Vector2.DOWN},
		]},
	# Teleporter/trap fixture: all hazards have ordinary bypass routes.
	{"width": 24, "walls": [Vector3i(17, 3, 3), Vector3i(18, 7, 2)], "time": 240.0,
		"terrain": [
			{"kind": "teleport", "cell": Vector2i(3, 1), "destination": Vector2i(10, 1)},
			{"kind": "teleport", "cell": Vector2i(10, 1)},
			{"kind": "teleport", "cell": Vector2i(2, 4), "destination": Vector2i(10, 4)},
			{"kind": "teleport", "cell": Vector2i(10, 4), "destination": Vector2i(2, 4)},
			{"kind": "trap", "cell": Vector2i(3, 6), "mode": "permanent"},
			{"kind": "trap", "cell": Vector2i(6, 6), "mode": "timed"},
			{"kind": "trap", "cell": Vector2i(10, 6), "mode": "triggered"},
		]},
	# Optional hazards and platform crossing, with ordinary bypasses.
	{"width": 24, "walls": [Vector3i(17, 3, 3), Vector3i(18, 7, 2)], "time": 240.0,
		"terrain": [
			{"kind": "explosive", "rect": Rect2i(5, 1, 3, 2)},
			{"kind": "gap", "rect": Rect2i(4, 8, 5, 2)},
		],
		"platforms": [
			{"path": [Vector2(3.5, 8.5), Vector2(9.5, 8.5)]},
			{"path": [Vector2(3.5, 9.5), Vector2(9.5, 9.5)], "speed": 2.0, "wait": 0.0},
		]},
]
const MENU := ["Handcrafted campaign", "Enter level code", "Generated: small", "Generated: medium", "Generated: large", "Play a seed"]
const KEYPAD := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", "PLAY"]
const CODE_ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
const LEVEL_CODES := ["J1NG", "G7KM", "R5TD", "C4SP", "T5RN", "H6ZD", "P7FX"] # Each code starts a fresh run at its indexed level.
enum Phase { TITLE, PLAYING, PAUSED, WON, LOST, SEED_ENTRY, HIT, GAME_OVER, CODE_ENTRY }

const CELEBRATION_SECONDS := 2.0
const WORLD_NAME := "Tropical Jungle"
var phase: Phase = Phase.TITLE
var celebration_left := 0.0
var result_choice := 0
var warning_tier := 0
var warning_second := -1
var menu_index := 0
var keypad_index := 0
var seed_text := ""
var seed_preset := 1
var generation_error := ""
var code_text := ""
var code_index := 0
var code_error := ""
var preset := -1 # -1 = fixed level
var seed := 0
var rows: Array[String] = []
var terrain: Dictionary = {}
var hazards := Hazards.new()
var dynamic_floor := DynamicFloor.new()
var platform_definitions: Array = []
var enemy_rows: Array[String] = []
var teleport_bursts: Array[Dictionary] = []
var slide_direction := Vector2.ZERO
var terrain_moving := false
var level_time := START_TIME
var campaign_level := 0
var lives := RUN_LIVES
var pickups := Pickups.new()
var effects: Dictionary = {}
var warped := false
var contact_latched := false
var pickup_notice := ""
var pickup_notice_left := 0.0
var enemy_system := EnemySystem.new()
var enemy_definitions: Array = []
var portal_definitions: Array = []
var level_enemy_cap := EnemySystem.DEFAULT_CAP
var shots: Array[Dictionary] = []
var shot_cooldown := 0.0
var active_weapon := "basic"
var weapon_remaining := 0.0
var player := Vector2i(1, 1)
var player_pos := Vector2(1.5, 1.5)
var facing := Vector2.RIGHT
var clean_cells: Dictionary = {}
var visual_fades: Dictionary = {}
var jungle_theme: JungleTheme = DEFAULT_JUNGLE_THEME
var jungle_decorations := true
var jungle_art_seed := 43
var organic_floor := OrganicFloor.new()
var integrated_scenery := IntegratedScenery.new()
var scenery_fade := 0.0
var jungle_warm_cells: Array[Vector2i] = []
var jungle_warm_index := 0
const JUNGLE_WARM_BUDGET_USEC := 2500
var dirty_count := 0
var remaining := START_TIME
var hud: Label
var player_visual: AnimatedSprite2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup_input()
	hud = Label.new()
	hud.position = Vector2(128, 20)
	hud.add_theme_font_size_override("font_size", 23)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	player_visual = AnimatedSprite2D.new()
	player_visual.sprite_frames = MascotSNES if USE_MASCOT_SNES else (MascotV3 if USE_MASCOT_V3 else ChameleonFrames)
	player_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_visual.scale = Vector2(2.0, 2.0) if USE_MASCOT_SNES or USE_MASCOT_V3 else Vector2(4.0, 4.0)
	add_child(player_visual)
	_configure_jungle_theme()
	_load_fixed()
	_update_hud()
	queue_redraw()


func _setup_input() -> void:
	_bind_key("move_left", KEY_A)
	_bind_key("move_left", KEY_LEFT)
	_bind_key("move_right", KEY_D)
	_bind_key("move_right", KEY_RIGHT)
	_bind_key("move_up", KEY_W)
	_bind_key("move_up", KEY_UP)
	_bind_key("move_down", KEY_S)
	_bind_key("move_down", KEY_DOWN)
	_bind_key("confirm", KEY_ENTER)
	_bind_key("confirm", KEY_SPACE)
	_bind_key("fire", KEY_SPACE)
	_bind_key("pause", KEY_ESCAPE)
	_bind_key("restart", KEY_R)
	_bind_key("back", KEY_BACKSPACE)
	_bind_key("toggle_jungle_theme", KEY_T)
	_bind_key("toggle_jungle_decorations", KEY_U)
	_bind_key("reroll_jungle_decorations", KEY_I)
	_bind_pad("move_left", JOY_BUTTON_DPAD_LEFT)
	_bind_pad("move_right", JOY_BUTTON_DPAD_RIGHT)
	_bind_pad("move_up", JOY_BUTTON_DPAD_UP)
	_bind_pad("move_down", JOY_BUTTON_DPAD_DOWN)
	_bind_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_bind_pad("confirm", JOY_BUTTON_A)
	_bind_pad("fire", JOY_BUTTON_A)
	_bind_pad("pause", JOY_BUTTON_START)
	_bind_pad("restart", JOY_BUTTON_X)
	_bind_pad("back", JOY_BUTTON_B)
	_bind_pad("toggle_jungle_theme", JOY_BUTTON_Y)


func _bind_key(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func _bind_pad(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _bind_axis(action: StringName, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)


func _reset_board() -> void:
	player = Vector2i(1, 1)
	player_pos = Vector2(player) + Vector2(0.5, 0.5)
	facing = Vector2.RIGHT
	slide_direction = Vector2.ZERO
	terrain_moving = false
	hazards.reset(terrain)
	dynamic_floor.reset(rows, terrain, platform_definitions)
	_refresh_enemy_rows()
	teleport_bursts.clear()
	clean_cells.clear()
	visual_fades.clear()
	scenery_fade = 0.0
	dirty_count = 0
	for y in rows.size():
		for x in rows[y].length():
			if Rules.is_required(rows, Vector2i(x, y), terrain):
				dirty_count += 1
	remaining = level_time
	pickups.reset(preset < 0)
	effects.clear()
	warped = false
	celebration_left = 0.0
	result_choice = 0
	warning_tier = 0
	warning_second = -1
	contact_latched = false
	pickup_notice = ""
	pickup_notice_left = 0.0
	enemy_system.reset(enemy_rows, enemy_definitions, portal_definitions, level_enemy_cap)
	shots.clear()
	shot_cooldown = 0.0
	_equip_weapon("basic")
	# The spawn cell is initially clean; subsequent visits never count twice.
	_paint_overlap(false)
	_prepare_jungle_cache()


func _configure_jungle_theme() -> void:
	var layered: bool = jungle_theme == JungleTheme.LAYERED
	var floor_atlas: Texture2D = LayeredMaterials if layered else (SNESMaterials if jungle_theme == JungleTheme.SNES else OrganicFloor.ATLAS)
	var wall_atlas: Texture2D = LayeredFoliage if layered else (SNESFoliage if jungle_theme == JungleTheme.SNES else IntegratedScenery.ATLAS)
	organic_floor.set_source_atlas(floor_atlas, jungle_theme != JungleTheme.CLASSIC)
	integrated_scenery.set_source_atlas(wall_atlas)
	_configure_jungle_decorations()


func _configure_jungle_decorations() -> void:
	var layered: bool = jungle_theme == JungleTheme.LAYERED
	# Art uses its own stable seed, not the gameplay RNG. Retry and camera
	# movement never reroll placements. Different levels get different seeds.
	var art_seed: int = jungle_art_seed + (campaign_level * 1009 if preset < 0 else seed)
	organic_floor.set_decoration_options(layered, jungle_decorations, art_seed)
	integrated_scenery.set_decoration_options(layered, jungle_decorations, art_seed)


func _refresh_jungle_decorations() -> void:
	_configure_jungle_decorations()
	if not rows.is_empty():
		_prepare_jungle_cache()
	if phase == Phase.TITLE or phase == Phase.PAUSED:
		_update_hud()
	queue_redraw()


func set_jungle_theme(next_theme: JungleTheme) -> void:
	if next_theme == jungle_theme:
		return
	jungle_theme = next_theme
	_configure_jungle_theme()
	# Only visual cache state changes. Do not reload or reset the attempt.
	if not rows.is_empty():
		_prepare_jungle_cache()
	if phase == Phase.TITLE or phase == Phase.PAUSED:
		_update_hud()
	queue_redraw()


func _jungle_theme_name() -> String:
	if jungle_theme == JungleTheme.LAYERED:
		return "Layered"
	return "SNES" if jungle_theme == JungleTheme.SNES else "Classic"


func _jungle_backdrop() -> Texture2D:
	if jungle_theme == JungleTheme.LAYERED:
		return LayeredBackdrop
	return SNESBackdrop if jungle_theme == JungleTheme.SNES else JungleV4.BACKDROP


# Warm the initial viewport before gameplay; then prepare upcoming columns
# incrementally, outside _draw. Current maps are at most 34 x 12 cells.
func _prepare_jungle_cache() -> void:
	_configure_jungle_decorations()
	jungle_warm_cells.clear()
	jungle_warm_index = 0
	integrated_scenery.cache.clear()
	if not (USE_JUNGLE_ART and USE_JUNGLE_V2 and USE_JUNGLE_V3 and USE_JUNGLE_V4 and USE_CONNECTED_JUNGLE and USE_ORGANIC_FLOOR and JungleFloor.USE_LIVING_FLOOR and USE_INTEGRATED_SCENERY):
		return
	# Prioritize the actual current viewport, also when toggled mid-level.
	var width: int = rows[0].length()
	var first_column: int = clampi(floori(_camera_x() / CELL), 0, width - 1)
	for offset in range(width):
		var x: int = posmod(first_column + offset, width)
		for y in range(rows.size()):
			if x < rows[y].length() and rows[y][x] != "E":
				jungle_warm_cells.append(Vector2i(x, y))
	while jungle_warm_index < jungle_warm_cells.size() and jungle_warm_cells[jungle_warm_index].x >= first_column and jungle_warm_cells[jungle_warm_index].x < first_column + VIEW_CELLS + 1:
		_warm_jungle_cell(jungle_warm_cells[jungle_warm_index])
		jungle_warm_index += 1


func _warm_jungle_cell(cell: Vector2i) -> void:
	organic_floor._base_for(cell)
	if rows[cell.y][cell.x] == "#":
		integrated_scenery.texture_for(organic_floor, rows, visual_fades, cell, scenery_fade)


func _warm_jungle_ahead() -> void:
	var deadline := Time.get_ticks_usec() + JUNGLE_WARM_BUDGET_USEC
	while jungle_warm_index < jungle_warm_cells.size():
		_warm_jungle_cell(jungle_warm_cells[jungle_warm_index])
		jungle_warm_index += 1
		if Time.get_ticks_usec() >= deadline:
			break


func _paint_overlap(animate_fade: bool = true) -> void:
	var painted := Rules.paint_overlaps(rows, player_pos, clean_cells, terrain)
	dirty_count -= painted
	if painted > 0:
		for cell in clean_cells:
			if not visual_fades.has(cell):
				visual_fades[cell] = 0.0 if animate_fade else 1.0
	_check_restoration_complete()


func _check_restoration_complete() -> void:
	if dirty_count == 0 and phase == Phase.PLAYING:
		phase = Phase.WON
		celebration_left = CELEBRATION_SECONDS
		result_choice = 0
		_play_short_cue(523.25, 783.99)
		enemy_system.clear()
		shots.clear()
		_equip_weapon("basic")
		pickups.clear()
		effects.clear()
		teleport_bursts.clear()
		_update_hud()


func _process(delta: float) -> void:
	if player_visual == null:
		return
	if phase == Phase.WON and celebration_left > 0.0:
		celebration_left = maxf(0.0, celebration_left - delta)
		queue_redraw()
		if celebration_left <= 0.0:
			_update_hud()
	player_visual.visible = phase != Phase.TITLE and phase != Phase.CODE_ENTRY and phase != Phase.SEED_ENTRY and not _result_visible()
	if player_visual.visible:
		player_visual.position = VIEW_ORIGIN + player_pos * CELL - Vector2(_camera_x(), 0.0)
		var celebrating := phase == Phase.WON and celebration_left > 0.0
		if celebrating:
			var elapsed := CELEBRATION_SECONDS - celebration_left
			if USE_MASCOT_SNES:
				# Drive the eight-frame sequence from the existing victory clock.
				# No gameplay, direction, camera or collision change.
				player_visual.animation = &"victory"
				player_visual.pause()
				player_visual.set_frame_and_progress(clampi(floori(elapsed * 4.0), 0, 7), 0.0)
				player_visual.position.y -= sin(clampf(elapsed / CELEBRATION_SECONDS, 0.0, 1.0) * PI) * 16.0
			else:
				player_visual.position.y -= absf(sin(elapsed * TAU * 1.5)) * 16.0
		var direction_index := posmod(roundi(atan2(facing.y, facing.x) / (PI / 4.0)), FACING_NAMES.size())
		if celebrating:
			direction_index = posmod(direction_index + floori((CELEBRATION_SECONDS - celebration_left) * 8.0), FACING_NAMES.size())
		var walking := celebrating or (phase == Phase.PLAYING and (_direction() != Vector2.ZERO or terrain_moving))
		var animation_name: String = ("walk_" if walking else "idle_") + FACING_NAMES[direction_index]
		if not (celebrating and USE_MASCOT_SNES):
			if player_visual.animation != animation_name:
				player_visual.play(animation_name)
			elif walking and not player_visual.is_playing():
				player_visual.play()
			elif not walking:
				player_visual.stop()
	if phase == Phase.PLAYING:
		_warm_jungle_ahead()
	if phase == Phase.PLAYING or phase == Phase.WON:
		var changed := false
		for cell in visual_fades:
			if visual_fades[cell] < 1.0:
				visual_fades[cell] = minf(1.0, visual_fades[cell] + delta / COLOR_FADE_SECONDS)
				changed = true
		if phase == Phase.WON and not warped and scenery_fade < 1.0:
			scenery_fade = minf(1.0, scenery_fade + delta / SCENERY_FADE_SECONDS)
			changed = true
		if changed:
			queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if phase == Phase.SEED_ENTRY:
		_seed_input(event)
		return
	if phase == Phase.CODE_ENTRY:
		_code_input(event)
		return
	# The celebration is a terminal, noninteractive presentation.
	if phase == Phase.WON and celebration_left > 0.0:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_jungle_theme"):
		match jungle_theme:
			JungleTheme.SNES:
				set_jungle_theme(JungleTheme.LAYERED)
			JungleTheme.LAYERED:
				set_jungle_theme(JungleTheme.CLASSIC)
			JungleTheme.CLASSIC:
				set_jungle_theme(JungleTheme.SNES)
		get_viewport().set_input_as_handled()
		return
	if jungle_theme == JungleTheme.LAYERED and event.is_action_pressed("toggle_jungle_decorations"):
		jungle_decorations = not jungle_decorations
		_refresh_jungle_decorations()
		get_viewport().set_input_as_handled()
		return
	if jungle_theme == JungleTheme.LAYERED and event.is_action_pressed("reroll_jungle_decorations"):
		jungle_art_seed = posmod(jungle_art_seed + 1, 1000000)
		_refresh_jungle_decorations()
		get_viewport().set_input_as_handled()
		return
	if _result_visible() and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		result_choice = 1 - result_choice
		_update_hud()
		get_viewport().set_input_as_handled()
		return
	# Explicit debug-only seam, never available on certified generated maps.
	if ENABLE_DEBUG_WEAPON_KEYS and OS.is_debug_build() and phase == Phase.PLAYING and preset < 0 and event is InputEventKey and event.pressed:
		var pickup_index := [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12].find(event.physical_keycode)
		if pickup_index >= 0 and event.shift_pressed:
			# Test a specific eligible mystery outcome using its normal pipeline.
			_resolve_mystery(Pickups.MYSTERY_KINDS[pickup_index])
			_update_hud()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_7:
			_debug_wall_crawler()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_6:
			pickups.place("mystery", player_pos)
			_collect_pickup()
			_update_hud()
			get_viewport().set_input_as_handled()
			return
		if pickup_index >= 0:
			# Debug grant exercises the same collection and effect pipeline.
			pickups.place(Pickups.DIRECT_KINDS[pickup_index], player_pos)
			_collect_pickup()
			_update_hud()
			get_viewport().set_input_as_handled()
			return
		var debug_index := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5].find(event.physical_keycode)
		if debug_index >= 0:
			_equip_weapon(Weapons.KINDS[debug_index])
			get_viewport().set_input_as_handled()
			return
	if phase == Phase.PLAYING and event.is_action_pressed("fire"):
		_fire()
		get_viewport().set_input_as_handled()
		return
	if phase == Phase.TITLE and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		menu_index = posmod(menu_index + (-1 if event.is_action_pressed("move_up") else 1), MENU.size())
		_update_hud()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("confirm") and not event.is_echo():
		if phase == Phase.TITLE:
			lives = RUN_LIVES
			if menu_index == 5:
				seed_text = ""
				seed_preset = 1
				keypad_index = 0
				phase = Phase.SEED_ENTRY
			elif menu_index == 1:
				code_text = ""
				code_error = ""
				code_index = 0
				phase = Phase.CODE_ENTRY
			elif menu_index == 0:
				_load_campaign(0)
				phase = Phase.PLAYING
			else:
				phase = Phase.PLAYING if _load_generated(menu_index - 2, randi()) else Phase.TITLE
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif phase == Phase.WON or phase == Phase.LOST or phase == Phase.PAUSED or phase == Phase.HIT:
			if phase == Phase.WON and result_choice == 1:
				phase = Phase.TITLE
			elif phase == Phase.PAUSED:
				phase = Phase.PLAYING
			elif phase == Phase.WON and preset < 0:
				if campaign_level + 1 < LEVELS.size():
					_load_campaign(campaign_level + 1)
					phase = Phase.PLAYING
				else:
					phase = Phase.TITLE
			else:
				_reset_board()
				phase = Phase.PLAYING
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif phase == Phase.GAME_OVER:
			if result_choice == 1:
				phase = Phase.TITLE
			else:
				lives = RUN_LIVES
				if preset < 0:
					_load_campaign(0)
					phase = Phase.PLAYING
				else:
					phase = Phase.PLAYING if _load_generated(preset, randi()) else Phase.TITLE
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and not event.is_echo():
		if phase == Phase.PLAYING:
			phase = Phase.PAUSED
		elif phase == Phase.PAUSED:
			phase = Phase.PLAYING
		_update_hud()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and not event.is_echo():
		# Generated maps are still a debug preview, not the endless run.
		# Only a completed preview may request another seed here.
		if phase == Phase.WON and preset >= 0:
			phase = Phase.PLAYING if _load_generated(preset, randi()) else Phase.TITLE
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("back") and not event.is_echo():
		if phase == Phase.PAUSED or phase == Phase.WON or phase == Phase.LOST or phase == Phase.HIT or phase == Phase.GAME_OVER:
			phase = Phase.TITLE
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()


func _seed_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.unicode >= 48 and event.unicode <= 57:
			_append_digit(char(event.unicode))
			_update_hud()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("back") and not event.is_echo():
		phase = Phase.TITLE
	elif event.is_action_pressed("restart") and not event.is_echo():
		seed_text = seed_text.left(-1)
	elif event.is_action_pressed("move_left"):
		keypad_index = posmod(keypad_index - 1, KEYPAD.size())
	elif event.is_action_pressed("move_right"):
		keypad_index = posmod(keypad_index + 1, KEYPAD.size())
	elif event.is_action_pressed("move_up"):
		keypad_index = posmod(keypad_index - 3, KEYPAD.size())
	elif event.is_action_pressed("move_down"):
		keypad_index = posmod(keypad_index + 3, KEYPAD.size())
	elif event.is_action_pressed("pause") and not event.is_echo():
		seed_preset = (seed_preset + 1) % Generator.PRESETS.size()
	elif event.is_action_pressed("confirm") and not event.is_echo():
		var key: String = KEYPAD[keypad_index]
		if key == "DEL":
			seed_text = seed_text.left(-1)
		elif key == "PLAY":
			if seed_text.length() > 0:
				phase = Phase.PLAYING if _load_generated(seed_preset, seed_text.to_int()) else Phase.TITLE
				queue_redraw()
		else:
			_append_digit(key)
	_update_hud()
	if phase == Phase.TITLE:
		queue_redraw()
	get_viewport().set_input_as_handled()


func _code_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ENTER:
			_start_code()
			_update_hud()
			get_viewport().set_input_as_handled()
			return
		if event.unicode >= 32 and event.unicode <= 126:
			var typed := char(event.unicode).to_upper()
			if CODE_ALPHABET.contains(typed):
				_append_code_char(typed)
				_update_hud()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("back"):
		phase = Phase.TITLE
		queue_redraw()
	elif event.is_action_pressed("restart") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_DELETE):
		code_text = code_text.left(-1)
		code_error = ""
	elif event.is_action_pressed("move_left"):
		code_index = posmod(code_index - 1, CODE_ALPHABET.length() + 2)
	elif event.is_action_pressed("move_right"):
		code_index = posmod(code_index + 1, CODE_ALPHABET.length() + 2)
	elif event.is_action_pressed("move_up"):
		code_index = posmod(code_index - 6, CODE_ALPHABET.length() + 2)
	elif event.is_action_pressed("move_down"):
		code_index = posmod(code_index + 6, CODE_ALPHABET.length() + 2)
	elif event.is_action_pressed("confirm"):
		if code_index == CODE_ALPHABET.length():
			code_text = code_text.left(-1)
			code_error = ""
		elif code_index == CODE_ALPHABET.length() + 1:
			_start_code()
		else:
			_append_code_char(CODE_ALPHABET[code_index])
	_update_hud()
	get_viewport().set_input_as_handled()


func _append_code_char(letter: String) -> void:
	if code_text.length() < 4:
		code_text += letter
		code_error = ""


func _start_code() -> void:
	if code_text.length() != 4:
		code_error = "Enter all four characters."
		return
	var level_index := LEVEL_CODES.find(code_text)
	if level_index < 0 or level_index >= LEVELS.size():
		code_error = "Invalid level code."
		return
	lives = RUN_LIVES
	_load_campaign(level_index)
	phase = Phase.PLAYING
	queue_redraw()


func _append_digit(digit: String) -> void:
	var candidate := seed_text + digit
	if candidate.length() <= 10 and candidate.to_int() <= 4294967295:
		seed_text = candidate


func _load_fixed() -> void:
	_load_campaign(0)


func _load_campaign(index: int) -> void:
	preset = -1
	seed = 0
	campaign_level = index
	var level: Dictionary = LEVELS[index]
	level_time = float(level.get("time", DEFAULT_LEVEL_TIME))
	enemy_definitions = level.get("enemies", [])
	portal_definitions = level.get("portals", [])
	level_enemy_cap = int(level.get("enemy_cap", EnemySystem.DEFAULT_CAP))
	rows = _build_campaign_rows(level)
	terrain = Terrain.build(rows, level.get("terrain", []))
	platform_definitions = level.get("platforms", [])
	_reset_board()


func _build_campaign_rows(level: Dictionary) -> Array[String]:
	var built: Array[String] = []
	var width: int = level.width
	for y in MAP.size():
		if y == 0 or y == MAP.size() - 1:
			built.append("#".repeat(width))
		else:
			built.append(MAP[y].substr(0, MAP[y].length() - 1) + ".".repeat(width - MAP[y].length()) + "#")
	for wall: Vector3i in level.walls:
		var row := built[wall.y]
		built[wall.y] = row.substr(0, wall.x) + "#".repeat(wall.z) + row.substr(wall.x + wall.z)
	for portal in level.get("portals", []):
		var emitter: Vector2i = portal.cell
		var emitter_row := built[emitter.y]
		built[emitter.y] = emitter_row.substr(0, emitter.x) + "E" + emitter_row.substr(emitter.x + 1)
	return built


func _load_generated(next_preset: int, next_seed: int) -> bool:
	var result: Dictionary = Generator.generate(next_seed, next_preset)
	if result.is_empty():
		generation_error = "Map generation failed. Try another seed."
		return false
	generation_error = ""
	preset = next_preset
	seed = next_seed
	rows = result.rows
	terrain.clear()
	platform_definitions = []
	level_time = result.time
	enemy_definitions = []
	portal_definitions = []
	level_enemy_cap = EnemySystem.DEFAULT_CAP
	_reset_board()
	return true


func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	remaining = maxf(0.0, remaining - delta)
	# Provisional terminal priority: timeout, final restoration, combat/contact.
	if remaining <= 0.0:
		_lose_life(true)
		_update_hud()
		return
	var frozen_at_start := effects.has("freeze")
	_tick_effects(delta)
	_tick_weapon(delta)
	pickups.tick(enemy_rows if dynamic_floor.enabled else rows, _enemy_view(), lives, MAX_LIVES, delta)
	_collect_pickup()
	if phase != Phase.PLAYING:
		_update_hud()
		return
	_tick_hazards(delta)
	if phase != Phase.PLAYING:
		_update_hud()
		return
	if dynamic_floor.enabled:
		_advance_dynamic_floor(_direction(), delta)
	else:
		_advance_movement(_direction(), delta)
	if phase != Phase.PLAYING:
		_update_hud()
		return
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	_tick_projectile(delta)
	# A freeze ending during this physics tick resumes enemies next tick.
	if not frozen_at_start and not effects.has("freeze"):
		# Existing enemy projectiles move before new volleys are emitted.
		if enemy_system.tick_projectiles(rows, delta, player_pos, _enemy_view()):
			_damage_player()
			if phase != Phase.PLAYING:
				_update_hud()
				return
		_tick_enemy(delta)
		_tick_spawner(delta)
		_check_contact()
	else:
		contact_latched = false
		queue_redraw()
	_update_hud()


func _direction() -> Vector2:
	var x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y := Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	if absf(x) < 0.35:
		x = 0.0
	if absf(y) < 0.35:
		y = 0.0
	return _control_direction(Vector2(x, y))


func _control_direction(raw: Vector2) -> Vector2:
	return raw.normalized() * (-1.0 if effects.has("reverse") else 1.0)


func _advance_movement(control: Vector2, delta: float) -> void:
	# Keep the original ordinary-floor path for all existing fixtures.
	terrain_moving = false
	_visit_hazards()
	if phase != Phase.PLAYING:
		return
	if terrain.is_empty():
		slide_direction = Vector2.ZERO
		if control != Vector2.ZERO:
			_move(control, _movement_speed() * delta)
		return
	var left := maxf(0.0, delta)
	control = control.normalized()
	while left > 0.000001 and phase == Phase.PLAYING:
		var grip := effects.has("grip")
		var tile: Dictionary = Terrain.at(terrain, player_pos)
		var on_ice: bool = str(tile.get("kind", "")) == "slippery" and not grip
		if not on_ice:
			slide_direction = Vector2.ZERO
		elif slide_direction == Vector2.ZERO and control != Vector2.ZERO:
			slide_direction = control
		var locked := slide_direction != Vector2.ZERO
		var velocity := Terrain.velocity(tile, control, _movement_speed(), grip, slide_direction)
		if velocity == Vector2.ZERO:
			break
		# Consume time in swept steps, sampling the tile under the center
		# after each step so entering/leaving terrain changes the speed.
		var dt := minf(left, Rules.MAX_SWEEP / velocity.length())
		var start := player_pos
		var heading := velocity.normalized()
		facing = slide_direction if locked else (control if control != Vector2.ZERO else heading)
		_move(heading, velocity.length() * dt, not locked, false)
		left -= dt
		var moved := player_pos - start
		var teleported := _visit_hazards()
		if teleported:
			terrain_moving = true
			# Preserve facing, but do not carry ice momentum across a link.
			slide_direction = Vector2.ZERO
			continue
		if moved.length_squared() > 0.000000001:
			terrain_moving = true
		if phase != Phase.PLAYING:
			break
		if locked and moved.distance_to(velocity * dt) > 0.0001:
			# An ice collision ends the slide; do not slide along the wall,
			# bounce or restart the locked motion in this same tick.
			slide_direction = Vector2.ZERO
			break
		var next_tile: Dictionary = Terrain.at(terrain, player_pos)
		if effects.has("grip") or next_tile.get("kind", "") != "slippery":
			slide_direction = Vector2.ZERO
		elif not on_ice and moved.length_squared() > 0.000000001:
			# Preserve the incoming actual travel heading, including entry
			# from a conveyor. Snap to the closest of eight attack directions.
			slide_direction = Terrain.nearest_heading(moved)
			facing = slide_direction
		if moved.length_squared() <= 0.000000001:
			break
	queue_redraw()


func _move(direction: Vector2, distance: float, allow_wall_slide: bool = true, update_facing: bool = true) -> void:
	# Sweep at sub-tile increments: painting happens on partial overlap, not tile centers.
	if direction == Vector2.ZERO:
		return
	direction = direction.normalized()
	if update_facing:
		facing = direction
	var left := distance
	while left > 0.00001 and phase != Phase.WON and phase != Phase.HIT and phase != Phase.LOST and phase != Phase.GAME_OVER:
		var step_size := minf(left, Rules.MAX_SWEEP)
		var candidate := player_pos + direction * step_size
		if not Rules.can_occupy(rows, candidate):
			# A diagonal against a wall can slide along either open axis.
			if allow_wall_slide and absf(direction.x) > 0.0001 and absf(direction.y) > 0.0001:
				var slide_x := player_pos + Vector2(direction.x * step_size, 0.0)
				var slide_y := player_pos + Vector2(0.0, direction.y * step_size)
				if Rules.can_occupy(rows, slide_x):
					candidate = slide_x
				elif Rules.can_occupy(rows, slide_y):
					candidate = slide_y
				else:
					break
			else:
				break
		player_pos = candidate
		player = Vector2i(floori(player_pos.x), floori(player_pos.y))
		if phase == Phase.PLAYING and dynamic_floor.enabled:
			if not _visit_dynamic_floor():
				break
		_paint_overlap()
		if phase == Phase.PLAYING:
			_collect_pickup()
		left -= step_size
	queue_redraw()


func _refresh_enemy_rows() -> void:
	# Holes block normal enemies but not shots or wall-phasing Wisps.
	# Preserve original rows for player fall detection, restoration and art.
	enemy_rows = rows.duplicate()
	for cell in dynamic_floor.holes:
		var row: String = enemy_rows[cell.y]
		enemy_rows[cell.y] = row.substr(0, cell.x) + "#" + row.substr(cell.x + 1)


func _visit_dynamic_floor() -> bool:
	if not dynamic_floor.enabled:
		return true
	var cell := Vector2i(floori(player_pos.x), floori(player_pos.y))
	if dynamic_floor.arm(cell):
		_play_short_cue(210.0, 290.0)
	if dynamic_floor.holes.has(cell) and dynamic_floor.supporting_platform(player_pos) < 0:
		# Provisional: a shield cannot support a player over a void.
		_lose_life()
		return false
	return phase == Phase.PLAYING


func _advance_dynamic_floor(control: Vector2, delta: float) -> void:
	# Small time steps keep platform support, player steering and fuse
	# deadlines coherent even when the caller supplies a large delta.
	var left := maxf(0.0, delta)
	var moved := false
	if not _visit_dynamic_floor():
		return
	while left > 0.000001 and phase == Phase.PLAYING:
		var dt := minf(left, 0.01)
		var passenger := dynamic_floor.supporting_platform(player_pos)
		var old_center := Vector2.ZERO
		if passenger >= 0:
			old_center = dynamic_floor.platforms[passenger].pos
		dynamic_floor.tick_platforms(dt)
		if passenger >= 0:
			var carry: Vector2 = Vector2(dynamic_floor.platforms[passenger].pos) - old_center
			if carry != Vector2.ZERO:
				var before := player_pos
				_move(carry.normalized(), carry.length(), false, false)
				moved = moved or player_pos != before
		if phase != Phase.PLAYING or not _visit_dynamic_floor():
			break
		_advance_movement(control, dt)
		moved = moved or terrain_moving
		if phase != Phase.PLAYING:
			break
		var detonations := dynamic_floor.tick_fuses(dt)
		if not detonations.is_empty():
			_resolve_explosions(detonations)
		left -= dt
	terrain_moving = moved
	queue_redraw()


func _resolve_explosions(cells: Array[Vector2i]) -> void:
	# Fuses already marked these holes. Credit each destroyed objective
	# once, including when a neighbor detonates without being painted.
	var player_hit := false
	for cell in cells:
		if Rules.is_required(rows, cell, terrain) and not clean_cells.has(cell):
			clean_cells[cell] = true
			dirty_count -= 1
		for i in range(enemy_system.enemies.size() - 1, -1, -1):
			var pos: Vector2 = enemy_system.enemies[i].pos
			if Vector2i(floori(pos.x), floori(pos.y)) == cell:
				enemy_system.enemies.remove_at(i)
		var occupied := Vector2i(floori(player_pos.x), floori(player_pos.y))
		if occupied == cell:
			player_hit = true
		if not pickups.active.is_empty():
			var pos: Vector2 = pickups.active.pos
			if Vector2i(floori(pos.x), floori(pos.y)) == cell:
				pickups.remove()
	_refresh_enemy_rows()
	_play_short_cue(120.0, 65.0)
	# Falling wins over explosion damage: one life, not two. A platform
	# supporting the center prevents falling but not the blast hit.
	var occupied := Vector2i(floori(player_pos.x), floori(player_pos.y))
	if dynamic_floor.holes.has(occupied) and dynamic_floor.supporting_platform(player_pos) < 0:
		_lose_life()
	elif player_hit:
		_damage_player()
	_check_restoration_complete()


func _tick_hazards(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	for i in range(teleport_bursts.size() - 1, -1, -1):
		teleport_bursts[i].left = float(teleport_bursts[i].left) - delta
		if float(teleport_bursts[i].left) <= 0.0:
			teleport_bursts.remove_at(i)
	if hazards.traps.is_empty():
		return
	var cell := Vector2i(floori(player_pos.x), floori(player_pos.y))
	var hit := hazards.tick(delta, cell)
	if hazards.warning_cue:
		_play_short_cue(240.0, 320.0)
	if hit:
		_damage_player()
	queue_redraw()


func _visit_hazards() -> bool:
	if phase != Phase.PLAYING or not hazards.enabled:
		return false
	var cell := Vector2i(floori(player_pos.x), floori(player_pos.y))
	var outcome := hazards.visit(terrain, cell)
	if outcome.warning:
		_play_short_cue(240.0, 320.0)
	if outcome.hit:
		_damage_player()
	if phase != Phase.PLAYING or not outcome.has("destination"):
		return false
	var destination: Vector2i = outcome.destination
	var arrival := Vector2(destination) + Vector2(0.5, 0.5)
	if not Rules.can_occupy(rows, arrival):
		return false
	teleport_bursts.append({"pos": player_pos, "left": 0.24})
	player_pos = arrival
	player = destination
	slide_direction = Vector2.ZERO
	teleport_bursts.append({"pos": arrival, "left": 0.24})
	_play_short_cue(520.0, 880.0)
	# Arrival is a normal entry, except for the teleporter re-entry lock.
	# Check traps, paint/collect, and contact immediately.
	var arrival_outcome := hazards.visit(terrain, destination)
	if arrival_outcome.warning:
		_play_short_cue(240.0, 320.0)
	if arrival_outcome.hit:
		_damage_player()
	if phase == Phase.PLAYING and not _visit_dynamic_floor():
		queue_redraw()
		return true
	if phase == Phase.PLAYING and not effects.has("freeze"):
		if enemy_system.tick_projectiles(rows, 0.0, player_pos, _enemy_view()):
			_damage_player()
	if phase == Phase.PLAYING:
		_paint_overlap()
	if phase == Phase.PLAYING:
		_collect_pickup()
	if phase == Phase.PLAYING and not effects.has("freeze"):
		contact_latched = false
		# Check present enemy positions, not a previous tick's swept charge.
		for enemy in enemy_system.enemies:
			if player_pos.distance_to(enemy.pos) <= EnemySystem.CONTACT_RADIUS:
				contact_latched = true
				_damage_player()
				break
	queue_redraw()
	return true


func _collect_pickup() -> void:
	if phase != Phase.PLAYING or preset >= 0:
		return
	var kind := pickups.collect(player_pos)
	if not kind.is_empty():
		_apply_pickup(kind)


func _movement_speed() -> float:
	return SPEED * (1.5 if effects.has("speed") else 1.0) * (0.75 if effects.has("reduced") else 1.0)


func _tick_effects(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	for kind in effects.keys():
		effects[kind] = maxf(0.0, float(effects[kind]) - delta)
		if float(effects[kind]) <= 0.0:
			effects.erase(kind)
	pickup_notice_left = maxf(0.0, pickup_notice_left - delta)


func _apply_pickup(kind: String) -> void:
	if phase != Phase.PLAYING:
		return
	var message := ""
	match kind:
		"bronze", "silver", "gold":
			var seconds := int(Pickups.TIME_BONUSES[kind])
			remaining += seconds
			message = "+%d SEC" % seconds
		"triple", "four", "eight", "bouncing":
			_equip_weapon(kind)
			message = Pickups.NAMES[kind]
		"speed", "barrier", "grip":
			effects[kind] = Pickups.EFFECT_DURATION
			message = Pickups.NAMES[kind]
		"life":
			if lives < MAX_LIVES:
				lives += 1
				message = "+1 LIFE"
		"mystery":
			_resolve_mystery()
			return
		"warp":
			warped = true
			celebration_left = 0.0
			result_choice = 0
			phase = Phase.WON
			enemy_system.clear()
			shots.clear()
			pickups.clear()
			effects.clear()
			teleport_bursts.clear()
			_equip_weapon("basic")
			message = "WARP"
	if not message.is_empty():
		pickup_notice = message
		pickup_notice_left = 1.4
	queue_redraw()


func _resolve_mystery(forced: String = "") -> void:
	if phase != Phase.PLAYING or preset >= 0:
		return
	var options := enemy_system.mystery_candidates(enemy_rows if dynamic_floor.enabled else rows, _enemy_view(), player_pos)
	var can_spawn := enemy_system.available_slots() > 0 and not options.is_empty() and not enemy_system.roster.is_empty()
	var can_life := lives < MAX_LIVES
	var can_freeze := not enemy_system.enemies.is_empty()
	var can_lose_weapon := active_weapon != "basic"
	var kind := forced
	if kind.is_empty():
		kind = pickups.choose_mystery(can_life, can_freeze, can_lose_weapon, can_spawn)
	elif not Pickups.mystery_weights(true, can_life, can_freeze, can_lose_weapon, can_spawn).has(kind) and not Pickups.mystery_weights(false, can_life, can_freeze, can_lose_weapon, can_spawn).has(kind):
		pickup_notice = "NOT ELIGIBLE"
		pickup_notice_left = 1.4
		queue_redraw()
		return
	var message := ""
	match kind:
		"extra_time":
			# Uniform tier selection is an initial tuning choice.
			_apply_pickup(["bronze", "silver", "gold"][pickups.rng.randi_range(0, 2)])
		"random_weapon":
			_apply_pickup(Weapons.KINDS[pickups.rng.randi_range(1, 4)])
		"speed", "barrier", "grip", "life":
			_apply_pickup(kind)
		"freeze":
			effects["freeze"] = 11.0
			contact_latched = false
			message = "ENEMIES FROZEN"
		"lose_time":
			remaining = maxf(0.0, remaining - 10.0)
			message = "-10 SEC"
			if remaining <= 0.0:
				_lose_life(true)
		"reduced":
			effects["reduced"] = 10.0
			message = "SLOWED!"
		"reverse":
			effects["reverse"] = 5.0
			message = "REVERSED!"
		"lose_weapon":
			_equip_weapon("basic")
			message = "WEAPON LOST"
		"spawn_enemies":
			var count := enemy_system.queue_mystery(options)
			message = "+%d ENEMIES" % count
	if not message.is_empty():
		pickup_notice = message
		pickup_notice_left = 1.4
	_play_mystery_cue(Pickups.POSITIVE_WEIGHTS.has(kind))
	queue_redraw()


# A short original procedural cue; final audio assets/mix are deferred.
func _play_mystery_cue(positive: bool) -> void:
	_play_short_cue(440.0 if positive else 330.0, 660.0 if positive else 196.0)


func _play_short_cue(first_hz: float, second_hz: float) -> void:
	var sample_rate := 22050
	var length := 2646
	var bytes := PackedByteArray()
	bytes.resize(length * 2)
	for i in range(length):
		var t := float(i) / sample_rate
		var frequency := first_hz if t < 0.06 else second_hz
		var envelope := minf(1.0, t / 0.005) * maxf(0.0, 1.0 - t / 0.12)
		bytes.encode_s16(i * 2, roundi(sin(TAU * frequency * t) * envelope * 4500.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = bytes
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _damage_player() -> void:
	if phase != Phase.PLAYING:
		return
	if effects.has("barrier"):
		effects.erase("barrier")
		pickup_notice = "BLOCKED!"
		pickup_notice_left = 1.4
		return
	_lose_life()


func _equip_weapon(kind: String) -> bool:
	if kind not in Weapons.KINDS:
		return false
	active_weapon = kind
	weapon_remaining = 0.0 if kind == "basic" else Weapons.DURATION
	# Switching/refreshing never resets the shared firing cooldown.
	queue_redraw()
	return true


func _tick_weapon(delta: float) -> void:
	if phase != Phase.PLAYING or active_weapon == "basic":
		return
	weapon_remaining = maxf(0.0, weapon_remaining - delta)
	if weapon_remaining <= 0.0:
		_equip_weapon("basic")


func _fire() -> void:
	if preset >= 0 or phase != Phase.PLAYING or shot_cooldown > 0.0:
		return
	for direction in Weapons.volley(active_weapon, facing):
		shots.append({"pos": player_pos, "dir": direction, "kind": active_weapon, "bounces": 0})
	shot_cooldown = SHOT_COOLDOWN
	queue_redraw()


func _tick_projectile(delta: float) -> void:
	if shots.is_empty():
		return
	# Snapshot after player movement: every shot uses the same visible window this tick.
	var visible_left := _camera_x() / CELL
	var visible_right := visible_left + VIEW_CELLS
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		var position: Vector2 = shot.pos
		var direction: Vector2 = shot.dir
		var spent := position.x < visible_left or position.x >= visible_right or position.y < 0.0 or position.y >= VIEW_CELLS
		var distance := SHOT_SPEED * delta
		while not spent and distance > 0.00001:
			var step_size := minf(distance, Rules.MAX_SWEEP)
			var candidate := position + direction * step_size
			# The viewport edge wins over collision: offscreen targets are never hit.
			if candidate.x < visible_left or candidate.x >= visible_right or candidate.y < 0.0 or candidate.y >= VIEW_CELLS:
				spent = true
				break
			var impact := Weapons.wall_impact(rows, position, candidate)
			if not impact.is_empty():
				if shot.get("kind", "basic") != "bouncing" or impact.boundary or int(shot.get("bounces", 0)) >= Weapons.MAX_BOUNCES:
					spent = true
					break
				# Advance to the contact, stay just inside the open cell, and
				# use the remaining travel distance in the reflected direction.
				var traveled := step_size * float(impact.fraction)
				position += direction * maxf(0.0, traveled - 0.0001)
				distance -= maxf(0.0001, traveled)
				if impact.flip_x:
					direction.x = -direction.x
				if impact.flip_y:
					direction.y = -direction.y
				shot.bounces = int(shot.get("bounces", 0)) + 1
				shot.dir = direction
				continue
			position = candidate
			if enemy_system.hit_at(position, visible_left, visible_right, VIEW_CELLS) > 0:
				spent = true
				break
			distance -= step_size
		if spent:
			shots.remove_at(i)
		else:
			shots[i]["pos"] = position
	queue_redraw()


func _enemy_view() -> Rect2:
	return Rect2(_camera_x() / CELL, 0, VIEW_CELLS, VIEW_CELLS)


func _tick_enemy(delta: float) -> void:
	if phase != Phase.PLAYING or effects.has("freeze"):
		return
	enemy_system.tick_enemies(enemy_rows if dynamic_floor.enabled else rows, delta, player_pos, _enemy_view())
	queue_redraw()


func _tick_spawner(delta: float) -> void:
	if phase != Phase.PLAYING or effects.has("freeze"):
		return
	var navigation_rows := enemy_rows if dynamic_floor.enabled else rows
	enemy_system.tick_mystery(navigation_rows, delta)
	enemy_system.tick_portals(navigation_rows, delta)
	queue_redraw()


func _lose_life(timed_out: bool = false) -> void:
	if phase != Phase.PLAYING:
		return
	lives = maxi(0, lives - 1)
	if lives == 0:
		result_choice = 0
		phase = Phase.GAME_OVER
	else:
		phase = Phase.LOST if timed_out else Phase.HIT


func _check_contact() -> void:
	if phase != Phase.PLAYING or effects.has("freeze"):
		return
	var touching := enemy_system.touches(player_pos)
	if not touching:
		contact_latched = false
	elif not contact_latched:
		# One continuous contact is one hit. A new contact after separation
		# can hurt again; hostile projectiles remain independent.
		contact_latched = true
		_damage_player()


func _result_visible() -> bool:
	return phase == Phase.GAME_OVER or (phase == Phase.WON and celebration_left <= 0.0)


func _tick_clock_warning() -> void:
	if phase != Phase.PLAYING:
		return
	var tier := 4 if remaining <= 5.0 else (3 if remaining <= 10.0 else (2 if remaining <= 15.0 else (1 if remaining <= 30.0 else 0)))
	var second := ceili(remaining)
	if tier >= 2 and warning_tier < 2:
		_play_short_cue(392.0, 294.0)
	elif tier >= 3 and (warning_tier < 3 or second < warning_second):
		_play_short_cue(660.0, 660.0)
	warning_tier = tier
	warning_second = second


func _debug_wall_crawler() -> void:
	var nav := enemy_rows if dynamic_floor.enabled else rows
	var options := enemy_system.mystery_candidates(nav, _enemy_view(), player_pos)
	for pos in options:
		var cell := Vector2i(floori(pos.x), floori(pos.y))
		for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			if not Rules.can_occupy(nav, Vector2(cell + direction) + Vector2(0.5, 0.5)):
				if enemy_system.spawn_enemy(nav, {"kind": "crawler", "pos": pos, "mode": "wall_follow"}):
					pickup_notice = "WALL CRAWLER"
					pickup_notice_left = 1.4
					queue_redraw()
					return


func _update_hud() -> void:
	_tick_clock_warning()
	var result := _result_visible()
	hud.position = Vector2(218, 276) if result else Vector2(128, 20)
	hud.add_theme_font_size_override("font_size", 28 if result else 23)
	hud.visible = not (USE_SPLIT_HUD and phase == Phase.PLAYING) and not (phase == Phase.WON and celebration_left > 0.0)
	queue_redraw() # Timer and phase changes redraw the split HUD even while stationary.
	match phase:
		Phase.TITLE:
			hud.text = "UNTITLED TILE GAME\nW / S or D-pad / Stick: choose    Enter / A: start\n"
			for i in MENU.size():
				hud.text += "\n%s %s" % [">" if i == menu_index else " ", MENU[i]]
			if not generation_error.is_empty():
				hud.text += "\n" + generation_error
			hud.text += "\n\nJungle: %s   T / Y: switch theme" % _jungle_theme_name()
			if jungle_theme == JungleTheme.LAYERED:
				hud.text += "\nU: decorations %s   I: reshuffle" % ("on" if jungle_decorations else "off")
		Phase.SEED_ENTRY:
			hud.text = "PLAY A SEED   |   %s   v%d\nStart: change size   B / Backspace: menu\nSeed (0–4294967295): %s\n" % [["Small", "Medium", "Large"][seed_preset], Generator.VERSION, seed_text]
			for i in KEYPAD.size():
				if i % 3 == 0:
					hud.text += "\n"
				hud.text += "  %s%-5s" % [">" if i == keypad_index else " ", KEYPAD[i]]
		Phase.CODE_ENTRY:
			hud.text = "ENTER LEVEL CODE\nType on keyboard or use D-pad / Stick + A\nDelete/R/pad X: erase    B/Backspace: menu\nCode: %s%s   %s" % [code_text, "_".repeat(4 - code_text.length()), code_error]
			for i in CODE_ALPHABET.length() + 2:
				if i % 6 == 0:
					hud.text += "\n"
				var key := "DEL" if i == CODE_ALPHABET.length() else ("PLAY" if i == CODE_ALPHABET.length() + 1 else CODE_ALPHABET[i])
				hud.text += " %s%-5s" % [">" if i == code_index else " ", key]
		Phase.PLAYING:
			if preset < 0:
				hud.text = "Level: %d/%d   Dirty: %d   Time: %d   Lives: %d\nMove: WASD/Stick   Fire: Space/A   Pause: Esc/Start" % [campaign_level + 1, LEVELS.size(), dirty_count, ceili(remaining), lives]
			else:
				hud.text = "Dirty: %d   Time: %d   Seed: %d v%d\nWASD / Arrows / Stick / D-pad    Esc / Start: pause" % [dirty_count, ceili(remaining), seed, Generator.VERSION]
		Phase.PAUSED:
			hud.text = "PAUSED   |   Esc / Start or Enter / A: resume\nBackspace / B: menu\nJungle: %s   T / Y: switch theme" % _jungle_theme_name()
			if jungle_theme == JungleTheme.LAYERED:
				hud.text += "\nU: decorations %s   I: reshuffle" % ("on" if jungle_decorations else "off")
		Phase.WON:
			if preset < 0:
				var final_level := campaign_level + 1 >= LEVELS.size()
				var heading := "LEVEL %02d WARPED" % (campaign_level + 1) if warped else "LEVEL %02d RESTORED" % (campaign_level + 1)
				var detail: String = "Next level code: " + str(LEVEL_CODES[campaign_level + 1]) if not final_level else ("Test campaign complete (warp)" if warped else "Test campaign complete")
				hud.text = "%s\n%s\nLives remaining: %d\n%s\n\n%s %s\n%s Return to Main Menu\n\nW/S or D-pad: choose    Enter/A: select" % [heading, WORLD_NAME, lives, detail, ">" if result_choice == 0 else " ", "Finish" if final_level else "Continue", ">" if result_choice == 1 else " "]
			else:
				hud.text = "ALL TILES RESTORED\nGenerated preview\nLives remaining: %d\nSeed: %d\n\n%s Retry preview\n%s Return to Main Menu\n\nR/X: new seed    Enter/A: select" % [lives, seed, ">" if result_choice == 0 else " ", ">" if result_choice == 1 else " "]
		Phase.LOST:
			hud.text = "TIME UP!   Lives left: %d   |   Enter / A: retry level\nBackspace / B: menu" % lives
		Phase.HIT:
			hud.text = "CAUGHT!   Lives left: %d   |   Enter / A: retry level\nBackspace / B: menu" % lives
		Phase.GAME_OVER:
			hud.text = "GAME OVER\n%s\n\n%s Start New Game\n%s Main Menu\n\nW/S or D-pad: choose    Enter/A: select" % ["Level %02d | %s\nLevel code: %s" % [campaign_level + 1, WORLD_NAME, LEVEL_CODES[campaign_level]] if preset < 0 else "Generated preview | Seed %d" % seed, ">" if result_choice == 0 else " ", ">" if result_choice == 1 else " "]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), Color("#101c26"))
	if _result_visible():
		# Full-screen result presentation, independent of the draft mascot.
		JungleV4.draw_backdrop(self, Rect2(Vector2.ZERO, CANVAS_SIZE), Rect2(VIEW_ORIGIN, Vector2.ONE * VIEW_CELLS * CELL), 1.0 if phase == Phase.WON and not warped else 0.0, true, _jungle_backdrop())
		JungleV4.panel(self, Rect2(188, 232, 648, 432))
		return
	if phase == Phase.TITLE or phase == Phase.SEED_ENTRY or phase == Phase.CODE_ENTRY:
		return
	var viewport := Rect2(VIEW_ORIGIN, Vector2.ONE * VIEW_CELLS * CELL)
	var camera_x := _camera_x()
	var integrated := USE_JUNGLE_ART and USE_JUNGLE_V2 and USE_JUNGLE_V3 and USE_JUNGLE_V4 and USE_CONNECTED_JUNGLE and USE_ORGANIC_FLOOR and JungleFloor.USE_LIVING_FLOOR and USE_INTEGRATED_SCENERY
	if USE_JUNGLE_ART and USE_JUNGLE_V2 and USE_JUNGLE_V3 and USE_JUNGLE_V4:
		JungleV4.draw_backdrop(self, Rect2(Vector2.ZERO, CANVAS_SIZE), viewport, scenery_fade, not integrated, _jungle_backdrop())
	if not integrated:
		draw_rect(viewport, Color("#172936"))
	var first_column := maxi(0, floori(camera_x / CELL))
	var end_column := ceili(camera_x / CELL + VIEW_CELLS)
	for y in rows.size():
		for x in range(first_column, mini(end_column, rows[y].length())):
			var cell := Vector2i(x, y)
			if USE_JUNGLE_ART and rows[y][x] != "E":
				var tile_rect := Rect2(VIEW_ORIGIN + Vector2(x * CELL - camera_x, y * CELL), Vector2(CELL, CELL))
				if not tile_rect.intersects(viewport):
					continue
				var is_wall: bool = rows[y][x] == "#"
				var tile_fade: float = scenery_fade if is_wall else (visual_fades.get(cell, 0.0) if clean_cells.has(cell) else 0.0)
				if USE_JUNGLE_V2:
					if USE_JUNGLE_V3 and is_wall:
						if integrated:
							integrated_scenery.draw_wall(self, organic_floor, rows, visual_fades, cell, tile_rect, viewport, tile_fade)
						elif USE_JUNGLE_V4 and JungleV3.is_boundary(rows, cell):
							if not USE_CONNECTED_JUNGLE or not JungleFloor.draw_corner(self, rows, cell, tile_rect, viewport, tile_fade):
								JungleV4.draw_boundary(self, rows, cell, tile_rect, viewport, tile_fade)
						elif USE_CONNECTED_JUNGLE and not JungleV3.is_boundary(rows, cell):
							JungleFloor.draw_blocker(self, rows, cell, tile_rect, viewport, tile_fade)
						else:
							JungleV3.draw_wall(self, rows, cell, tile_rect, viewport, tile_fade)
					elif USE_CONNECTED_JUNGLE and not is_wall:
						if USE_ORGANIC_FLOOR and JungleFloor.USE_LIVING_FLOOR:
							organic_floor.draw_floor(self, rows, clean_cells, visual_fades, cell, tile_rect, viewport, tile_fade)
						else:
							JungleFloor.draw_floor(self, rows, cell, tile_rect, viewport, tile_fade)
					else:
						JungleV2.draw_base(self, cell, tile_rect, viewport, is_wall, tile_fade)
				else:
					JungleArt.draw_cell(self, cell, tile_rect, viewport, is_wall, tile_fade)
				# SNES foliage is confined to blockers. Do not bring the older
				# raised-looking roots/edge decorations onto walkable ground.
				if jungle_theme == JungleTheme.CLASSIC and USE_JUNGLE_V2 and USE_JUNGLE_V3 and USE_CONNECTED_JUNGLE:
					JungleFloor.draw_edges(self, rows, cell, tile_rect, viewport, tile_fade)
				continue
			var rect := Rect2(VIEW_ORIGIN + Vector2(x * CELL - camera_x, y * CELL), Vector2(CELL - 2, CELL - 2))
			if not rect.intersects(viewport):
				continue
			rect = rect.intersection(viewport)
			if rows[y][x] == "#":
				draw_rect(rect, Color("#5d625b").lerp(Color("#416643"), scenery_fade))
			elif rows[y][x] == "E":
				draw_rect(rect, Color("#3d3154"))
				var hole_center := VIEW_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL - Vector2(camera_x, 0)
				if viewport.has_point(hole_center):
					draw_circle(hole_center, CELL * 0.30, Color("#100d1b"))
					var warning := enemy_system.portal_warning(cell)
					var ring := Color("#927bc7").lerp(Color("#f5b5ff"), warning)
					draw_arc(hole_center, CELL * (0.32 + 0.05 * warning), 0.0, TAU, 16, ring, 2.0 + 2.0 * warning)
			else:
				var fade: float = visual_fades.get(cell, 0.0) if clean_cells.has(cell) else 0.0
				draw_rect(rect, Color("#727a71").lerp(Color("#49945c"), fade))
				# Keep the same tiny leaf-like texture before and after restoring color.
				var motif := Rect2(VIEW_ORIGIN + Vector2(x * CELL + 8 - camera_x, y * CELL + 9), Vector2(8, 3))
				if motif.intersects(viewport):
					draw_rect(motif.intersection(viewport), Color("#90998f").lerp(Color("#86bf79"), fade))
	# Second visual pass: organic scenery above wall bases, but confined to
	# blocked cells so no required tile, player route or pickup is obscured.
	if USE_JUNGLE_ART and USE_JUNGLE_V2 and not USE_JUNGLE_V3:
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != "#":
					continue
				var cell := Vector2i(x, y)
				var tile_rect := Rect2(VIEW_ORIGIN + Vector2(x * CELL - camera_x, y * CELL), Vector2(CELL, CELL))
				if tile_rect.intersects(viewport):
					JungleV2.draw_canopy(self, rows, cell, tile_rect, viewport, scenery_fade)
	# Special terrain is a separate presentation overlay, not a new
	# collision character or a modification of the jungle texture cache.
	for cell in terrain:
		var tile_rect := Rect2(VIEW_ORIGIN + Vector2(cell) * CELL - Vector2(camera_x, 0), Vector2.ONE * CELL)
		if tile_rect.intersects(viewport):
			var state := hazards.visual_state(cell)
			if dynamic_floor.enabled:
				state.merge(dynamic_floor.visual_state(cell), true)
			Terrain.draw_tile(self, tile_rect, viewport, terrain[cell], float(visual_fades.get(cell, 0.0)), state)
	for platform in dynamic_floor.platforms:
		var center := VIEW_ORIGIN + Vector2(platform.pos) * CELL - Vector2(camera_x, 0)
		var deck := Rect2(center - Vector2.ONE * CELL * 0.5, Vector2.ONE * CELL)
		var clipped := deck.grow(-2.0).intersection(viewport)
		if clipped.has_area():
			draw_rect(clipped, Color("#94714a"))
			for offset in [-18, 0, 18]:
				var plank := Rect2(center + Vector2(-28, offset), Vector2(56, 4)).intersection(viewport)
				if plank.has_area():
					draw_rect(plank, Color("#d9bd82"))
			var rim := deck.grow(-4.0)
			if viewport.encloses(rim):
				draw_rect(rim, Color("#564834"), false, 3.0)
	# Shadow is purely visual, drawn beneath the existing animated sprite.
	if USE_JUNGLE_V4:
		JungleV4.draw_shadow(self, VIEW_ORIGIN + player_pos * CELL - Vector2(camera_x, 0), viewport)
	# Brief pixel bursts, separate from ordinary restoration.
	for burst in teleport_bursts:
		var center := VIEW_ORIGIN + Vector2(burst.pos) * CELL - Vector2(camera_x, 0)
		var progress := 1.0 - clampf(float(burst.left) / 0.24, 0.0, 1.0)
		for i in range(8):
			var p := center + Vector2.from_angle(float(i) * PI / 4.0) * (8.0 + progress * 22.0)
			var pixel := Rect2(p - Vector2(2, 2), Vector2(4, 4)).intersection(viewport)
			if pixel.has_area():
				draw_rect(pixel, Color(0.46, 0.95, 0.94, 1.0 - progress))
	# Existing object pass; the AnimatedSprite2D child renders above this node.
	if not pickups.active.is_empty() and pickups.is_visible():
		var pickup_center := VIEW_ORIGIN + Vector2(pickups.active.pos) * CELL - Vector2(camera_x, 0)
		if viewport.has_point(pickup_center):
			PickupArt.draw_orb(self, pickup_center, str(pickups.active.kind), 18.0)
	if effects.has("barrier"):
		var shield_center := VIEW_ORIGIN + player_pos * CELL - Vector2(camera_x, 0)
		draw_arc(shield_center, CELL * 0.43, 0.0, TAU, 32, Color("#90eaff"), 3.0)
	if pickup_notice_left > 0.0 and phase == Phase.PLAYING:
		var notice_pos := VIEW_ORIGIN + player_pos * CELL - Vector2(camera_x, 0) + Vector2(-32, -34)
		notice_pos = notice_pos.clamp(viewport.position + Vector2(4, 18), viewport.end - Vector2(170, 4))
		draw_string(ThemeDB.fallback_font, notice_pos, pickup_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#fff2ad"))
	for pending in enemy_system.pending_mystery:
		var warning_center := VIEW_ORIGIN + Vector2(pending.pos) * CELL - Vector2(camera_x, 0)
		if viewport.has_point(warning_center):
			var pulse := 0.5 + 0.5 * absf(sin(float(pending.left) * TAU * 4.0))
			draw_circle(warning_center, 15.0 + pulse * 5.0, Color(0.45, 0.18, 0.65, 0.4 + pulse * 0.4))
			draw_arc(warning_center, 21.0, 0.0, TAU, 20, Color("#dfb1ff"), 2.0)
	for enemy in enemy_system.enemies:
		var foe_center := VIEW_ORIGIN + Vector2(enemy.pos) * CELL - Vector2(camera_x, 0)
		if viewport.has_point(foe_center):
			# Temporary distinct silhouettes; production pixel art comes later.
			match enemy.kind:
				"stalker":
					draw_colored_polygon(PackedVector2Array([foe_center + Vector2(0, -17), foe_center + Vector2(15, 10), foe_center + Vector2(0, 17), foe_center + Vector2(-15, 10)]), Color("#6b315f"))
				"crawler":
					draw_rect(Rect2(foe_center - Vector2(18, 11), Vector2(36, 22)), Color("#4f395e"))
				"wisp":
					draw_circle(foe_center, CELL * 0.26, Color("#8c71d4"))
					draw_arc(foe_center, CELL * 0.29, 0.0, TAU, 16, Color("#dac8ff"), 2.0)
				"charger":
					var ink := Color("#803553")
					if enemy.state == "warning" and int(float(enemy.state_left) * 20.0) % 2 == 0:
						ink = Color("#ffcc86")
					elif enemy.state == "recovery":
						ink = Color("#544457")
					var heading: Vector2 = enemy.aim if enemy.state != "roam" else enemy.dir
					var side := heading.orthogonal()
					draw_colored_polygon(PackedVector2Array([foe_center + heading * 20, foe_center - heading * 12 + side * 14, foe_center - heading * 6, foe_center - heading * 12 - side * 14]), ink)
				"spitter":
					var ink := Color("#74409b")
					if enemy.state == "warning":
						ink = Color("#d398ee")
					draw_rect(Rect2(foe_center - Vector2(15, 14), Vector2(30, 28)), ink)
					draw_circle(foe_center + Vector2(enemy.aim) * 12, 5, Color("#e9ccff"))
				_:
					draw_circle(foe_center, CELL * 0.25, Color("#382b50"))
			draw_circle(foe_center + Vector2(-5, -2), 2.5, Color("#ffeca8"))
			draw_circle(foe_center + Vector2(5, -2), 2.5, Color("#ffeca8"))
			if effects.has("freeze"):
				var frost := Color("#a4e9ff")
				if float(effects.freeze) <= 1.0 and int(ceil(float(effects.freeze) * 12.0)) % 2 == 0:
					frost = Color("#ffffff")
				draw_arc(foe_center, 21.0, 0.0, TAU, 24, frost, 3.0)
	for shot in enemy_system.projectiles:
		var hostile := VIEW_ORIGIN + Vector2(shot.pos) * CELL - Vector2(camera_x, 0)
		if viewport.has_point(hostile):
			draw_circle(hostile, CELL * 0.12, Color("#9e50d3"))
			draw_circle(hostile, CELL * 0.055, Color("#f5dcff"))
	for shot in shots:
		var projectile := VIEW_ORIGIN + Vector2(shot.pos) * CELL - Vector2(camera_x, 0)
		if viewport.has_point(projectile):
			draw_circle(projectile, CELL * 0.10, Weapons.color_for(shot.get("kind", "basic")))

	if USE_SPLIT_HUD and phase == Phase.PLAYING:
		_draw_split_hud()


func _draw_split_hud() -> void:
	if USE_JUNGLE_V4:
		JungleV4.draw_hud(self, preset, campaign_level + 1, LEVELS.size(), seed, remaining, lives, dirty_count, active_weapon, weapon_remaining)
		_draw_effect_icons()
		_draw_theme_hint()
		return
	var font := ThemeDB.fallback_font
	var ink := Color("#e7ead6")
	var muted := Color("#9bad9a")
	var accent := Color("#a4d66b")
	var time_color := ink
	if remaining <= 10.0:
		time_color = JungleV4.clock_color(remaining, ink)
	elif remaining <= 15.0:
		time_color = Color("#efa45c")
	elif remaining <= 30.0:
		time_color = Color("#efd06c")
	# The board keeps its existing position and size.
	draw_rect(Rect2(128, 12, 768, 68), Color("#172d28"))
	draw_rect(Rect2(128, 78, 768, 2), Color("#466448"))
	draw_string(font, Vector2(148, 35), "LEVEL" if preset < 0 else "GENERATED", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, muted)
	draw_string(font, Vector2(148, 65), "%02d / %02d" % [campaign_level + 1, LEVELS.size()] if preset < 0 else "SEED %d" % seed, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, accent)
	draw_string(font, Vector2(480, 35), "TIME", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, muted)
	var seconds := maxi(0, ceili(remaining))
	var minutes := floori(float(seconds) / 60.0)
	draw_string(font, Vector2(480, 65), "%d:%02d" % [minutes, seconds % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, time_color)
	draw_string(font, Vector2(750, 35), "LIVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, muted)
	_draw_heart(Vector2(750, 48))
	draw_string(font, Vector2(782, 65), "× %d" % lives, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	# Icon-only weapon indicator; no persistent effect countdown.
	draw_rect(Rect2(128, 866, 768, 28), Color("#172d28"))
	draw_string(font, Vector2(144, 887), "TILES LEFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, muted)
	draw_string(font, Vector2(250, 888), str(dirty_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, accent)
	if preset < 0:
		JungleV4.draw_weapon_icon(self, active_weapon, weapon_remaining)
	_draw_effect_icons()
	_draw_theme_hint()


func _draw_theme_hint() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(720, 887), "%s  [T/Y]" % _jungle_theme_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#c6dbb1"))


func _draw_effect_icons() -> void:
	var index := 0
	for kind in ["speed", "barrier", "grip", "freeze", "reduced", "reverse"]:
		if not effects.has(kind):
			continue
		var center := Vector2(540 + index * 30, 880)
		draw_rect(Rect2(center - Vector2(12, 12), Vector2(24, 24)), Color("#355346"))
		if float(effects[kind]) > 3.0 or int(ceil(float(effects[kind]) * 6.0)) % 2 != 0:
			PickupArt.draw_orb(self, center, kind, 9.0)
		index += 1


func _draw_heart(origin: Vector2) -> void:
	var pattern := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
	for y in pattern.size():
		for x in pattern[y].length():
			if pattern[y][x] == "1":
				draw_rect(Rect2(origin + Vector2(x * 3, y * 3), Vector2(3, 3)), Color("#e97879"))


func _camera_x() -> float:
	var world_width := rows[0].length() * CELL
	return clampf(player_pos.x * CELL - VIEW_CELLS * CELL / 2.0, 0.0, maxf(0.0, world_width - VIEW_CELLS * CELL))
