extends SceneTree
## Captures a real renderer frame under Xvfb. Set QA_SCREENSHOT_PATH first.


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var path := OS.get_environment("QA_SCREENSHOT_PATH")
	if path.is_empty():
		push_error("QA_SCREENSHOT_PATH must point to the screenshot output.")
		quit(2)
		return
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game._load_campaign(1)
	game.phase = 1 # PLAYING
	game.player_pos = Vector2(8.5, 5.5)
	game._update_hud()
	game.queue_redraw()
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	var error := image.save_png(path)
	if error != OK:
		push_error("Could not save QA screenshot: %s" % error_string(error))
		quit(1)
		return
	print("QA_SCREENSHOT:", path)
	quit(0)
