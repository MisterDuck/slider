extends RefCounted
## Jungle v4 presentation-only polish. No game state mutation.
const V3 = preload("res://art/jungle/v3/jungle_renderer.gd")
const BACKDROP: Texture2D = preload("res://art/jungle/v4/backdrop.png")
const BOUNDARIES: Texture2D = preload("res://art/jungle/v4/boundaries.png")
const GLYPHS := {
	"0": ["01110","11011","11011","11011","11011","11011","01110"],
	"1": ["00100","01100","00100","00100","00100","00100","01110"],
	"2": ["01110","10001","00001","00110","01000","10000","11111"],
	"3": ["11110","00001","00001","01110","00001","00001","11110"],
	"4": ["00010","00110","01010","10010","11111","00010","00010"],
	"5": ["11111","10000","10000","11110","00001","00001","11110"],
	"6": ["01110","10000","10000","11110","10001","10001","01110"],
	"7": ["11111","00001","00010","00100","01000","01000","01000"],
	"8": ["01110","10001","10001","01110","10001","10001","01110"],
	"9": ["01110","10001","10001","01111","00001","00001","01110"],
	"A": ["01110","10001","10001","11111","10001","10001","10001"],
	"D": ["11110","10001","10001","10001","10001","10001","11110"],
	"E": ["11111","10000","10000","11110","10000","10000","11111"],
	"F": ["11111","10000","10000","11110","10000","10000","10000"],
	"G": ["01111","10000","10000","10111","10001","10001","01111"],
	"I": ["11111","00100","00100","00100","00100","00100","11111"],
	"L": ["10000","10000","10000","10000","10000","10000","11111"],
	"M": ["10001","11011","10101","10101","10001","10001","10001"],
	"N": ["10001","11001","10101","10011","10001","10001","10001"],
	"R": ["11110","10001","10001","11110","10100","10010","10001"],
	"S": ["01111","10000","10000","01110","00001","00001","11110"],
	"T": ["11111","00100","00100","00100","00100","00100","00100"],
	"V": ["10001","10001","10001","10001","10001","01010","00100"],
	"X": ["10001","10001","01010","00100","01010","10001","10001"],
	"/": ["00001","00001","00010","00100","01000","10000","10000"],
	":": ["00000","00100","00100","00000","00100","00100","00000"],
	" ": ["00000","00000","00000","00000","00000","00000","00000"]
}


static func backdrop_variant(cell: Vector2i) -> int:
	return V3.variant(cell + Vector2i(19, 37), 4)


static func draw_backdrop(canvas: CanvasItem, area: Rect2, board: Rect2, fade: float, framed: bool = true, texture: Texture2D = BACKDROP) -> void:
	# Fixed screen-space ambient scenery, behind the opaque gameplay board.
	# Native 64px panels drawn at 2x. Never touch a gameplay tile or RNG.
	var amount := clampf(fade, 0.0, 1.0)
	for y in range(ceili(area.size.y / 128.0)):
		for x in range(ceili(area.size.x / 128.0)):
			var dest := Rect2(area.position + Vector2(x * 128, y * 128), Vector2(128, 128))
			var clipped := dest.intersection(area)
			if not clipped.has_area() or (framed and board.encloses(clipped)):
				continue
			var origin := Vector2(backdrop_variant(Vector2i(x, y)) * 64, 0)
			var src := Rect2(origin + (clipped.position - dest.position) * 0.5, clipped.size * 0.5)
			if amount < 1.0:
				canvas.draw_texture_rect_region(texture, clipped, src, Color.WHITE, false, true)
			if amount > 0.0:
				canvas.draw_texture_rect_region(texture, clipped, Rect2(src.position + Vector2(0, 64), src.size), Color(1, 1, 1, amount), false, true)
	# Contrast frame around the logical board, entirely outside its interior.
	if framed:
		canvas.draw_rect(board.grow(8.0), Color("#10251d"))
		canvas.draw_rect(board.grow(4.0), Color("#547747"))


static func draw_boundary(canvas: CanvasItem, rows: Array[String], cell: Vector2i, dest: Rect2, viewport: Rect2, fade: float) -> void:
	var clipped := dest.intersection(viewport)
	if not clipped.has_area():
		return
	var origin := V3.source_origin(rows, cell)
	var amount := clampf(fade, 0.0, 1.0)
	if amount < 1.0:
		canvas.draw_texture_rect_region(BOUNDARIES, clipped, V3.source_rect(origin, dest, clipped), Color.WHITE, false, true)
	if amount > 0.0:
		canvas.draw_texture_rect_region(BOUNDARIES, clipped, V3.source_rect(origin + Vector2(0, 32), dest, clipped), Color(1, 1, 1, amount), false, true)


static func draw_shadow(canvas: CanvasItem, center: Vector2, viewport: Rect2) -> void:
	# Pixel-stepped ground contact shadow. Art independent of hitbox.
	var pos := (center + Vector2(0, 8)).round()
	var widths := [20, 30, 36, 38, 36, 30, 20]
	for i in range(widths.size()):
		var width: int = widths[i]
		var band := Rect2(pos + Vector2(-width * 0.5, -7 + i * 2), Vector2(width, 2)).intersection(viewport)
		if band.has_area():
			canvas.draw_rect(band, Color(0.035, 0.09, 0.055, 0.30))


static func pixel_text_width(value: String, scale_px: int) -> int:
	return maxi(0, value.length() * 6 - 1) * scale_px


static func pixel_text(canvas: CanvasItem, value: String, origin: Vector2, scale_px: int, color: Color) -> void:
	# Original simple 5x7 glyphs; no external font dependency or licensing.
	var cursor := origin
	for i in range(value.length()):
		var glyph: Array = GLYPHS.get(value[i], GLYPHS[" "])
		for y in range(7):
			var bits: String = glyph[y]
			for x in range(5):
				if bits[x] == "1":
					canvas.draw_rect(Rect2(cursor + Vector2(x * scale_px, y * scale_px), Vector2.ONE * scale_px), color)
		cursor.x += 6 * scale_px


static func panel(canvas: CanvasItem, area: Rect2) -> void:
	canvas.draw_rect(area, Color("#0e251d"))
	canvas.draw_rect(Rect2(area.position + Vector2(2, 2), area.size - Vector2(4, 4)), Color("#19372a"))
	canvas.draw_rect(Rect2(area.position + Vector2(2, 2), Vector2(area.size.x - 4, 2)), Color("#759548"))
	canvas.draw_rect(Rect2(area.position + Vector2(2, area.size.y - 4), Vector2(area.size.x - 4, 2)), Color("#45673b"))
	# Small geometric leaf accents only at panel ends.
	for x in [area.position.x + 6, area.end.x - 12]:
		canvas.draw_rect(Rect2(x, area.position.y + 5, 6, 3), Color("#9fba61"))
		canvas.draw_rect(Rect2(x + 2, area.position.y + 8, 3, 4), Color("#6e9850"))


static func draw_heart(canvas: CanvasItem, origin: Vector2) -> void:
	var bits := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
	for y in range(bits.size()):
		for x in range(bits[y].length()):
			if bits[y][x] == "1":
				canvas.draw_rect(Rect2(origin + Vector2(x * 3, y * 3), Vector2(3, 3)), Color("#eb7978"))


static func clock_color(remaining: float, normal: Color) -> Color:
	if remaining <= 5.0:
		return Color("#f17c72").lerp(Color("#fff0d1"), 0.5 + 0.5 * sin(remaining * TAU * 2.0))
	if remaining <= 10.0:
		return Color("#f17c72")
	if remaining <= 15.0:
		return Color("#efa45c")
	if remaining <= 30.0:
		return Color("#efd06c")
	return normal


static func draw_hud(canvas: CanvasItem, preset: int, level: int, level_count: int, seed: int, remaining: float, lives: int, tiles_left: int, weapon: String = "basic", weapon_left: float = 0.0) -> void:
	var ink := Color("#f2efd7")
	var muted := Color("#a9bd92")
	var accent := Color("#b8dd70")
	var time_color := clock_color(remaining, ink)
	panel(canvas, Rect2(128, 12, 768, 68))
	pixel_text(canvas, "LEVEL" if preset < 0 else "GENERATED", Vector2(148, 22), 2, muted)
	pixel_text(canvas, "%02d / %02d" % [level, level_count] if preset < 0 else "SEED %d" % seed, Vector2(148, 43), 3 if preset < 0 else 2, accent)
	pixel_text(canvas, "TIME", Vector2(480, 22), 2, muted)
	var seconds := maxi(0, ceili(remaining))
	var minutes := floori(float(seconds) / 60.0)
	pixel_text(canvas, "%d:%02d" % [minutes, seconds % 60], Vector2(480, 43), 3, time_color)
	pixel_text(canvas, "LIVES", Vector2(750, 22), 2, muted)
	draw_heart(canvas, Vector2(750, 46))
	pixel_text(canvas, "X %d" % lives, Vector2(780, 43), 3, ink)
	panel(canvas, Rect2(128, 866, 768, 28))
	pixel_text(canvas, "TILES LEFT", Vector2(148, 873), 2, muted)
	pixel_text(canvas, str(tiles_left), Vector2(282, 873), 2, accent)
	if preset < 0:
		draw_weapon_icon(canvas, weapon, weapon_left)


static func draw_weapon_icon(canvas: CanvasItem, weapon: String, weapon_left: float) -> void:
	canvas.draw_rect(Rect2(496, 868, 24, 24), Color("#355346"))
	if weapon != "basic" and weapon_left <= 3.0 and int(ceil(weapon_left * 6.0)) % 2 == 0:
		return
	var rules = preload("res://scripts/weapon_rules.gd")
	var ink: Color = rules.color_for(weapon)
	var center := Vector2(508, 880)
	if weapon == "bouncing":
		canvas.draw_line(center + Vector2(-8, 5), center + Vector2(-2, -6), ink, 3)
		canvas.draw_line(center + Vector2(-2, -6), center + Vector2(7, 3), ink, 3)
		canvas.draw_rect(Rect2(center + Vector2(5, 1), Vector2(4, 4)), Color("#fff1b2"))
	elif weapon == "basic":
		canvas.draw_rect(Rect2(504, 874, 8, 12), Color("#f3c65c"))
		canvas.draw_rect(Rect2(502, 876, 12, 8), Color("#f3c65c"))
		canvas.draw_rect(Rect2(504, 876, 4, 4), Color("#fff1b2"))
	else:
		for direction in rules.volley(weapon, Vector2.UP):
			canvas.draw_line(center, center + direction * 8, ink, 3)
		canvas.draw_rect(Rect2(center - Vector2(2, 2), Vector2(4, 4)), Color("#fff1b2"))
