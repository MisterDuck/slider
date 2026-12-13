extends SceneTree
const Art = preload("res://art/jungle/living_floor/living_renderer.gd")
const Connected = preload("res://art/jungle/floor_v5/connected_renderer.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var img := Art.ATLAS.get_image()
	if img.get_size() != Vector2i(480, 384):
		_fail("Expected five 96px material columns, two variants per state.")
		return
	var non_recolor := 0
	for y in range(192):
		for x in range(480):
			var dormant := img.get_pixel(x, y)
			var live := img.get_pixel(x, y + 192)
			if dormant.a < 0.99 or live.a < 0.99 or absf(dormant.r - dormant.g) > 0.004 or absf(dormant.r - dormant.b) > 0.004:
				_fail("Dormant materials must be opaque grayscale; live floor opaque.")
				return
			if absf(dormant.r - (live.r * 0.299 + live.g * 0.587 + live.b * 0.114)) > 0.025:
				non_recolor += 1
	if non_recolor < 10000:
		_fail("Living art must be more than a desaturated/recolored copy.")
		return
	var seen := {}
	var same_neighbor := 0
	for y in range(12):
		for x in range(34):
			var cell := Vector2i(x, y)
			var patch := Art.patch_for(cell)
			var origin := Art.source_origin(cell)
			seen[Art.material_for_patch(patch)] = true
			if origin.x < 0 or origin.x + 32 > 480 or origin.y < 0 or origin.y + 32 > 192 or origin != Art.source_origin(cell):
				_fail("Material mapping must be deterministic and inside the atlas.")
				return
			if patch == Art.patch_for(cell + Vector2i.RIGHT):
				same_neighbor += 1
	if seen.size() != 5 or same_neighbor < 100:
		_fail("Expected mixed material regions with adjacent connected cells.")
		return
	if not Connected.USE_LIVING_FLOOR:
		_fail("New floor preview must be enabled.")
		return
	print("PASS: mixed living materials, grayscale dormant state, distinct restored art and stable patch mapping")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
