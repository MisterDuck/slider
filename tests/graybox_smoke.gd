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
	board._move(Vector2i.RIGHT, 0.55)
	if board.dirty_count != first_count:
		_fail("A brief overlap below the threshold must not paint a tile.")
		return
	board._move(Vector2i.RIGHT, 0.05)
	if board.dirty_count != first_count - 1:
		_fail("Crossing the overlap threshold must paint without reaching the tile center.")
		return
	board._move(Vector2i.LEFT, 0.6)
	board._move(Vector2i.RIGHT, 0.6)
	if board.dirty_count != first_count - 1:
		_fail("Revisiting a painted tile must not change the count.")
		return
	board._reset_board()
	board.phase = 1
	board._move(Vector2i.LEFT, 1.0)
	if board.dirty_count != first_count or board.player_pos.x < 1.33:
		_fail("A wall must stop the player without painting behind it.")
		return
	board._reset_board()
	board.phase = 1
	var visited: Dictionary = {}
	var route: Array[Vector2i] = []
	_build_route(board, board.player, visited, route)
	for direction in route:
		board._move(direction, 1.0)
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
	print("PASS: partial-overlap threshold, wall collision, map completion, restart, pause, timeout")
	quit(0)


func _build_route(board: Node, cell: Vector2i, visited: Dictionary, route: Array[Vector2i]) -> void:
	visited[cell] = true
	for direction in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var next: Vector2i = cell + direction
		if next.y < 0 or next.y >= board.MAP.size() or next.x < 0 or next.x >= board.MAP[0].length():
			continue
		if board.MAP[next.y][next.x] == "#" or visited.has(next):
			continue
		route.append(direction)
		_build_route(board, next, visited, route)
		route.append(-direction)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
