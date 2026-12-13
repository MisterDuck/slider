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
	# Compare partial edge updates with a fresh full composition at each fade.
	var updates: Array[Dictionary] = [{}, {Vector2i(1, 2): 0.25}, {Vector2i(1, 2): 0.75, Vector2i(2, 1): 0.5}, {Vector2i(2, 3): 1.0}, {}]
	for state in updates:
		var incremental := renderer.texture_for(organic, rows, state, cell, 0.0).get_image()
		var reference := Art.new().texture_for(organic, rows, state, cell, 0.0).get_image()
		if incremental.get_data() != reference.get_data():
			_fail("Partial scenery update differs from full composition.")
			return
	var completed := renderer.texture_for(organic, rows, {}, cell, 1.0).get_image()
	var completed_reference := Art.new().texture_for(organic, rows, {}, cell, 1.0).get_image()
	if completed.get_data() != completed_reference.get_data():
		_fail("Victory scenery transition must rebuild the full texture.")
		return
	# World-aligned edge variation must continue across tile seams and remain bounded.
	for side in range(4):
		var prev_cell := Vector2i(2, 3)
		var next_cell := prev_cell + (Vector2i.DOWN if side < 2 else Vector2i.RIGHT)
		var end_pixel := Vector2i(16, 31) if side < 2 else Vector2i(31, 16)
		var start_pixel := Vector2i(16, 0) if side < 2 else Vector2i(0, 16)
		if absf(Art.edge_wave(prev_cell, end_pixel, side) - Art.edge_wave(next_cell, start_pixel, side)) > 0.20:
			_fail("Organic edge wave must not jump at a tile seam.")
			return
	var outside: Array[int] = [-2, -1, -1, -1]
	for y in range(32):
		if Art.outer_alpha(outside, Vector2i(8, y), cell) != 1.0:
			_fail("Perimeter fade must remain within eight native pixels.")
			return
	# The final wall alpha must equal the exterior silhouette, not the union
	# of two independently faded layers.
	var boundary_cell := Vector2i(0, 0)
	var boundary_states := Art.side_states(rows, {}, boundary_cell)
	var boundary_image := renderer.texture_for(organic, rows, {}, boundary_cell, 0.0).get_image()
	for y in range(32):
		for x in range(32):
			var expected := Art.outer_alpha(boundary_states, Vector2i(x, y), boundary_cell)
			if absf(boundary_image.get_pixel(x, y).a - expected) > 0.004:
				_fail("Composite perimeter alpha must follow the single exterior mask.")
				return
	var shadow := renderer.contact_shadow_for(Art.art_origin(rows, cell))
	var has_shadow := false
	for y in range(32):
		for x in range(32):
			var shade := shadow[y * 32 + x]
			has_shadow = has_shadow or shade > 0.01
			if shade < 0.0 or shade > 0.231 or ((x == 0 or x == 31 or y == 0 or y == 31) and shade != 0.0):
				_fail("Contact shadows must be bounded and fade at cell edges.")
				return
	if not has_shadow:
		_fail("Expected artwork-derived contact shading.")
		return
	print("PASS: integrated scenery atlas, floor matching, shadow core and true outer edge")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
