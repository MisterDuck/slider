extends Node2D
## Graybox campaign + certified seeded levels; art/menus are temporary.

const Generator = preload("res://scripts/level_generator.gd")
const Rules = preload("res://scripts/tile_rules.gd")

const CELL := 44
const ORIGIN := Vector2i(172, 132)
const SPEED := 6.0 # Tile widths per second.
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

const MENU := ["Handcrafted level", "Generated: small", "Generated: medium", "Generated: large", "Play a seed"]
const KEYPAD := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", "PLAY"]
enum Phase { TITLE, PLAYING, PAUSED, WON, LOST, SEED_ENTRY }

var phase: Phase = Phase.TITLE
var menu_index := 0
var keypad_index := 0
var seed_text := ""
var seed_preset := 1
var generation_error := ""
var preset := -1 # -1 = fixed level
var seed := 0
var rows: Array[String] = []
var level_time := START_TIME
var player := Vector2i(1, 1)
var player_pos := Vector2(1.5, 1.5)
var facing := Vector2i.RIGHT
var clean_cells: Dictionary = {}
var dirty_count := 0
var remaining := START_TIME
var travel_direction := Vector2i.ZERO
var hud: Label


func _ready() -> void:
	_setup_input()
	hud = Label.new()
	hud.position = Vector2(172, 55)
	hud.add_theme_font_size_override("font_size", 23)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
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
	_bind_key("pause", KEY_ESCAPE)
	_bind_key("restart", KEY_R)
	_bind_key("back", KEY_BACKSPACE)
	_bind_pad("move_left", JOY_BUTTON_DPAD_LEFT)
	_bind_pad("move_right", JOY_BUTTON_DPAD_RIGHT)
	_bind_pad("move_up", JOY_BUTTON_DPAD_UP)
	_bind_pad("move_down", JOY_BUTTON_DPAD_DOWN)
	_bind_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_bind_pad("confirm", JOY_BUTTON_A)
	_bind_pad("pause", JOY_BUTTON_START)
	_bind_pad("restart", JOY_BUTTON_X)
	_bind_pad("back", JOY_BUTTON_B)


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
	facing = Vector2i.RIGHT
	clean_cells.clear()
	dirty_count = 0
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == ".":
				dirty_count += 1
	remaining = level_time
	travel_direction = Vector2i.ZERO
	# The spawn cell is initially clean; subsequent visits never count twice.
	_paint_overlap()


func _paint_overlap() -> void:
	dirty_count -= Rules.paint_overlaps(rows, player_pos, clean_cells)
	if dirty_count == 0 and phase == Phase.PLAYING:
		phase = Phase.WON


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if phase == Phase.SEED_ENTRY:
		_seed_input(event)
		return
	if phase == Phase.TITLE and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		menu_index = posmod(menu_index + (-1 if event.is_action_pressed("move_up") else 1), MENU.size())
		_update_hud()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("confirm") and not event.is_echo():
		if phase == Phase.TITLE:
			if menu_index == 4:
				seed_text = ""
				seed_preset = 1
				keypad_index = 0
				phase = Phase.SEED_ENTRY
			elif menu_index == 0:
				_load_fixed()
				phase = Phase.PLAYING
			else:
				phase = Phase.PLAYING if _load_generated(menu_index - 1, randi()) else Phase.TITLE
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif phase == Phase.WON or phase == Phase.LOST or phase == Phase.PAUSED:
			_reset_board()
			phase = Phase.PLAYING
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
		if phase == Phase.WON or phase == Phase.LOST or phase == Phase.PLAYING or phase == Phase.PAUSED:
			if preset >= 0:
				phase = Phase.PLAYING if _load_generated(preset, randi()) else Phase.TITLE
			else:
				_reset_board()
				phase = Phase.PLAYING
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("back") and not event.is_echo():
		if phase == Phase.PAUSED or phase == Phase.WON or phase == Phase.LOST:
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


func _append_digit(digit: String) -> void:
	var candidate := seed_text + digit
	if candidate.length() <= 10 and candidate.to_int() <= 4294967295:
		seed_text = candidate


func _load_fixed() -> void:
	preset = -1
	seed = 0
	level_time = START_TIME
	rows.clear()
	for row in MAP:
		rows.append(row)
	_reset_board()


func _load_generated(next_preset: int, next_seed: int) -> bool:
	var result: Dictionary = Generator.generate(next_seed, next_preset)
	if result.is_empty():
		generation_error = "Map generation failed. Try another seed."
		return false
	generation_error = ""
	preset = next_preset
	seed = next_seed
	rows = result.rows
	level_time = result.time
	_reset_board()
	return true


func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		phase = Phase.LOST
		_update_hud()
		return
	var direction := _direction()
	if direction != Vector2i.ZERO:
		_move_input(direction, SPEED * delta)
	_update_hud()


func _direction() -> Vector2i:
	var x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y := Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	if absf(x) < 0.35 and absf(y) < 0.35:
		return Vector2i.ZERO
	if absf(x) >= absf(y):
		return Vector2i.RIGHT if x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if y > 0.0 else Vector2i.UP


func _move_input(direction: Vector2i, distance: float) -> void:
	# When turning mid-cell, coast to the next center first so the turn is not missed.
	if travel_direction != Vector2i.ZERO and travel_direction.x * direction.x + travel_direction.y * direction.y == 0:
		var axis := player_pos.x if travel_direction.x != 0 else player_pos.y
		var center := floorf(axis) + 0.5
		if absf(axis - center) > 0.07:
			if (axis - center) * (travel_direction.x + travel_direction.y) > 0.0:
				center += float(travel_direction.x + travel_direction.y)
			var to_center := absf(center - axis)
			var used := minf(distance, to_center)
			_move(travel_direction, used)
			distance -= used
			if distance <= 0.0 or absf((player_pos.x if travel_direction.x != 0 else player_pos.y) - center) > 0.07:
				return
	travel_direction = direction
	_move(direction, distance)


func _move(direction: Vector2i, distance: float) -> void:
	# Sweep at sub-tile increments: painting happens on partial overlap, not tile centers.
	facing = direction
	var left := distance
	while left > 0.00001 and phase != Phase.WON:
		var step_size := minf(left, Rules.MAX_SWEEP)
		var candidate := player_pos + Vector2(direction) * step_size
		if not Rules.can_occupy(rows, candidate):
			break
		player_pos = candidate
		player = Vector2i(floori(player_pos.x), floori(player_pos.y))
		_paint_overlap()
		left -= step_size
	queue_redraw()


func _update_hud() -> void:
	match phase:
		Phase.TITLE:
			hud.text = "UNTITLED TILE GAME\nW / S or D-pad / Stick: choose    Enter / A: start\n"
			for i in MENU.size():
				hud.text += "\n%s %s" % [">" if i == menu_index else " ", MENU[i]]
			if not generation_error.is_empty():
				hud.text += "\n" + generation_error
		Phase.SEED_ENTRY:
			hud.text = "PLAY A SEED   |   %s\nStart: change size   B / Backspace: menu\nSeed (0–4294967295): %s\n" % [["Small", "Medium", "Large"][seed_preset], seed_text]
			for i in KEYPAD.size():
				if i % 3 == 0:
					hud.text += "\n"
				hud.text += "  %s%-5s" % [">" if i == keypad_index else " ", KEYPAD[i]]
		Phase.PLAYING:
			hud.text = "Dirty: %d   Time: %d%s\nWASD / Arrows / Stick / D-pad    Esc / Start: pause" % [dirty_count, ceili(remaining), "   Seed: %d" % seed if preset >= 0 else ""]
		Phase.PAUSED:
			hud.text = "PAUSED   |   Esc / Start: resume   Enter / A: retry\nR / X: new seed (generated)    Backspace / B: menu"
		Phase.WON:
			hud.text = "ALL TILES CLEAN!%s   |   Enter / A: retry\nR / X: new seed (generated)    Backspace / B: menu" % ["   Seed: %d" % seed if preset >= 0 else ""]
		Phase.LOST:
			hud.text = "TIME UP%s   |   Enter / A: retry\nR / X: new seed (generated)    Backspace / B: menu" % ["   Seed: %d" % seed if preset >= 0 else ""]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 720)), Color("#101c26"))
	if phase == Phase.TITLE or phase == Phase.SEED_ENTRY:
		return
	var tile_size := 44 if preset < 0 else 36
	var origin := ORIGIN if preset < 0 else Vector2i((960 - rows[0].length() * tile_size) / 2, 170)
	for y in rows.size():
		for x in rows[y].length():
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(origin + cell * tile_size), Vector2(tile_size - 2, tile_size - 2))
			if rows[y][x] == "#":
				draw_rect(rect, Color("#304454"))
			elif clean_cells.has(cell):
				draw_rect(rect, Color("#8cd5a5"))
			else:
				draw_rect(rect, Color("#dd876f"))
	var center := Vector2(origin) + player_pos * tile_size
	draw_circle(center, tile_size * Rules.PLAYER_RADIUS, Color("#f7db76"))
	draw_line(center, center + Vector2(facing) * tile_size * 0.28, Color("#354052"), 4.0)
