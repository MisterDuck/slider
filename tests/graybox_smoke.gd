extends SceneTree
## Run: godot --headless --path . --script res://tests/graybox_smoke.gd


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var board: Variant = load("res://scenes/graybox.tscn").instantiate()
	if board.get_script() == null:
		_fail("The game script did not compile or attach to the scene.")
		return
	root.add_child(board)
	if board.dirty_count <= 0:
		_fail("The initial board must contain dirty tiles.")
		return
	var first_count: int = board.dirty_count
	board.phase = 1 # PLAYING
	board._move(Vector2.RIGHT, 0.55)
	if board.dirty_count != first_count:
		_fail("A brief overlap below the threshold must not paint a tile.")
		return
	board._move(Vector2.RIGHT, 0.05)
	if board.dirty_count != first_count - 1:
		_fail("Crossing the overlap threshold must paint without reaching the tile center.")
		return
	board._move(Vector2.LEFT, 0.6)
	board._move(Vector2.RIGHT, 0.6)
	if board.dirty_count != first_count - 1:
		_fail("Revisiting a painted tile must not change the count.")
		return
	board._reset_board()
	board.phase = 1
	board._move(Vector2.LEFT, 1.0)
	if board.dirty_count != first_count or board.player_pos.x < 1.33:
		_fail("A wall must stop the player without painting behind it.")
		return
	board._reset_board()
	board.phase = 1
	Input.action_press("move_right")
	Input.action_press("move_down")
	board._physics_process(0.25)
	Input.action_release("move_right")
	Input.action_release("move_down")
	if absf(board.player_pos.distance_to(Vector2(1.5, 1.5)) - 1.0) > 0.01 or board.player_pos.x <= 1.5 or board.player_pos.y <= 1.5:
		_fail("Diagonal input must move in both axes without a speed boost.")
		return
	var blocked_rows: Array[String] = ["#####", "#.###", "##..#", "#...#", "#####"]
	board.rows = blocked_rows
	board._reset_board()
	board.phase = 1
	var blocked_count: int = board.dirty_count
	board._move(Vector2(1, 1), 1.4)
	if board.player_pos.distance_to(Vector2(1.5, 1.5)) >= 0.3 or board.dirty_count != blocked_count:
		_fail("Diagonal movement must not cut between blocked corners.")
		return
	var slide_rows: Array[String] = ["#####", "#..##", "##..#", "#...#", "#####"]
	board.rows = slide_rows
	board._reset_board()
	board.phase = 1
	board._move(Vector2(1, 1), 0.8)
	if board.player_pos.x <= 1.9 or board.player_pos.y >= 1.67:
		_fail("Diagonal movement should slide along a wall when one axis is open.")
		return
	board._load_fixed()
	board.phase = 1
	var visited: Dictionary = {}
	var route: Array[Vector2i] = []
	_build_route(board, board.player, visited, route)
	for direction in route:
		board._move(Vector2(direction), 1.0)
	if board.dirty_count != 0 or board.phase != 3: # WON
		_fail("A route through all traversable cells must win the level.")
		return
	board._reset_board()
	if board.dirty_count != first_count:
		_fail("Restart must restore the initial dirty count.")
		return
	board.phase = 2 # PAUSED
	board._physics_process(5.0)
	if board.remaining != board.START_TIME:
		_fail("Pause must freeze the timer.")
		return
	board.phase = 1
	board._physics_process(board.START_TIME)
	if board.phase != 4: # LOST
		_fail("The timer must end the active level.")
		return
	print("PASS: overlap threshold, diagonal speed/corners, map completion, restart, pause, timeout")
	quit(0)


func _build_route(board: Node, cell: Vector2i, visited: Dictionary, route: Array[Vector2i]) -> void:
	visited[cell] = true
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var next: Vector2i = cell + direction
		if next.y < 0 or next.y >= board.rows.size() or next.x < 0 or next.x >= board.rows[0].length():
			continue
		if board.rows[next.y][next.x] == "#" or visited.has(next):
			continue
		route.append(direction)
		_build_route(board, next, visited, route)
		route.append(-direction)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
