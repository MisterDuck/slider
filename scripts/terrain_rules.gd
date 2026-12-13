extends RefCounted
## Authored terrain metadata; ordinary row geometry stays compatible with
## existing enemy navigation, projectile rules and static generated maps.
const SLIDE_SPEED := 6.0
const SLOW_FACTOR := 0.5
const CONVEYOR_SPEED := 2.0
const KINDS := ["slippery", "slow", "conveyor"]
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
		var region: Rect2i = definition.get("rect", Rect2i())
		for y in range(maxi(0, region.position.y), mini(rows.size(), region.end.y)):
			for x in range(maxi(0, region.position.x), mini(rows[y].length(), region.end.x)):
				if rows[y][x] == ".":
					result[Vector2i(x, y)] = {"kind": kind, "direction": direction}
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


static func draw_tile(canvas: CanvasItem, rect: Rect2, viewport: Rect2, tile: Dictionary, restored: float) -> void:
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
				var tip := center + direction * (offset + 7)
				canvas.draw_line(tip - direction * 11 + side * 9, tip, accent, 4)
				canvas.draw_line(tip - direction * 11 - side * 9, tip, accent, 4)
