extends RefCounted
## Organic visual restoration. The logical board is never modified here.
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const Decor = preload("res://art/jungle/layered_v1/decoration_layer.gd")
const ATLAS: Texture2D = preload("res://art/jungle/living_floor/materials.png")
const MATERIAL_COLUMNS: Array[int] = [0, 1, 3, 4] # no brown earth column
const DIRS: Array[Vector2i] = [
	Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const NATIVE := 32
const PATCH := 96
const USE_VARIED_PATCH_LAYOUT := true # false restores the original repeating material field
const JOIN_STEPS := 3
const USE_ROUNDED_RESTORATION := true # false compares the previous exposed corner shape
const CORNER_RADIUS := 4.0
const USE_BROAD_DIAGONAL_JOINS := true # compare against the original narrow diagonal bridge
const USE_DIAGONAL_CORNER_BLEED := true # visual hint only; no objective state changes
const BLEED_SIZE := 8 # native pixels; small corner patch, never reaches the midpoint
const CACHE_LIMIT := 1536
# Maximum margin = 3.7 + 1.1 + 0.9, plus 0.65 for antialiasing.
# At pixel-center distance >= 7.5, every edge and corner is opaque.
# Rounded corners also satisfy this: 4 - sqrt(2 * 2.2^2) > 0.65.
const MASK_BORDER := 7

var source_atlas: Texture2D = ATLAS
var clustered_materials: bool = false
var layered_materials: bool = false
var decorations_enabled: bool = false
var decoration_seed: int = 0
var decoration_layer := Decor.new()
var atlas_image: Image
var base_cache: Dictionary = {}
var edge_cache: Dictionary = {}
var patch_layout_cache: Dictionary = {}
var corner_bleed_cache: Dictionary = {}


func set_source_atlas(texture: Texture2D, use_clusters: bool = false) -> void:
	if source_atlas == texture and clustered_materials == use_clusters:
		return
	source_atlas = texture
	clustered_materials = use_clusters
	atlas_image = null
	base_cache.clear()
	edge_cache.clear()
	patch_layout_cache.clear()
	corner_bleed_cache.clear()


func set_decoration_options(layered: bool, enabled: bool, art_seed: int) -> void:
	# Non-layered themes do not depend on decoration settings.
	var active: bool = layered and enabled
	var next_seed: int = art_seed if active else 0
	if layered_materials == layered and decorations_enabled == active and decoration_seed == next_seed:
		return
	layered_materials = layered
	decorations_enabled = active
	decoration_seed = next_seed
	base_cache.clear()
	edge_cache.clear()
	corner_bleed_cache.clear()


static func material_column(anchor: Vector2i) -> int:
	if USE_VARIED_PATCH_LAYOUT:
		return MATERIAL_COLUMNS[V3.variant(anchor + Vector2i(19, 37), 1009) % MATERIAL_COLUMNS.size()]
	return MATERIAL_COLUMNS[posmod(anchor.x + anchor.y * 2, MATERIAL_COLUMNS.size())]


# Each broad material patch samples a different phase of the same original
# artwork. The phase is identical in both states and independent of camera,
# restoration order and gameplay RNG. Interpolation still crosses tile seams.
static func patch_layout(anchor: Vector2i) -> Vector4i:
	if not USE_VARIED_PATCH_LAYOUT:
		return Vector4i(material_column(anchor), V3.variant(anchor, 2), 0, 0)
	return Vector4i(
		material_column(anchor),
		V3.variant(anchor + Vector2i(-53, 11), 1013) % 2,
		V3.variant(anchor + Vector2i(71, -29), 1019) % (PATCH * 2),
		V3.variant(anchor + Vector2i(-17, 83), 1021) % (PATCH * 2))


func _patch_layout_for(anchor: Vector2i) -> Vector4i:
	if not patch_layout_cache.has(anchor):
		patch_layout_cache[anchor] = patch_layout(anchor)
	return patch_layout_cache[anchor]


static func mirrored_pixel(value: int) -> int:
	var u := posmod(value, PATCH * 2)
	return u if u < PATCH else PATCH * 2 - 1 - u


static func tile_at(rows: Array[String], cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return ""
	return rows[cell.y][cell.x]


static func join_level(rows: Array[String], clean: Dictionary, fades: Dictionary, cell: Vector2i) -> int:
	# Walls and other non-required cells don't leave gray gaps along their edges.
	# Logical join levels ignore the visual-only corner bleed overlay.
	if tile_at(rows, cell) != ".":
		return JOIN_STEPS
	if not clean.has(cell):
		return 0
	return clampi(floori(float(fades.get(cell, 0.0)) * JOIN_STEPS + 0.0001), 0, JOIN_STEPS)


static func join_key(rows: Array[String], clean: Dictionary, fades: Dictionary, cell: Vector2i) -> int:
	var key := 0
	for i in range(DIRS.size()):
		var neighbor := cell + DIRS[i]
		var level := join_level(rows, clean, fades, neighbor)
		# A diagonal obstacle is not restored floor. It can close an existing
		# concave notch but must not create a new diagonal-only bridge.
		if i >= 4 and tile_at(rows, neighbor) != ".":
			var horizontal := 0 if DIRS[i].x < 0 else 1
			var vertical := 2 if DIRS[i].y < 0 else 3
			if mini((key >> (horizontal * 2)) & 3, (key >> (vertical * 2)) & 3) < JOIN_STEPS:
				level = 0
		key |= level << (i * 2)
	return key


static func edge_margin(along: int, world_along: int, phase: float, level: int) -> float:
	# Slow, irregular 2-6px lobes rather than straight insets. Native pixel detail.
	var irregular := 3.7 + 1.1 * sin(float(world_along) * 0.55 + phase) + 0.9 * sin(float(along) * 1.31 + phase * 1.7)
	return maxf(0.0, irregular * float(JOIN_STEPS - level) / JOIN_STEPS)


static func edge_alpha(distance: float, margin: float) -> float:
	if margin <= 0.0:
		return 1.0
	return smoothstep(maxf(0.0, margin - 0.65), margin + 0.65, distance)


# Round the intersection of two exposed, irregular side margins. Distances
# are measured relative to those margins, so the arc joins the existing
# side profiles without introducing an independent square or hard step.
static func rounded_corner_alpha(dx: float, dy: float, radius: float) -> float:
	if radius <= 0.0 or dx >= radius or dy >= radius:
		return 1.0
	var q := Vector2(radius - dx, radius - dy)
	return smoothstep(-0.65, 0.65, radius - q.length())


static func mask_alpha(cell: Vector2i, pixel: Vector2i, key: int) -> float:
	var phase := float(V3.variant(cell, 101)) * 0.19
	var x := float(pixel.x) + 0.5
	var y := float(pixel.y) + 0.5
	var l := key & 3
	var r := (key >> 2) & 3
	var t := (key >> 4) & 3
	var b := (key >> 6) & 3
	var ml := edge_margin(pixel.y, cell.y * NATIVE + pixel.y, phase, l)
	var mr := edge_margin(pixel.y, cell.y * NATIVE + pixel.y, phase + 1.7, r)
	var mt := edge_margin(pixel.x, cell.x * NATIVE + pixel.x, phase + 3.2, t)
	var mb := edge_margin(pixel.x, cell.x * NATIVE + pixel.x, phase + 4.1, b)
	var alpha := edge_alpha(x, ml)
	alpha = minf(alpha, edge_alpha(NATIVE - x, mr))
	alpha = minf(alpha, edge_alpha(y, mt))
	alpha = minf(alpha, edge_alpha(NATIVE - y, mb))
	if USE_ROUNDED_RESTORATION:
		# Only convex exposed corners round off; a joined side must remain
		# continuous. The radius shrinks as either side neighbor restores.
		var radius_scale := CORNER_RADIUS / JOIN_STEPS
		if l < JOIN_STEPS and t < JOIN_STEPS:
			alpha = minf(alpha, rounded_corner_alpha(x - ml, y - mt, radius_scale * (JOIN_STEPS - maxi(l, t))))
		if r < JOIN_STEPS and t < JOIN_STEPS:
			alpha = minf(alpha, rounded_corner_alpha(NATIVE - x - mr, y - mt, radius_scale * (JOIN_STEPS - maxi(r, t))))
		if l < JOIN_STEPS and b < JOIN_STEPS:
			alpha = minf(alpha, rounded_corner_alpha(x - ml, NATIVE - y - mb, radius_scale * (JOIN_STEPS - maxi(l, b))))
		if r < JOIN_STEPS and b < JOIN_STEPS:
			alpha = minf(alpha, rounded_corner_alpha(NATIVE - x - mr, NATIVE - y - mb, radius_scale * (JOIN_STEPS - maxi(r, b))))
	# A diagonal gray cell can leave a small concave notch at a four-cell
	# intersection. Once that neighbor fills, the notch closes as well.
	var corners := [x + y, NATIVE - x + y, x + NATIVE - y, 2.0 * NATIVE - x - y]
	var sides := [mini(l, t), mini(r, t), mini(l, b), mini(r, b)]
	var cross := [absf(x - y), absf(NATIVE - x - y), absf(x - (NATIVE - y)), absf(x - y)]
	for i in range(4):
		var level := (key >> ((i + 4) * 2)) & 3
		if int(sides[i]) == JOIN_STEPS:
			var width := 4.5 * float(JOIN_STEPS - level) / JOIN_STEPS
			alpha = minf(alpha, edge_alpha(float(corners[i]), width))
		elif level > 0:
			# Add a tapered diagonal connection from the shared corner to the
			# opaque interior. Max (not min) actually fills the missing color.
			# This mask stays inside its own tile; corner hints are a separate pass.
			# Broader shoulders make diagonal paths readable at gameplay scale.
			# End the influence before the side midpoint; the separate
			# corner overlay handles the small approved spill into gray floor.
			var reach := 1.0 - smoothstep(13.0 if USE_BROAD_DIAGONAL_JOINS else 12.0, 16.0, float(corners[i]))
			var breadth := 1.0 - smoothstep(7.5 if USE_BROAD_DIAGONAL_JOINS else 2.5, 11.5 if USE_BROAD_DIAGONAL_JOINS else 6.5, float(cross[i]))
			alpha = maxf(alpha, reach * breadth * float(level) / JOIN_STEPS)
	return alpha


func _material_pixel(anchor: Vector2i, p: Vector2i, live: bool) -> Color:
	var layout := _patch_layout_for(anchor)
	# SNES v2 source patches wrap at their edges. Mirroring the old
	# gradients caused distracting diagonal chevrons in the first theme.
	var sx: int = layout.x * PATCH + (posmod(p.x + layout.z, PATCH) if clustered_materials else mirrored_pixel(p.x + layout.z))
	var sy: int = layout.y * PATCH + (posmod(p.y + layout.w, PATCH) if clustered_materials else mirrored_pixel(p.y + layout.w)) + (192 if live else 0)
	return atlas_image.get_pixel(sx, sy)


func _base_for(cell: Vector2i) -> Dictionary:
	if base_cache.has(cell):
		return base_cache[cell]
	if atlas_image == null:
		atlas_image = source_atlas.get_image()
	if base_cache.size() >= CACHE_LIMIT:
		base_cache.clear()
		edge_cache.clear()
		patch_layout_cache.clear()
		corner_bleed_cache.clear()
	var gray := Image.create(NATIVE, NATIVE, false, Image.FORMAT_RGBA8)
	var living := Image.create(NATIVE, NATIVE, false, Image.FORMAT_RGBA8)
	for y in range(NATIVE):
		for x in range(NATIVE):
			var p := cell * NATIVE + Vector2i(x, y)
			# A continuous world-pixel field, distorted by low-frequency waves.
			# Its narrow smooth transition bands cross cell boundaries and do
			# not depend on the current cell's restoration or camera position.
			var u := (float(p.x) + 0.5) / PATCH - 0.5 + 0.22 * sin(float(p.y) * 0.037) + 0.08 * sin(float(p.y) * 0.091 + 1.0)
			var v := (float(p.y) + 0.5) / PATCH - 0.5 + 0.22 * sin(float(p.x) * 0.032 + 0.9) + 0.08 * sin(float(p.x) * 0.087)
			var a := Vector2i(floori(u), floori(v))
			var tx := smoothstep(0.32, 0.68, u - floorf(u))
			var ty := smoothstep(0.32, 0.68, v - floorf(v))
			if clustered_materials:
				# Select a single broad material patch instead of blending four
				# independently drawn grass motifs into muddy diagonal bands.
				# The existing continuous coordinate field only selects material;
				# all color variation comes from the authored pixel templates.
				var nearest: Vector2i = Vector2i(floori(u + 0.5), floori(v + 0.5))
				var g: Color = _material_pixel(nearest, p, false)
				# A subtle one-native-pixel seam on dormant floor only.
				if not layered_materials and (x == 0 or y == 0):
					g = g.darkened(0.07)
				gray.set_pixel(x, y, g)
				living.set_pixel(x, y, _material_pixel(nearest, p, true))
				continue
			for state in range(2):
				var live := state == 1
				var c00 := _material_pixel(a, p, live)
				var c10 := _material_pixel(a + Vector2i.RIGHT, p, live)
				var c01 := _material_pixel(a + Vector2i.DOWN, p, live)
				var c11 := _material_pixel(a + Vector2i(1, 1), p, live)
				var color := c00.lerp(c10, tx).lerp(c01.lerp(c11, tx), ty)
				if live:
					living.set_pixel(x, y, color)
				else:
					gray.set_pixel(x, y, color)
	# Keep the undecorated material separately; it is also the substrate
	# under blocked cells. Floor flowers/litter enter the live restoration
	# mask with the grass, never float over unpainted gray or walls.
	var underlay: Image = living
	if layered_materials and decorations_enabled:
		var patches: Array[Dictionary] = Decor.floor_patches(cell, decoration_seed)
		if not patches.is_empty():
			living = underlay.duplicate()
			decoration_layer.stamp_floor_patches(living, cell, patches)
	var result := {"gray": ImageTexture.create_from_image(gray), "live": ImageTexture.create_from_image(living), "image": living, "gray_image": gray, "underlay": underlay}
	base_cache[cell] = result
	return result


func _masked_for(cell: Vector2i, base: Dictionary, key: int) -> Texture2D:
	if key == 65535:
		return base["live"]
	if edge_cache.has(cell) and int(edge_cache[cell]["key"]) == key:
		return edge_cache[cell]["texture"]
	var img: Image = base["image"].duplicate()
	# The source image is already opaque. Only the outer band can change.
	# Skip the center rather than evaluating eight neighbors for every pixel.
	for y in range(NATIVE):
		for x in range(NATIVE):
			if x >= MASK_BORDER and x < NATIVE - MASK_BORDER and y >= MASK_BORDER and y < NATIVE - MASK_BORDER:
				continue
			var color := img.get_pixel(x, y)
			color.a = mask_alpha(cell, Vector2i(x, y), key)
			img.set_pixel(x, y, color)
	var tex := ImageTexture.create_from_image(img)
	# One current edge texture per cell, not all 65536 possible masks.
	edge_cache[cell] = {"key": key, "texture": tex}
	return tex


# A gray floor corner can bridge a diagonally touching restored pair only
# when BOTH incident side neighbors are actual restored floor. Walls and
# portals do not qualify. Read simulation state, never modify it.
static func corner_bleed_strength(rows: Array[String], clean: Dictionary, fades: Dictionary, cell: Vector2i, corner: int) -> float:
	if tile_at(rows, cell) != ".":
		return 0.0
	var direction := DIRS[corner + 4]
	var horizontal := cell + Vector2i(direction.x, 0)
	var vertical := cell + Vector2i(0, direction.y)
	if tile_at(rows, horizontal) != "." or tile_at(rows, vertical) != ".":
		return 0.0
	if not clean.has(horizontal) or not clean.has(vertical):
		return 0.0
	var shared_fade := minf(float(fades.get(horizontal, 0.0)), float(fades.get(vertical, 0.0)))
	# Start after the neighboring restoration has begun, then smoothly grow
	# with the weaker donor. Never treat the overlay as another donor.
	return smoothstep(0.25, 1.0, clampf(shared_fade, 0.0, 1.0))


static func corner_bleed_origin(corner: int) -> Vector2i:
	var direction := DIRS[corner + 4]
	return Vector2i(0 if direction.x < 0 else NATIVE - BLEED_SIZE, 0 if direction.y < 0 else NATIVE - BLEED_SIZE)


static func corner_bleed_alpha(cell: Vector2i, pixel: Vector2i, corner: int) -> float:
	var direction := DIRS[corner + 4]
	var dx := float(pixel.x) + 0.5 if direction.x < 0 else NATIVE - float(pixel.x) - 0.5
	var dy := float(pixel.y) + 0.5 if direction.y < 0 else NATIVE - float(pixel.y) - 0.5
	if dx >= BLEED_SIZE or dy >= BLEED_SIZE:
		return 0.0
	# A gently uneven quarter-circle, opaque near the intersection and
	# transparent before the edge of the 8x8 patch. Use world coordinates.
	var world := cell * NATIVE + pixel
	var radius := 7.0 + 0.45 * sin(float(world.x) * 0.71 + float(world.y) * 0.49)
	return 1.0 - smoothstep(radius - 2.3, radius, Vector2(dx, dy).length())


func _corner_bleed_for(cell: Vector2i, base: Dictionary, corner: int) -> Texture2D:
	var key := Vector3i(cell.x, cell.y, corner)
	if corner_bleed_cache.has(key):
		return corner_bleed_cache[key]
	var origin := corner_bleed_origin(corner)
	var living: Image = base["underlay"] if layered_materials else base["image"]
	var img := Image.create(BLEED_SIZE, BLEED_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(BLEED_SIZE):
		for x in range(BLEED_SIZE):
			var pixel := origin + Vector2i(x, y)
			var color := living.get_pixelv(pixel)
			color.a = corner_bleed_alpha(cell, pixel, corner)
			img.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(img)
	corner_bleed_cache[key] = texture
	return texture


func _draw_corner_bleed(canvas: CanvasItem, rows: Array[String], clean: Dictionary, fades: Dictionary, cell: Vector2i, base: Dictionary, dest: Rect2, viewport: Rect2, amount: float) -> void:
	if not USE_DIAGONAL_CORNER_BLEED or amount >= 1.0:
		return
	for corner in range(4):
		# If this tile starts restoring, fade its hint into its normal
		# restoration rather than abruptly removing the hint on activation.
		var strength := corner_bleed_strength(rows, clean, fades, cell, corner) * (1.0 - amount)
		if strength <= 0.0:
			continue
		var origin := Vector2(corner_bleed_origin(corner))
		var patch := Rect2(dest.position + origin / NATIVE * dest.size, dest.size * (float(BLEED_SIZE) / NATIVE))
		var clipped := patch.intersection(viewport)
		if not clipped.has_area():
			continue
		var src := Rect2((clipped.position - patch.position) / patch.size * BLEED_SIZE, clipped.size / patch.size * BLEED_SIZE)
		canvas.draw_texture_rect_region(_corner_bleed_for(cell, base, corner), clipped, src, Color(1.0, 1.0, 1.0, strength), false, true)


func draw_floor(canvas: CanvasItem, rows: Array[String], clean: Dictionary, fades: Dictionary, cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	var clipped := dest.intersection(viewport)
	if not clipped.has_area():
		return
	var base := _base_for(cell)
	var src := V3.source_rect(Vector2.ZERO, dest, clipped)
	var amount := clampf(fade, 0.0, 1.0)
	var key := join_key(rows, clean, fades, cell) if amount > 0.0 else 0
	if amount < 1.0 or key != 65535:
		canvas.draw_texture_rect_region(base["gray"], clipped, src, Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(_masked_for(cell, base, key), clipped, src, Color(1.0, 1.0, 1.0, amount), false, true)
	_draw_corner_bleed(canvas, rows, clean, fades, cell, base, dest, viewport, amount)
