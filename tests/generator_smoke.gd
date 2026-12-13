extends SceneTree

const Generator = preload("res://scripts/level_generator.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var board: Variant = load("res://scenes/graybox.tscn").instantiate()
	if board.get_script() == null:
		_fail("The game script did not compile.")
		return
	root.add_child(board)
	for preset in 3:
		for seed_value in 32:
			var seed_number := 4294967295 if seed_value == 31 else seed_value * 1234567
			var result: Dictionary = Generator.generate(seed_number, preset)
			if result.is_empty() or not Generator.verify(result.rows, result.spawn, result.witness):
				_fail("No certified route for preset %d seed %d" % [preset, seed_number])
				return
			if result.version != Generator.VERSION:
				_fail("Generated map must carry its seed-format version.")
				return
			if result != Generator.generate(seed_number, preset):
				_fail("Generator is not deterministic for preset %d seed %d" % [preset, seed_number])
				return
			if result.time <= result.witness.size() * Generator.STEP_SECONDS:
				_fail("The level timer is shorter than its route.")
				return
			if result.rows.size() != board.VIEW_CELLS or result.rows[0].length() <= board.VIEW_CELLS:
				_fail("Generated levels must keep a fixed visible height and scroll horizontally.")
				return
			for row in result.rows:
				for cell in row:
					if cell != "#" and cell != ".":
						_fail("Generated mode must contain only certified static tiles.")
						return
			board._load_generated(preset, seed_number)
			if not board.terrain.is_empty():
				_fail("Generated previews must not contain uncertified special terrain.")
				return
			if not board.enemy_system.portals.is_empty() or board.pickups.enabled or not board.pickups.active.is_empty() or not board.enemy_system.enemies.is_empty():
				_fail("Generated maps must not contain campaign-only enemies or items.")
				return
			board.phase = 1 # PLAYING
			for direction in result.witness:
				board._move(Vector2(direction), 1.0)
			if board.dirty_count != 0 or board.phase != 3: # WON
				_fail("The real game could not complete a certified level.")
				return
			board._reset_board()
			if board.dirty_count == 0 or board.seed != seed_number:
				_fail("Retry did not restore the generated level.")
				return
	board.phase = 0 # TITLE
	board.menu_index = 0
	board._unhandled_input(_pad(JOY_BUTTON_DPAD_DOWN))
	if board.menu_index != board.MENU.find("Enter level code"):
		_fail("Controller navigation must reach the level-code menu.")
		return
	board.menu_index = board.MENU.find("Play a seed")
	board._unhandled_input(_key(KEY_ENTER))
	if board.phase != 5: # SEED_ENTRY
		_fail("The seed screen must be accessible from the title menu.")
		return
	board._unhandled_input(_digit(KEY_4, 52))
	board._unhandled_input(_digit(KEY_2, 50))
	if board.seed_text != "42":
		_fail("Keyboard seed entry failed.")
		return
	board.seed_text = "4294967295"
	board._append_digit("1")
	if board.seed_text != "4294967295":
		_fail("Out-of-range seeds must be rejected.")
		return
	board._unhandled_input(_key(KEY_BACKSPACE))
	if board.phase != 0:
		_fail("Back must leave the seed screen.")
		return
	board._unhandled_input(_key(KEY_ENTER))
	board._unhandled_input(_pad(JOY_BUTTON_A)) # keypad starts on 1
	board.keypad_index = 11 # PLAY
	board._unhandled_input(_pad(JOY_BUTTON_A))
	if board.phase != 1 or board.seed != 1 or board.preset != 1:
		_fail("Controller keypad must start the requested seed.")
		return
	print("PASS: 96 seeds across three presets, deterministic and winnable in-game; seed entry")
	quit(0)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _digit(code: Key, unicode_value: int) -> InputEventKey:
	var event := _key(code)
	event.unicode = unicode_value
	return event


func _pad(code: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = true
	return event


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
