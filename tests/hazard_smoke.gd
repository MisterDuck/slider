extends SceneTree
const Terrain = preload("res://scripts/terrain_rules.gd")
const Rules = preload("res://scripts/tile_rules.gd")
const Hazards = preload("res://scripts/hazard_system.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	if game.get_script() == null:
		_fail("Game script did not compile.")
		return
	root.add_child(game)
	game._load_campaign(5)
	game.phase = 1
	game.pickups.wait_left = 50.0
	if game.terrain.size() != 7 or not game.enemy_system.enemies.is_empty():
		_fail("Hazard fixture must contain all seven neutral tiles and no enemies.")
		return
	for cell in game.terrain:
		if Rules.is_required(game.rows, cell, game.terrain):
			_fail("Teleporters and traps must be neutral.")
			return
	var bad := Terrain.build(game.rows, [{"kind": "teleport", "cell": Vector2i(2, 1), "destination": Vector2i(0, 0)}])
	if not bad.is_empty():
		_fail("Invalid teleport destination must be rejected.")
		return
	game.player_pos = Vector2(3.5, 1.5)
	game.facing = Vector2.LEFT
	if not game._visit_hazards() or game.player_pos != Vector2(10.5, 1.5) or game.facing != Vector2.LEFT:
		_fail("One-way teleport must relocate instantly and preserve facing.")
		return
	if game._visit_hazards():
		_fail("Arrival-only tile must not teleport.")
		return
	game.player_pos = Vector2(2.5, 4.5)
	game._visit_hazards()
	if game.player_pos != Vector2(10.5, 4.5) or game._visit_hazards():
		_fail("Paired teleport must not immediately bounce back.")
		return
	game.player_pos = Vector2(11.5, 4.5)
	game._visit_hazards()
	game.player_pos = Vector2(10.5, 4.5)
	game._visit_hazards()
	if game.player_pos != Vector2(2.5, 4.5):
		_fail("Leaving and re-entering must unlock return link.")
		return
	var stock: int = game.lives
	game.effects = {"barrier": 20.0, "grip": 20.0, "freeze": 11.0}
	game.player_pos = Vector2(3.5, 6.5)
	game._visit_hazards()
	game._visit_hazards()
	if game.lives != stock or game.effects.has("barrier"):
		_fail("Barrier must absorb one continuous permanent trap contact.")
		return
	game.player_pos = Vector2(2.5, 6.5)
	game._visit_hazards()
	game.player_pos = Vector2(3.5, 6.5)
	game._visit_hazards()
	if game.phase != 6 or game.lives != stock - 1:
		_fail("Re-entry into trap must hurt despite grip or enemy freeze.")
		return
	game._reset_board()
	game.phase = 1
	var timed := Vector2i(6, 6)
	var triggered := Vector2i(10, 6)
	var hz: Variant = game.hazards
	hz.tick(2.5, Vector2i(1, 1))
	if not hz.visual_state(timed).warning or hz.visual_state(timed).phase != "safe":
		_fail("Timed trap must warn before its 3-second safe phase ends.")
		return
	hz.tick(0.5, Vector2i(1, 1))
	if hz.visual_state(timed).phase != "danger":
		_fail("Timed trap must activate at 3 seconds.")
		return
	hz.tick(2.0, Vector2i(1, 1))
	if hz.visual_state(timed).phase != "safe":
		_fail("Timed trap must become safe after 2 seconds.")
		return
	game.player_pos = Vector2(10.5, 6.5)
	game._visit_hazards()
	if hz.visual_state(triggered).phase != "warning":
		_fail("Triggered trap must start warning on entry.")
		return
	game.player_pos = Vector2(11.5, 6.5)
	game._visit_hazards()
	game.phase = 2
	game._physics_process(5.0)
	if hz.visual_state(triggered).phase != "warning":
		_fail("Pause must freeze trap warning.")
		return
	game.phase = 1
	hz.tick(0.5, Vector2i(11, 6))
	if hz.visual_state(triggered).phase != "danger":
		_fail("Triggered trap must activate even after player leaves.")
		return
	hz.tick(2.0, Vector2i(11, 6))
	if hz.visual_state(triggered).phase != "rearm":
		_fail("Triggered trap must complete its danger cycle.")
		return
	hz.tick(1.0, Vector2i(11, 6))
	if hz.visual_state(triggered).phase != "armed":
		_fail("Triggered trap must rearm after one second.")
		return
	game._reset_board()
	if hz.visual_state(timed).phase != "safe" or hz.visual_state(triggered).phase != "armed" or not game.teleport_bursts.is_empty():
		_fail("Retry must reset trap timers and teleport effects.")
		return
	# A link may deliberately arrive on a trap; no safety immunity.
	game.terrain = Terrain.build(game.rows, [{"kind": "teleport", "cell": Vector2i(2, 1), "destination": Vector2i(3, 6)}, {"kind": "trap", "cell": Vector2i(3, 6), "mode": "permanent"}])
	game._reset_board()
	game.phase = 1
	game.player_pos = Vector2(2.5, 1.5)
	stock = game.lives
	game._visit_hazards()
	if game.player_pos != Vector2(3.5, 6.5) or game.phase != 6 or game.lives != stock - 1:
		_fail("Teleport arrival must take normal trap damage.")
		return
	# An existing hostile shot at the destination must hit immediately,
	# even when the player could otherwise steer away in the same tick.
	game._load_campaign(5)
	game.phase = 1
	game.lives = 3
	game.enemy_system.projectiles.append({"pos": Vector2(10.5, 1.5), "dir": Vector2.RIGHT})
	game.player_pos = Vector2(3.5, 1.5)
	game._visit_hazards()
	if game.phase != 6 or game.lives != 2 or not game.enemy_system.projectiles.is_empty():
		_fail("Teleport arrival must check hostile projectile overlap immediately.")
		return
	# A designer link can lead to unsupported floor in a mixed fixture.
	game.terrain = Terrain.build(game.rows, [{"kind": "teleport", "cell": Vector2i(2, 1), "destination": Vector2i(3, 6)}, {"kind": "gap", "cell": Vector2i(3, 6)}])
	game._reset_board()
	game.phase = 1
	game.lives = 3
	game.effects["barrier"] = 20.0
	game.player_pos = Vector2(2.5, 1.5)
	game._visit_hazards()
	if game.phase != 6 or game.lives != 2 or game.player_pos != Vector2(3.5, 6.5):
		_fail("Arrival over unsupported ground must fall before painting or moving.")
		return
	print("PASS: neutral hazards, teleport links/lock, trap cycles, barrier/grip, pause/retry, arrival damage")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
