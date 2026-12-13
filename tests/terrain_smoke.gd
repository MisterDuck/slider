extends SceneTree
const Terrain = preload("res://scripts/terrain_rules.gd")
const Rules = preload("res://scripts/tile_rules.gd")


func _initialize() -> void:
	call_deferred("_run")


func _near(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 0.015


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(4)
	game.phase = 1
	if game.terrain.is_empty() or not game.enemy_system.enemies.is_empty() or game.LEVEL_CODES[4] != "T5RN":
		_fail("Terrain fixture must contain special floor but no enemies.")
		return
	var rows: Array[String] = game.rows
	var ice := Vector2i(3, 1)
	var slow := Vector2i(2, 4)
	var belt := Vector2i(2, 6)
	if Rules.is_required(rows, ice, game.terrain) or not Rules.is_required(rows, slow, game.terrain) or not Rules.is_required(rows, belt, game.terrain):
		_fail("Ice must be neutral; slow and belt must be required.")
		return
	var objective_before: int = game.dirty_count
	game.player_pos = Vector2(ice) + Vector2(0.5, 0.5)
	game._paint_overlap()
	if game.dirty_count != objective_before or game.clean_cells.has(ice):
		_fail("Ice must never count as restored.")
		return
	game.player_pos = Vector2(slow) + Vector2(0.5, 0.5)
	game._paint_overlap()
	game.player_pos = Vector2(belt) + Vector2(0.5, 0.5)
	game._paint_overlap()
	if game.dirty_count != objective_before - 2:
		_fail("Slow and conveyor floor must each restore once.")
		return
	# Slow movement and independent speed modifiers.
	game.player_pos = Vector2(3.5, 4.5)
	game._advance_movement(Vector2.RIGHT, 0.25)
	if not _near(game.player_pos, Vector2(4.0, 4.5)):
		_fail("Slow terrain must halve base speed.")
		return
	game.effects = {"speed": 20.0, "reduced": 10.0}
	game.player_pos = Vector2(3.5, 4.5)
	game._advance_movement(Vector2.RIGHT, 0.2)
	if not _near(game.player_pos, Vector2(3.95, 4.5)):
		_fail("Slow terrain must multiply both speed modifiers.")
		return
	game.effects["grip"] = 20.0
	game.player_pos = Vector2(3.5, 4.5)
	game._advance_movement(Vector2.RIGHT, 0.2)
	if not _near(game.player_pos, Vector2(4.4, 4.5)):
		_fail("Grip must remove only terrain penalty.")
		return
	game.effects.clear()
	game.player_pos = Vector2(3.5, 6.5)
	game._advance_movement(Vector2.ZERO, 0.25)
	if not _near(game.player_pos, Vector2(4.0, 6.5)):
		_fail("Conveyor must push idle player two tiles/sec.")
		return
	game.player_pos = Vector2(3.5, 6.5)
	game._advance_movement(Vector2.LEFT, 0.25)
	if not _near(game.player_pos, Vector2(3.0, 6.5)):
		_fail("Steering against belt must remain possible.")
		return
	game.player_pos = Vector2(3.5, 6.5)
	game._advance_movement(Vector2.UP, 0.1)
	if not _near(game.player_pos, Vector2(3.7, 6.1)):
		_fail("Conveyor must add push to perpendicular input.")
		return
	game.effects["grip"] = 20.0
	game.player_pos = Vector2(3.5, 6.5)
	game._advance_movement(Vector2.ZERO, 0.25)
	if not _near(game.player_pos, Vector2(3.5, 6.5)):
		_fail("Grip must negate belt push.")
		return
	game.effects = {"speed": 20.0, "reduced": 10.0}
	game.player_pos = Vector2(2.9, 1.5)
	game._advance_movement(Vector2.RIGHT, 0.1)
	if game.slide_direction != Vector2.RIGHT:
		_fail("Ice entry must lock the incoming heading.")
		return
	var before: Vector2 = game.player_pos
	game._advance_movement(Vector2.LEFT, 0.2)
	if not _near(game.player_pos, before + Vector2(1.2, 0)):
		_fail("Ice must move at 6 despite opposite input and speed modifiers.")
		return
	before = game.player_pos
	game._advance_movement(Vector2.ZERO, 0.1)
	if not _near(game.player_pos, before + Vector2(0.6, 0)):
		_fail("Releasing input must not stop an ice slide.")
		return
	game.shots.clear()
	game.shot_cooldown = 0.0
	game._fire()
	if game.shots.is_empty() or not _near(game.shots[0].dir, Vector2.RIGHT):
		_fail("Slide-facing must determine basic attack direction.")
		return
	game.effects["grip"] = 20.0
	game._advance_movement(Vector2.ZERO, 0.1)
	if game.slide_direction != Vector2.ZERO:
		_fail("Grip must cancel locked slide immediately.")
		return
	game.effects.clear()
	game.player_pos = Vector2(6.8, 1.5)
	game.slide_direction = Vector2.RIGHT
	game._advance_movement(Vector2.ZERO, 0.2)
	if game.slide_direction != Vector2.ZERO or game.player_pos.x < 7.0 or game.player_pos.x > 7.1:
		_fail("Ice exit must restore control and stop uncommanded motion.")
		return
	game.player_pos = Vector2(1.5, 9.5)
	game.slide_direction = Vector2.LEFT
	game._advance_movement(Vector2.ZERO, 0.5)
	if game.slide_direction != Vector2.ZERO or not Rules.can_occupy(rows, game.player_pos):
		_fail("Wall must stop slide immediately without entering wall.")
		return
	game._advance_movement(Vector2.RIGHT, 0.1)
	if game.player_pos.x <= 1.5:
		_fail("Control must return after wall stop.")
		return
	game.phase = 2
	before = game.player_pos
	game._physics_process(1.0)
	if game.player_pos != before:
		_fail("Pause must freeze sliding.")
		return
	game._reset_board()
	game.phase = 1
	if game.slide_direction != Vector2.ZERO or not game.effects.is_empty() or game.dirty_count != objective_before:
		_fail("Retry must reset slide, effects and objectives.")
		return
	print("PASS: typed terrain objectives, slow, conveyor, ice lock/exit/wall, grip, facing, pause, retry")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
