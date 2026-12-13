extends Node2D
## First playable: grid movement, tile cleaning, timer, and keyboard/gamepad flow.

const CELL := 44
const ORIGIN := Vector2i(172, 132)
const STEP_INTERVAL := 0.11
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

enum Phase { TITLE, PLAYING, PAUSED, WON, LOST }

var phase: Phase = Phase.TITLE
var player := Vector2i(1, 1)
var facing := Vector2i.RIGHT
var clean_cells: Dictionary = {}
var dirty_count := 0
var remaining := START_TIME
var step_cooldown := 0.0
var last_direction := Vector2i.ZERO
var hud: Label


func _ready() -> void:
	_setup_input()
	hud = Label.new()
	hud.position = Vector2(172, 55)
	hud.add_theme_font_size_override("font_size", 23)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	_reset_board()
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
	facing = Vector2i.RIGHT
	clean_cells.clear()
	dirty_count = 0
	for y in MAP.size():
		for x in MAP[y].length():
			if MAP[y][x] == ".":
				dirty_count += 1
	remaining = START_TIME
	step_cooldown = 0.0
	last_direction = Vector2i.ZERO
	# The spawn cell is initially clean; subsequent visits never count twice.
	_paint(player)


func _paint(cell: Vector2i) -> void:
	if MAP[cell.y][cell.x] == "." and not clean_cells.has(cell):
		clean_cells[cell] = true
		dirty_count -= 1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") and not event.is_echo():
		if phase == Phase.TITLE or phase == Phase.WON or phase == Phase.LOST:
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
		if phase == Phase.PLAYING or phase == Phase.PAUSED:
			_reset_board()
			phase = Phase.PLAYING
			_update_hud()
			queue_redraw()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		phase = Phase.LOST
		_update_hud()
		return
	step_cooldown = maxf(0.0, step_cooldown - delta)
	var direction := _direction()
	if direction == Vector2i.ZERO:
		last_direction = Vector2i.ZERO
	else:
		if direction != last_direction:
			step_cooldown = 0.0
		last_direction = direction
		if step_cooldown <= 0.0:
			_step(direction)
			step_cooldown = STEP_INTERVAL
	_update_hud()


func _direction() -> Vector2i:
	var x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var y := Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	if absf(x) < 0.35 and absf(y) < 0.35:
		return Vector2i.ZERO
	if absf(x) >= absf(y):
		return Vector2i.RIGHT if x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if y > 0.0 else Vector2i.UP


func _step(direction: Vector2i) -> void:
	facing = direction
	var next := player + direction
	if next.y < 0 or next.y >= MAP.size() or next.x < 0 or next.x >= MAP[0].length():
		return
	if MAP[next.y][next.x] == "#":
		return
	player = next
	_paint(player)
	if dirty_count == 0:
		phase = Phase.WON
	queue_redraw()


func _update_hud() -> void:
	match phase:
		Phase.TITLE:
			hud.text = "UNTITLED TILE GAME   |   Enter / A: start"
		Phase.PLAYING:
			hud.text = "Dirty: %d   Time: %d\nWASD / Arrows / Stick / D-pad     Esc / Start: pause" % [dirty_count, ceili(remaining)]
		Phase.PAUSED:
			hud.text = "PAUSED   |   Esc / Start: resume   R / X: restart"
		Phase.WON:
			hud.text = "ALL TILES CLEAN!   |   Enter / A: replay"
		Phase.LOST:
			hud.text = "TIME UP   |   Enter / A: retry"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960, 720)), Color("#101c26"))
	for y in MAP.size():
		for x in MAP[y].length():
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(ORIGIN + cell * CELL), Vector2(CELL - 2, CELL - 2))
			if MAP[y][x] == "#":
				draw_rect(rect, Color("#304454"))
			elif clean_cells.has(cell):
				draw_rect(rect, Color("#8cd5a5"))
			else:
				draw_rect(rect, Color("#dd876f"))
	var center := Vector2(ORIGIN + player * CELL) + Vector2(CELL / 2.0, CELL / 2.0)
	draw_circle(center, CELL * 0.34, Color("#f7db76"))
	draw_line(center, center + Vector2(facing) * CELL * 0.28, Color("#354052"), 4.0)
