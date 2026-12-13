extends RefCounted
## Pure weapon patterns and swept tile-boundary impact queries.
const KINDS := ["basic", "triple", "four", "eight", "bouncing"]
const DURATION := 20.0
const TRIPLE_SPREAD_DEGREES := 25.0 # per side; provisional playtest tuning
const MAX_BOUNCES := 5


static func volley(kind: String, facing: Vector2) -> Array[Vector2]:
	var heading := facing.normalized() if facing != Vector2.ZERO else Vector2.RIGHT
	var directions: Array[Vector2] = []
	match kind:
		"triple":
			var spread := deg_to_rad(TRIPLE_SPREAD_DEGREES)
			directions.assign([heading.rotated(-spread), heading, heading.rotated(spread)])
		"four":
			directions.assign([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT])
		"eight":
			for i in range(8):
				directions.append(Vector2.from_angle(i * PI / 4.0))
		_:
			directions.append(heading)
	return directions


static func color_for(kind: String) -> Color:
	match kind:
		"triple":
			return Color("#91dcff")
		"four":
			return Color("#b7ee83")
		"eight":
			return Color("#ffa7df")
		"bouncing":
			return Color("#ffc36a")
	return Color("#fff6e7")


static func _tile(rows: Array[String], cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return ""
	return rows[cell.y][cell.x]


static func _cell(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x), floori(pos.y))


static func _impact(tile: String, fraction: float, flip_x: bool, flip_y: bool) -> Dictionary:
	if tile != "#" and tile != "":
		return {}
	return {"fraction": clampf(fraction, 0.0, 1.0), "flip_x": flip_x, "flip_y": flip_y, "boundary": tile == ""}


# Caller sweeps at <= 0.08 tile per step. Each axis can cross at most
# one cell boundary; evaluate crossings in order rather than assuming
# the diagonal destination tells us the surface normal.
static func wall_impact(rows: Array[String], start: Vector2, finish: Vector2) -> Dictionary:
	var origin := _cell(start)
	var end := _cell(finish)
	var step := end - origin
	var offset := finish - start
	if step == Vector2i.ZERO:
		return _impact(_tile(rows, end), 0.0, true, true)
	var tx := INF
	var ty := INF
	if step.x != 0:
		var edge := float(origin.x + (1 if step.x > 0 else 0))
		tx = (edge - start.x) / offset.x
	if step.y != 0:
		var edge := float(origin.y + (1 if step.y > 0 else 0))
		ty = (edge - start.y) / offset.y
	if step.x != 0 and step.y != 0 and absf(tx - ty) <= 0.00001:
		var side_x := _tile(rows, origin + Vector2i(step.x, 0))
		var side_y := _tile(rows, origin + Vector2i(0, step.y))
		var diagonal := _tile(rows, end)
		if side_x == "" or side_y == "" or diagonal == "":
			return _impact("", tx, true, true)
		var block_x := side_x == "#"
		var block_y := side_y == "#"
		if block_x or block_y:
			return _impact("#", tx, block_x, block_y)
		return _impact(diagonal, tx, true, true)
	if tx < ty:
		var first := _impact(_tile(rows, origin + Vector2i(step.x, 0)), tx, true, false)
		if not first.is_empty():
			return first
		if step.y != 0:
			return _impact(_tile(rows, end), ty, false, true)
	else:
		var first := _impact(_tile(rows, origin + Vector2i(0, step.y)), ty, false, true)
		if not first.is_empty():
			return first
		if step.x != 0:
			return _impact(_tile(rows, end), tx, true, false)
	return {}
