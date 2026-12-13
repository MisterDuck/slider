extends RefCounted
## Authored terrain metadata; ordinary row geometry stays compatible with
## existing enemy navigation, projectile rules and static generated maps.
const SLIDE_SPEED := 6.0
const SLOW_FACTOR := 0.5
const CONVEYOR_SPEED := 2.0
const Rules = preload("res://scripts/tile_rules.gd")
const KINDS := ["slippery", "slow", "conveyor", "teleport", "trap", "explosive", "gap"]
const CARDINAL := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]


static func build(rows: Array[String], definitions: Array) -> Dictionary:
	var result: Dictionary = {}
	for definition in definitions:
		var kind: String = definition.get("kind", "")
		if kind not in KINDS:
			continue
		var direction: Vector2 = definition.get("direction", Vector2.ZERO)
		if kind == "conveyor" and direction not in CARDINAL:
			continue
		var data := {"kind": kind, "direction": direction}
		if kind == "teleport":
			if definition.has("destination"):
				var destination: Vector2i = definition.destination
				if destination == definition.get("cell", Vector2i(-1, -1)) or not Rules.can_occupy(rows, Vector2(destination) + Vector2(0.5, 0.5)):
					continue
				data["destination"] = destination
		elif kind == "trap":
			var mode: String = definition.get("mode", "permanent")
			if mode not in ["permanent", "timed", "triggered"]:
				continue
			data["mode"] = mode
			data["safe"] = maxf(0.001, float(definition.get("safe", 3.0)))
			data["danger"] = maxf(0.001, float(definition.get("danger", 2.0)))
			data["delay"] = maxf(0.001, float(definition.get("delay", 0.5)))
			data["rearm"] = maxf(0.001, float(definition.get("rearm", 1.0)))
		var region: Rect2i = definition.get("rect", Rect2i())
		if definition.has("cell"):
			region = Rect2i(Vector2i(definition.cell), Vector2i.ONE)
		if kind == "teleport" and region.size != Vector2i.ONE:
			continue
		for y in range(maxi(0, region.position.y), mini(rows.size(), region.end.y)):
			for x in range(maxi(0, region.position.x), mini(rows[y].length(), region.end.x)):
				if rows[y][x] == "." and not result.has(Vector2i(x, y)):
					result[Vector2i(x, y)] = data.duplicate()
	return result


static func at(terrain: Dictionary, pos: Vector2) -> Dictionary:
	return terrain.get(Vector2i(floori(pos.x), floori(pos.y)), {})


static func nearest_heading(direction: Vector2) -> Vector2:
	if direction == Vector2.ZERO:
		return Vector2.ZERO
	return Vector2.from_angle(roundf(direction.angle() / (PI / 4.0)) * PI / 4.0)


static func velocity(tile: Dictionary, control: Vector2, speed: float, grip: bool, slide: Vector2) -> Vector2:
	control = control.normalized()
	if grip:
		return control * speed
	match tile.get("kind", ""):
		"slippery":
			if slide != Vector2.ZERO:
				return slide.normalized() * SLIDE_SPEED
		"slow":
			return control * speed * SLOW_FACTOR
		"conveyor":
			var direction: Vector2 = tile.get("direction", Vector2.ZERO)
			return control * speed + direction * CONVEYOR_SPEED
	return control * speed


static func draw_tile(canvas: CanvasItem, rect: Rect2, viewport: Rect2, tile: Dictionary, restored: float, state: Dictionary = {}) -> void:
	# Placeholder visual language: ice blue (neutral), mud stipple and
	# arrows with gray/restored states. Nothing extends past the viewport.
	var clipped := rect.grow(-2.0).intersection(viewport)
	if not clipped.has_area():
		return
	var center := rect.get_center()
	var kind: String = tile.get("kind", "")
	var base := Color("#86919a")
	var accent := Color("#d1d8d7")
	match kind:
		"slippery":
			base = Color("#557f99")
			accent = Color("#a7e4f3")
		"slow":
			base = Color("#777673").lerp(Color("#645337"), restored)
			accent = Color("#b9b8af").lerp(Color("#d4b485"), restored)
		"conveyor":
			base = Color("#666d70").lerp(Color("#456a52"), restored)
			accent = Color("#b2babc").lerp(Color("#b9e297"), restored)
		"teleport":
			base = Color("#315963")
			accent = Color("#7cf0db")
		"gap":
			base = Color("#152b37")
			accent = Color("#35586b")
		"explosive":
			base = Color("#74716d").lerp(Color("#8a704a"), restored)
			accent = Color("#c9c4b7").lerp(Color("#f4c778"), restored)
			if state.get("hole", false):
				base = Color("#151b23")
				accent = Color("#35434c")
			elif state.has("fuse"):
				base = Color("#ad4436") if int(ceil(float(state.fuse) * 12.0)) % 2 == 0 else Color("#d78b45")
				accent = Color("#fff0ab")
		"trap":
			base = Color("#554d4c")
			accent = Color("#aab5b3")
			if state.get("phase", "") == "danger":
				base = Color("#7b3938")
				accent = Color("#ffe0b3")
			elif state.get("warning", false):
				base = Color("#8b6538")
				accent = Color("#ffdc72")
	canvas.draw_rect(clipped, base)
	# Clip symbols by omitting them on partial edge tiles.
	if not viewport.encloses(rect.grow(-8.0)):
		return
	match kind:
		"slippery":
			for offset in [-12, 8]:
				canvas.draw_line(center + Vector2(-18, offset + 8), center + Vector2(18, offset - 8), accent, 3)
		"slow":
			for offset in [-15, 0, 15]:
				canvas.draw_rect(Rect2(center + Vector2(-17, offset), Vector2(12, 4)), accent)
				canvas.draw_rect(Rect2(center + Vector2(5, offset - 3), Vector2(10, 4)), accent)
		"conveyor":
			var direction: Vector2 = tile.direction
			var side := direction.orthogonal()
			for offset in [-10, 10]:
				var tip: Vector2 = center + direction * (float(offset) + 7.0)
				canvas.draw_line(tip - direction * 11 + side * 9, tip, accent, 4)
				canvas.draw_line(tip - direction * 11 - side * 9, tip, accent, 4)
		"teleport":
			canvas.draw_arc(center, 21.0, 0.0, TAU, 24, accent, 3.0)
			canvas.draw_arc(center, 13.0, 0.0, TAU, 16, accent, 2.0)
			if tile.has("destination"):
				canvas.draw_line(center + Vector2(-7, 0), center + Vector2(8, 0), accent, 3.0)
				canvas.draw_line(center + Vector2(2, -6), center + Vector2(8, 0), accent, 3.0)
				canvas.draw_line(center + Vector2(2, 6), center + Vector2(8, 0), accent, 3.0)
		"trap":
			var raised: bool = str(state.get("phase", "")) == "danger"
			var warning := bool(state.get("warning", false))
			var height := 19.0 if raised else (7.0 if warning else 3.0)
			for x in [-15, 0, 15]:
				for y in [-12, 12]:
					var foot := center + Vector2(x, y)
					canvas.draw_rect(Rect2(foot - Vector2(5, 2), Vector2(10, 5)), Color("#292e33"))
					canvas.draw_colored_polygon(PackedVector2Array([foot + Vector2(-5, 1), foot + Vector2(0, -height), foot + Vector2(5, 1)]), accent)
		"gap":
			for offset in [-12, 12]:
				canvas.draw_line(center + Vector2(-20, offset), center + Vector2(20, offset), accent, 2.0)
		"explosive":
			if state.get("hole", false):
				canvas.draw_rect(Rect2(center - Vector2(21, 21), Vector2(42, 42)), accent, false, 3.0)
			else:
				canvas.draw_polyline(PackedVector2Array([center + Vector2(-22, -20), center + Vector2(-7, -6), center + Vector2(-15, 6), center + Vector2(7, 10), center + Vector2(16, 24)]), accent, 3.0)
				canvas.draw_line(center + Vector2(-7, -6), center + Vector2(22, -14), accent, 3.0)
