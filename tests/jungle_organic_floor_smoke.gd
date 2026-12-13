extends SceneTree
const Art = preload("res://art/jungle/living_floor/organic_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array[String] = ["#####", "#...#", "#...#", "#...#", "#####"]
	var center := Vector2i(2, 2)
	var clean := {center: true}
	var fades := {center: 1.0}
	if Art.join_key(rows, clean, fades, center) != 0:
		_fail("Isolated restored tile must have all exposed edges.")
		return
	var key := Art.join_key(rows, clean, fades, center)
	if Art.mask_alpha(center, Vector2i(0, 16), key) > 0.01 or Art.mask_alpha(center, Vector2i(16, 16), key) < 0.99:
		_fail("Isolated cell must have a colored center and irregular gray margin.")
		return
	# The rounded profile trims exposed convex corners but preserves the
	# straight side profiles and the opaque interior used by the cache.
	if Art.rounded_corner_alpha(1.0, 1.0, 4.0) >= 0.5 or Art.rounded_corner_alpha(4.0, 1.0, 4.0) != 1.0 or Art.rounded_corner_alpha(1.8, 1.8, 4.0) != 1.0:
		_fail("Rounded corner must soften the tip without changing the interior or straight sides.")
		return
	for y in range(Art.MASK_BORDER, Art.NATIVE - Art.MASK_BORDER):
		for x in range(Art.MASK_BORDER, Art.NATIVE - Art.MASK_BORDER):
			if Art.mask_alpha(center, Vector2i(x, y), 0) != 1.0:
				_fail("Rounded exposed corners must preserve the cached opaque center.")
				return
	# Check all four diagonal-only joins, gradual closure and untouched
	# side midpoints. The opposite cell must meet at the same corner.
	for i in range(4, 8):
		var direction := Art.DIRS[i]
		var diagonal := center + direction
		var corner := Vector2i(0 if direction.x < 0 else 31, 0 if direction.y < 0 else 31)
		var opposite := Vector2i(31, 31) - corner
		var midpoint := Vector2i(corner.x, 16)
		var isolated := Art.mask_alpha(center, corner, key)
		clean[diagonal] = true
		fades[diagonal] = 0.5
		var partial := Art.mask_alpha(center, corner, Art.join_key(rows, clean, fades, center))
		fades[diagonal] = 1.0
		var diagonal_key := Art.join_key(rows, clean, fades, center)
		if partial <= isolated or Art.mask_alpha(center, corner, diagonal_key) < 0.99:
			_fail("Diagonal corner must fill gradually and connect at full restoration.")
			return
		if Art.mask_alpha(diagonal, opposite, Art.join_key(rows, clean, fades, diagonal)) < 0.99:
			_fail("Both diagonal floor corners must connect.")
			return
		if Art.USE_BROAD_DIAGONAL_JOINS:
			# Both shoulders extend eight native pixels along the incident
			# edges, not merely the original three-pixel narrow corner tip.
			for offset in range(8):
				var shoulder_x := corner - Vector2i(direction.x * offset, 0)
				var shoulder_y := corner - Vector2i(0, direction.y * offset)
				if Art.mask_alpha(center, shoulder_x, diagonal_key) < 0.99 or Art.mask_alpha(center, shoulder_y, diagonal_key) < 0.99:
					_fail("Diagonal connection must have broad colored shoulders.")
					return
		if Art.mask_alpha(center, midpoint, diagonal_key) != Art.mask_alpha(center, midpoint, key):
			_fail("Diagonal bridge must not change the unrelated side midpoint.")
			return
		clean.erase(diagonal)
		fades.erase(diagonal)
	# Each gray corner bridges two real restored side-neighbors; neither
	# donor alone, non-floor scenery, nor a diagonal-only donor qualifies.
	for corner_index in range(4):
		var d := Art.DIRS[corner_index + 4]
		var h := center + Vector2i(d.x, 0)
		var v := center + Vector2i(0, d.y)
		var pair := {h: true, v: true}
		var pair_fades := {h: 1.0, v: 1.0}
		if Art.corner_bleed_strength(rows, pair, pair_fades, center, corner_index) != 1.0 or pair.has(center):
			_fail("Gray corner must bridge the restored pair without activating the target.")
			return
		var opposite_corner := 3 - corner_index
		if Art.corner_bleed_strength(rows, pair, pair_fades, center, opposite_corner) != 0.0:
			_fail("Unrelated gray corner must not receive a bridge.")
			return
		pair_fades[v] = 0.5
		var strength := Art.corner_bleed_strength(rows, pair, pair_fades, center, corner_index)
		if strength <= 0.0 or strength >= 1.0:
			_fail("Corner bleed must follow the weaker donor fade.")
			return
		pair.erase(v)
		if Art.corner_bleed_strength(rows, pair, pair_fades, center, corner_index) != 0.0:
			_fail("One restored donor must not create a corner bridge.")
			return
		var corner_pixel := Vector2i(0 if d.x < 0 else 31, 0 if d.y < 0 else 31)
		if Art.corner_bleed_alpha(center, corner_pixel, corner_index) < 0.99:
			_fail("The shared intersection must be fully connected.")
			return
		for y in range(32):
			for x in range(32):
				var pixel := Vector2i(x, y)
				var delta := pixel - Art.corner_bleed_origin(corner_index)
				if (delta.x < 0 or delta.y < 0 or delta.x >= Art.BLEED_SIZE or delta.y >= Art.BLEED_SIZE) and Art.corner_bleed_alpha(center, pixel, corner_index) != 0.0:
					_fail("Corner bleed must remain in its small corner patch.")
					return
	# Non-floor donors or targets never qualify, even if supplied as clean.
	var blocked_donor_rows: Array[String] = ["#####", "#.#.#", "#...#", "#...#", "#####"]
	var top := center + Vector2i.UP
	var left := center + Vector2i.LEFT
	if Art.corner_bleed_strength(blocked_donor_rows, {top: true, left: true}, {top: 1.0, left: 1.0}, center, 0) != 0.0:
		_fail("Wall must not supply corner color.")
		return
	if Art.corner_bleed_strength(rows, {}, {}, Vector2i.ZERO, 3) != 0.0:
		_fail("Non-floor target must not receive corner color.")
		return
	var wall_rows: Array[String] = ["#####", "#...#", "#...#", "#..##", "#####"]
	if Art.mask_alpha(center, Vector2i(31, 31), Art.join_key(wall_rows, clean, fades, center)) > 0.01:
		_fail("Diagonal wall must not create a floor restoration bridge.")
		return
	var right := center + Vector2i.RIGHT
	clean[right] = true
	fades[right] = 1.0
	key = Art.join_key(rows, clean, fades, center)
	if Art.mask_alpha(center, Vector2i(31, 16), key) < 0.99:
		_fail("Restored neighbor must join the shared edge.")
		return
	fades[right] = 0.5
	var partial_key := Art.join_key(rows, clean, fades, center)
	if ((partial_key >> 2) & 3) != 1:
		_fail("Neighbor edge closure must follow its visual fade.")
		return
	for d in Art.DIRS:
		clean[center + d] = true
		fades[center + d] = 1.0
	key = Art.join_key(rows, clean, fades, center)
	if key != 65535:
		_fail("Fully surrounded cell must have every edge joined.")
		return
	for y in range(32):
		for x in range(32):
			if Art.mask_alpha(center, Vector2i(x, y), key) != 1.0:
				_fail("Fully restored neighborhood must leave no gray seams.")
				return
	var seen := {}
	for y in range(-3, 4):
		for x in range(-3, 4):
			var material := Art.material_column(Vector2i(x, y))
			if material == 2:
				_fail("Brown earth must not be selected for jungle.")
				return
			seen[material] = true
	if seen.size() != 4 or Art.mirrored_pixel(95) != Art.mirrored_pixel(96) or Art.mirrored_pixel(191) != Art.mirrored_pixel(192):
		_fail("Expected four materials and mirrored texture continuity.")
		return
	# Sample phases vary by patch, stay within atlas bounds, and never select dirt.
	var layouts := {}
	var phases := {}
	for y in range(-3, 5):
		for x in range(-3, 13):
			var anchor := Vector2i(x, y)
			var layout := Art.patch_layout(anchor)
			if layout.x not in Art.MATERIAL_COLUMNS or layout.y < 0 or layout.y > 1 or layout.z < 0 or layout.z >= Art.PATCH * 2 or layout.w < 0 or layout.w >= Art.PATCH * 2:
				_fail("Patch layout must sample valid non-dirt source artwork.")
				return
			if layout != Art.patch_layout(anchor):
				_fail("Patch layout must be deterministic.")
				return
			layouts[layout] = true
			phases[Vector2i(layout.z, layout.w)] = true
	if Art.USE_VARIED_PATCH_LAYOUT and (layouts.size() < 100 or phases.size() < 100):
		_fail("Material sampling phases should break short repeating patterns.")
		return
	var renderer := Art.new()
	var base := renderer._base_for(center)
	var image: Image = base["gray"].get_image()
	for y in range(32):
		for x in range(32):
			var p := image.get_pixel(x, y)
			if absf(p.r - p.g) > 0.004 or absf(p.g - p.b) > 0.004:
				_fail("Unrestored floor blend must remain grayscale.")
				return
	if renderer._masked_for(center, base, 65535) != base["live"]:
		_fail("Fully joined cell should reuse its unmasked live texture.")
		return
	for corner_index in range(4):
		var texture := renderer._corner_bleed_for(center, base, corner_index)
		if texture.get_size() != Vector2(Art.BLEED_SIZE, Art.BLEED_SIZE) or texture != renderer._corner_bleed_for(center, base, corner_index):
			_fail("Corner overlay must use a small reusable cached texture.")
			return
	# Compare the optimized mask against the original per-pixel formula.
	for sample_key in [0, 1, 2, 3, 255, 768, 3072, 12288, 49152, 21845, 43690, 65534]:
		var masked := renderer._masked_for(center, base, sample_key).get_image()
		for y in range(32):
			for x in range(32):
				if absf(masked.get_pixel(x, y).a - Art.mask_alpha(center, Vector2i(x, y), sample_key)) > 0.004:
					_fail("Optimized mask differs from reference alpha.")
					return
	print("PASS: no dirt, blended floor, irregular masks, neighbor fade and full restoration closure")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
