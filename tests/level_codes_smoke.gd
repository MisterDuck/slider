extends SceneTree
## Four-character access codes select levels, not saved-game state.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("The game scene script did not compile.")
		return
	root.add_child(game)
	var seen: Dictionary = {}
	for index in range(game.LEVELS.size()):
		var code: String = game.LEVEL_CODES[index]
		if code.length() != 4 or seen.has(code):
			_fail("Every accessible level needs a unique four-character code.")
			return
		for letter in code:
			if not game.CODE_ALPHABET.contains(letter):
				_fail("Level codes must be uppercase alphanumeric.")
				return
		seen[code] = true
	game._load_campaign(0)
	game.phase = 3 # WON
	game._update_hud()
	if not game.hud.text.contains(game.LEVEL_CODES[1]):
		_fail("Clearing level one must show the code for level two.")
		return
	game._load_campaign(game.LEVELS.size() - 1)
	game.phase = 3
	game._update_hud()
	if not game.hud.text.contains("campaign complete") or game.hud.text.contains("Next level code"):
		_fail("The final level must not display a nonexistent next-level code.")
		return
	game.phase = 0 # TITLE
	game.menu_index = game.MENU.find("Enter level code")
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 8: # CODE_ENTRY
		_fail("Code entry must be reachable from the title screen.")
		return
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 8 or game.code_error.is_empty():
		_fail("Submitting an incomplete code must show an error.")
		return
	game.code_text = "AAAA"
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 8 or game.code_error != "Invalid level code.":
		_fail("Unknown codes must not start a level.")
		return
	game._unhandled_input(_pad(JOY_BUTTON_B))
	game._unhandled_input(_key(KEY_ENTER))
	for character in "g7km":
		game._unhandled_input(_typed(character))
	if game.code_text != game.LEVEL_CODES[1]:
		_fail("Keyboard entry should accept lower case and normalize to upper case.")
		return
	game.lives = 1
	game._unhandled_input(_key(KEY_ENTER))
	if game.phase != 1 or game.campaign_level != 1 or game.lives != game.RUN_LIVES or not game.shots.is_empty():
		_fail("A code must start at its level with three lives and no active ability.")
		return
	game.phase = 0
	game.menu_index = game.MENU.find("Enter level code")
	game._unhandled_input(_pad(JOY_BUTTON_A))
	for character in game.LEVEL_CODES[2]:
		game.code_index = game.CODE_ALPHABET.find(character)
		game._unhandled_input(_pad(JOY_BUTTON_A))
	game.code_index = game.CODE_ALPHABET.length() + 1 # PLAY
	game._unhandled_input(_pad(JOY_BUTTON_A))
	if game.phase != 1 or game.campaign_level != 2 or game.lives != game.RUN_LIVES:
		_fail("The controller keypad must launch a fresh run at the entered level.")
		return
	game.code_text = game.LEVEL_CODES[0]
	game.lives = 1
	game._start_code()
	if game.phase != 1 or game.campaign_level != 0 or game.lives != 3:
		_fail("Level one code must also start a fresh run.")
		return
	print("PASS: unique level codes, win display, invalid input, keyboard/controller fresh starts")
	quit(0)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _typed(character: String) -> InputEventKey:
	var event := _key(KEY_NONE)
	event.unicode = character.unicode_at(0)
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
