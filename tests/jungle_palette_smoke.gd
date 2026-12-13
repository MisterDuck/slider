extends SceneTree
const Art = preload("res://art/jungle/floor_v5/connected_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Art.CORNERS.get_size() != Vector2(128, 64):
		_fail("Expected four dedicated 32px corner tiles and two color states.")
		return
	var rows: Array[String] = ["######", "#....#", "#....#", "######"]
	var expected := {Vector2i(0, 0): 0, Vector2i(5, 0): 1, Vector2i(0, 3): 2, Vector2i(5, 3): 3}
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var cell := Vector2i(x, y)
			if Art.corner_index(rows, cell) != expected.get(cell, -1):
				_fail("Only true map corners may use a corner tile.")
				return
	for pair in [[Art.FLOOR_V5, Art.FLOOR], [Art.PANELS_V5, Art.PANELS]]:
		var old: Image = pair[0].get_image()
		var fresh: Image = pair[1].get_image()
		if old.get_size() != fresh.get_size():
			_fail("Recolor must retain native atlas dimensions.")
			return
		var half := fresh.get_height() >> 1
		for y in range(half):
			for x in range(fresh.get_width()):
				var gray := fresh.get_pixel(x, y)
				var color := fresh.get_pixel(x, y + half)
				if gray != old.get_pixel(x, y) or absf(gray.r - (0.299 * color.r + 0.587 * color.g + 0.114 * color.b)) > 0.006:
					_fail("Gray artwork or matched luminance changed.")
					return
	print("PASS: unchanged gray floor, matched recolor, true map corners")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
