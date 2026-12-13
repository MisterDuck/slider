extends RefCounted
const Weapons = preload("res://scripts/weapon_rules.gd")


static func draw_orb(canvas: CanvasItem, center: Vector2, kind: String, radius: float) -> void:
	var ink := Color("#ddd5ab")
	match kind:
		"bronze": ink = Color("#c18a50")
		"silver": ink = Color("#c5dce6")
		"gold": ink = Color("#ffd35d")
		"speed": ink = Color("#f4e365")
		"barrier": ink = Color("#8ae8ff")
		"grip": ink = Color("#a8d5a2")
		"life": ink = Color("#fb8b95")
		"warp": ink = Color("#d9a2ff")
		"triple", "four", "eight", "bouncing": ink = Weapons.color_for(kind)
	canvas.draw_circle(center, radius, Color("#26313b"))
	canvas.draw_circle(center, radius * 0.84, ink.darkened(0.35))
	canvas.draw_arc(center, radius * 0.88, 0.0, TAU, 24, ink, maxf(1.0, radius * 0.12))
	var unit := radius / 9.0
	var stroke := maxf(1.0, unit * 1.5)
	if kind in ["bronze", "silver", "gold"]:
		canvas.draw_line(center + Vector2(-4, -5) * unit, center + Vector2(4, -5) * unit, ink, stroke)
		canvas.draw_line(center + Vector2(-4, 5) * unit, center + Vector2(4, 5) * unit, ink, stroke)
		canvas.draw_line(center + Vector2(-4, -5) * unit, center + Vector2(4, 5) * unit, ink, stroke)
		canvas.draw_line(center + Vector2(4, -5) * unit, center + Vector2(-4, 5) * unit, ink, stroke)
	elif kind == "barrier":
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-5,-5)*unit, center + Vector2(5,-5)*unit, center + Vector2(4,2)*unit, center + Vector2(0,6)*unit, center + Vector2(-4,2)*unit]), ink)
	elif kind == "speed":
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-1,-6)*unit, center + Vector2(5,-6)*unit, center + Vector2(1,-1)*unit, center + Vector2(5,-1)*unit, center + Vector2(-3,6)*unit, center + Vector2(-1,1)*unit, center + Vector2(-5,1)*unit]), ink)
	elif kind == "grip":
		canvas.draw_rect(Rect2(center + Vector2(-4,-5)*unit, Vector2(4,9)*unit), ink)
		canvas.draw_rect(Rect2(center + Vector2(-4,2)*unit, Vector2(10,4)*unit), ink)
	elif kind == "life":
		canvas.draw_circle(center + Vector2(-2,-2)*unit, 3*unit, ink)
		canvas.draw_circle(center + Vector2(2,-2)*unit, 3*unit, ink)
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-5,0)*unit, center + Vector2(5,0)*unit, center + Vector2(0,6)*unit]), ink)
	elif kind == "warp":
		canvas.draw_rect(Rect2(center - Vector2(4,6)*unit, Vector2(8,12)*unit), ink, false, stroke)
		canvas.draw_circle(center + Vector2(2,1)*unit, unit, ink)
	elif kind == "bouncing":
		canvas.draw_line(center + Vector2(-5,4)*unit, center + Vector2(-1,-5)*unit, ink, stroke)
		canvas.draw_line(center + Vector2(-1,-5)*unit, center + Vector2(5,3)*unit, ink, stroke)
	else:
		for heading in Weapons.volley(kind, Vector2.UP):
			canvas.draw_line(center, center + heading * radius * 0.65, ink, stroke)
		canvas.draw_circle(center, unit*1.5, ink)
