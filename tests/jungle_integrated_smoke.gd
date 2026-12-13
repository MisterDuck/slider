extends SceneTree
const Art = preload("res://art/jungle/integrated/scenery_renderer.gd")
const Organic = preload("res://art/jungle/living_floor/organic_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Art.ATLAS.get_size() != Vector2(512, 384):
		_fail("Unexpected foliage atlas dimensions.")
		return
	var rows: Array[String] = ["######", "#....#", "#.##.#", "#....#", "######"]
	var cell := Vector2i(2, 2)
	var sides := Art.side_states(rows, {Vector2i(1, 2): 1.0}, cell)
	if sides != [4, -1, 0, 0]:
		_fail("Substrate must distinguish restored floor, gray floor and walls.")
		return
	var gray := Color(0.5, 0.5, 0.5)
	var live := Color(0.3, 0.6, 0.35)
	var edge := Art.substrate(gray, live, sides, Vector2i(0, 16), 0.0)
	var core := Art.substrate(gray, live, sides, Vector2i(16, 16), 0.0)
	if edge.g <= core.g or absf(edge.g - live.g) > 0.05:
		_fail("Obstacle edge must approach adjacent floor; core stays dark.")
		return
	var outer := Art.side_states(rows, {}, Vector2i(0, 0))
	if Art.outer_alpha(outer, Vector2i(0, 0)) >= 0.1 or Art.outer_alpha(outer, Vector2i(16, 16)) != 1.0:
		_fail("Only true outer boundary should fade into backdrop.")
		return
	var renderer := Art.new()
	var organic := Organic.new()
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			if rows[y][x] != "#":
				continue
			var p := Vector2i(x, y)
			var origin := Art.art_origin(rows, p)
			if origin.x < 0 or origin.x + 32 > 512 or origin.y < 0 or origin.y + 64 > 384:
				_fail("Foliage source outside atlas.")
				return
			var texture := renderer.texture_for(organic, rows, {}, p, 0.0)
			if texture.get_size() != Vector2(32, 32):
				_fail("Integrated wall must retain cell geometry.")
				return
	print("PASS: integrated scenery atlas, floor matching, shadow core and true outer edge")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
