extends RefCounted
## Continuous ground beneath blocked cells; no changes to collision.
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const Connected = preload("res://art/jungle/floor_v5/connected_renderer.gd")
const Organic = preload("res://art/jungle/living_floor/organic_renderer.gd")
const Decor = preload("res://art/jungle/layered_v1/decoration_layer.gd")
const ATLAS: Texture2D = preload("res://art/jungle/integrated/foliage.png")
const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var source_atlas: Texture2D = ATLAS
var layered_materials: bool = false
var decorations_enabled: bool = false
var decoration_seed: int = 0
var decoration_layer := Decor.new()
var atlas_image: Image
var cache: Dictionary = {}
var contact_shadow_cache: Dictionary = {}
const USE_CONTACT_SHADOWS := true # artwork-derived shading; reversible visual-only pass
const SIDE_BLEND_PIXELS := 9 # maximum substrate blend extent; partial updates depend on this
const USE_ORGANIC_SCENERY_EDGES := true # false restores the previous straight falloff


func set_source_atlas(texture: Texture2D) -> void:
	if source_atlas == texture:
		return
	source_atlas = texture
	atlas_image = null
	cache.clear()
	contact_shadow_cache.clear()


func set_decoration_options(layered: bool, enabled: bool, art_seed: int) -> void:
	var active: bool = layered and enabled
	var next_seed: int = art_seed if active else 0
	if layered_materials == layered and decorations_enabled == active and decoration_seed == next_seed:
		return
	layered_materials = layered
	decorations_enabled = active
	decoration_seed = next_seed
	cache.clear()


static func art_origin(rows: Array[String], cell: Vector2i) -> Vector2i:
	if V3.is_boundary(rows, cell):
		var corner := Connected.corner_index(rows, cell)
		if corner >= 0:
			return Vector2i(corner * 32, 320)
		return Vector2i(V3.source_origin(rows, cell)) + Vector2i(0, 192)
	var h := Connected.horizontal_start(rows, cell)
	if h >= 0:
		return Vector2i((V3.variant(Vector2i(h, cell.y), 4) * 2 + cell.x - h) * 32, 64)
	var v := Connected.vertical_start(rows, cell)
	if v >= 0:
		return Vector2i((V3.variant(Vector2i(cell.x, v), 4) * 2 + cell.y - v) * 32, 128)
	return Vector2i(V3.variant(cell, 8) * 32, 0)


static func side_states(rows: Array[String], fades: Dictionary, cell: Vector2i) -> Array[int]:
	var states: Array[int] = []
	for d in DIRS:
		var next := cell + d
		var kind := Connected.tile_at(rows, next)
		if kind == "":
			states.append(-2)
		elif kind == ".":
			states.append(clampi(roundi(float(fades.get(next, 0.0)) * 4.0), 0, 4))
		else:
			states.append(-1)
	return states


static func side_distances(pixel: Vector2i) -> Array[float]:
	return [pixel.x + 0.5, 31.5 - pixel.x, pixel.y + 0.5, 31.5 - pixel.y]


# World-coordinate waves continue across adjacent cells, never restart at a tile edge.
static func edge_wave(cell: Vector2i, pixel: Vector2i, side: int) -> float:
	var along := float(cell.y * 32 + pixel.y) if side < 2 else float(cell.x * 32 + pixel.x)
	var phase := 0.9 if side < 2 else 2.1
	return sin(along * 0.12 + phase) * 0.65 + sin(along * 0.31 + phase * 2.0) * 0.35


static func outer_alpha(states: Array[int], pixel: Vector2i, cell: Vector2i = Vector2i.ZERO) -> float:
	var distances := side_distances(pixel)
	var alpha := 1.0
	for i in range(4):
		if states[i] == -2:
			if USE_ORGANIC_SCENERY_EDGES:
				var wave := edge_wave(cell, pixel, i)
				# A soft, uneven silhouette; retain a transparent outermost edge.
				var start := 0.8 + 0.7 * wave
				var finish := 6.0 + 2.0 * wave
				alpha = minf(alpha, smoothstep(start, finish, distances[i]))
			else:
				alpha = minf(alpha, smoothstep(0.0, 6.0, distances[i]))
	return alpha


static func substrate(gray: Color, live: Color, states: Array[int], pixel: Vector2i, scenery: float, cell: Vector2i = Vector2i.ZERO) -> Color:
	var distances := side_distances(pixel)
	var body := live * Color(0.52, 0.65, 0.55)
	body = body.lerp(live * Color(0.65, 0.79, 0.67), scenery)
	var weighted := Color(0, 0, 0, 0)
	var total := 0.0
	var strength := 0.0
	for i in range(4):
		if states[i] >= 0:
			var extent := 9.0
			if USE_ORGANIC_SCENERY_EDGES:
				# Vary the shaded footprint along a continuous world-space curve.
				# Never exceed 9px: the incremental compositor remains exact.
				extent = 7.5 + 1.5 * edge_wave(cell, pixel, i)
			var weight := 1.0 - smoothstep(0.0, extent, distances[i])
			weighted += gray.lerp(live, float(states[i]) / 4.0) * weight
			total += weight
			strength = maxf(strength, weight)
	if total > 0.0:
		body = body.lerp(weighted / total, strength * 0.94)
	body.a = outer_alpha(states, pixel, cell)
	return body


# Derive a small downward contact shadow from the foliage silhouette, once
# per source tile. Fade it out at tile borders to avoid clipped shadow seams.
func contact_shadow_for(origin: Vector2i) -> PackedFloat32Array:
	if contact_shadow_cache.has(origin):
		return contact_shadow_cache[origin]
	if atlas_image == null:
		atlas_image = source_atlas.get_image()
	var mask := PackedFloat32Array()
	mask.resize(32 * 32)
	for y in range(32):
		for x in range(32):
			var p := Vector2i(x, y)
			var coverage := 0.0
			for offset in [Vector2i(-1, -1), Vector2i(0, -2), Vector2i(1, -1)]:
				var sample: Vector2i = p + offset
				if sample.x >= 0 and sample.x < 32 and sample.y >= 0 and sample.y < 32:
					coverage += atlas_image.get_pixelv(origin + sample).a / 3.0
			var edge := float(mini(mini(x, 31 - x), mini(y, 31 - y)))
			mask[y * 32 + x] = coverage * smoothstep(0.0, 3.0, edge) * 0.23
	contact_shadow_cache[origin] = mask
	return mask


func texture_for(organic: Organic, rows: Array[String], fades: Dictionary, cell: Vector2i, scenery_fade: float) -> Texture2D:
	var origin := art_origin(rows, cell)
	var sides := side_states(rows, fades, cell)
	var scenery_step := clampi(roundi(scenery_fade * 8.0), 0, 8)
	var key := [origin, sides, scenery_step]
	if cache.has(cell) and cache[cell]["key"] == key:
		return cache[cell]["texture"]
	if cache.size() >= 1536:
		cache.clear()
	if atlas_image == null:
		atlas_image = source_atlas.get_image()
	var base: Dictionary = organic._base_for(cell)
	# Keep CPU source pixels: reading them back from the GPU can stall drawing.
	var gray: Image = base["gray_image"]
	var live: Image = base.get("underlay", base["image"])
	var img: Image
	var changed_sides := 15
	var partial := false
	if cache.has(cell):
		var previous: Dictionary = cache[cell]
		var old_key: Array = previous["key"]
		if old_key[0] == origin and old_key[2] == scenery_step:
			partial = true
			changed_sides = 0
			for i in range(4):
				if old_key[1][i] != sides[i]:
					changed_sides |= 1 << i
			img = previous["image"].duplicate()
	if not partial:
		img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var scenery := float(scenery_step) / 8.0
	var decoration_kind: int = Decor.wall_kind(rows, cell, decoration_seed) if layered_materials and decorations_enabled else -1
	var vine_segment: Vector4i = Decor.vine_segment(rows, cell, decoration_seed) if layered_materials and decorations_enabled else Vector4i.ZERO
	# A continuous vine replaces single-cell vine art, but may wind
	# across a rock on an existing blocked tile.
	if vine_segment.x > 0 and decoration_kind >= 6:
		decoration_kind = -1
	var vine_gray: Image = decoration_layer.vine_sprite(vine_segment, false) if vine_segment.x > 0 else null
	var vine_live: Image = decoration_layer.vine_sprite(vine_segment, true) if vine_segment.x > 0 else null
	var deco_gray: Image = decoration_layer.sprite(decoration_kind, false) if decoration_kind >= 0 else null
	var deco_live: Image = decoration_layer.sprite(decoration_kind, true) if decoration_kind >= 0 else null
	var shadow := PackedFloat32Array()
	if USE_CONTACT_SHADOWS and not V3.is_boundary(rows, cell):
		shadow = contact_shadow_for(origin)
	for y in range(32):
		for x in range(32):
			# A neighboring fade affects only its own nine-pixel edge strip.
			# Recompute the union of changed strips, including overlapping corners.
			if partial:
				var affected := ((changed_sides & 1) != 0 and x < SIDE_BLEND_PIXELS) or ((changed_sides & 2) != 0 and x >= 32 - SIDE_BLEND_PIXELS) or ((changed_sides & 4) != 0 and y < SIDE_BLEND_PIXELS) or ((changed_sides & 8) != 0 and y >= 32 - SIDE_BLEND_PIXELS)
				if not affected:
					continue
			var pixel := Vector2i(x, y)
			var color := substrate(gray.get_pixel(x, y), live.get_pixel(x, y), sides, pixel, scenery, cell)
			var a := atlas_image.get_pixel(origin.x + x, origin.y + y)
			var b := atlas_image.get_pixel(origin.x + x, origin.y + y + 32)
			var plant := a.lerp(b, scenery)
			if decoration_kind >= 0:
				var ornament: Color = deco_gray.get_pixel(x, y).lerp(deco_live.get_pixel(x, y), scenery)
				if decoration_kind == 4 or decoration_kind == 5:
					# Rock replaces the foliage silhouette on an already
					# blocked cell, not a new obstacle on playable floor.
					plant = ornament
				else:
					plant = plant.blend(ornament)
			if vine_segment.x > 0:
				plant = plant.blend(vine_gray.get_pixel(x, y).lerp(vine_live.get_pixel(x, y), scenery))
			if not shadow.is_empty() and decoration_kind != 4 and decoration_kind != 5:
				var light := 1.0 - shadow[y * 32 + x]
				color.r *= light
				color.g *= light
				color.b *= light
			# Composite opaque ground and plants first; apply the exterior
			# mask once to the combined result. Two separately faded layers
			# make dense foliage more opaque than the intended silhouette.
			var boundary_alpha := color.a
			color.a = 1.0
			var combined := color.blend(plant)
			combined.a = boundary_alpha
			img.set_pixel(x, y, combined)
	var tex := ImageTexture.create_from_image(img)
	cache[cell] = {"key": key, "texture": tex, "image": img}
	return tex


func draw_wall(canvas: CanvasItem, organic: Organic, rows: Array[String], fades: Dictionary, cell: Vector2i, dest: Rect2, viewport: Rect2, scenery_fade: float) -> void:
	var clipped := dest.intersection(viewport)
	if not clipped.has_area():
		return
	var texture := texture_for(organic, rows, fades, cell, scenery_fade)
	canvas.draw_texture_rect_region(texture, clipped, V3.source_rect(Vector2.ZERO, dest, clipped), Color.WHITE, false, true)
