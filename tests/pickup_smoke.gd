extends SceneTree
const Pickups = preload("res://scripts/pickup_system.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scheduler := Pickups.new()
	scheduler.rng.seed = 42
	var rows: Array[String] = ["########", "#..E...#", "#......#", "########"]
	var view := Rect2(0, 0, 4, 4)
	var total := 0
	for weight in Pickups.WEIGHTS.values():
		total += int(weight)
	if total != 100 or Pickups.eligible_weights(9, 9).has("life"):
		_fail("Weights must total 100 and exclude capped life.")
		return
	scheduler.reset(true)
	if scheduler.wait_left < 0.0 or scheduler.wait_left > 50.0:
		_fail("First spawn delay must be 0–50 seconds.")
		return
	scheduler.wait_left = 1.0
	scheduler.tick(rows, view, 3, 9, 1.0)
	if scheduler.active.is_empty() or not view.has_point(scheduler.active.pos) or float(scheduler.active.left) != 7.5:
		_fail("Spawn must be visible and start with full lifetime.")
		return
	var pos: Vector2 = scheduler.active.pos
	scheduler.tick(rows, Rect2(4, 0, 4, 4), 3, 9, 3.0)
	if scheduler.active.pos != pos or absf(float(scheduler.active.left) - 4.5) > 0.001:
		_fail("Offscreen pickup must remain in place and age.")
		return
	scheduler.tick(rows, view, 3, 9, 4.5)
	if not scheduler.active.is_empty() or scheduler.wait_left < 15.0 or scheduler.wait_left > 65.0:
		_fail("Expiration must trigger 15–65 second gap.")
		return
	scheduler.place("bronze", Vector2(2.5, 1.5))
	if scheduler.collect(Vector2(2.5, 1.5)) != "bronze" or scheduler.collect(Vector2(2.5, 1.5)) != "" or scheduler.wait_left < 15.0:
		_fail("Collection must remove once and start the gap.")
		return
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	game._load_campaign(0)
	game.phase = 1
	game.remaining = 200.0
	for kind in ["bronze", "silver", "gold"]:
		game.pickups.place(kind, game.player_pos)
		game._collect_pickup()
	if game.remaining != 260.0:
		_fail("Hourglass bonuses must be uncapped and correct.")
		return
	game._apply_pickup("triple")
	game._apply_pickup("speed")
	game._apply_pickup("grip")
	game._apply_pickup("barrier")
	if game.active_weapon != "triple" or game._movement_speed() != 6.0 or game.effects.size() != 3:
		_fail("Independent utilities must coexist with weapon.")
		return
	game._tick_effects(7.0)
	game._apply_pickup("speed")
	if game.effects.speed != 20.0 or game.effects.grip != 13.0:
		_fail("Refresh must affect only its own timer.")
		return
	game.phase = 2
	var wait_before: float = game.pickups.wait_left
	game._physics_process(10.0)
	if game.effects.speed != 20.0 or game.pickups.wait_left != wait_before:
		_fail("Pause must freeze pickup and utility timers.")
		return
	game.phase = 1
	game._damage_player()
	if game.effects.has("barrier") or game.lives != 3 or game.phase != 1:
		_fail("Barrier must absorb one hit.")
		return
	game._apply_pickup("life")
	if game.lives != 4:
		_fail("Life pickup must add one.")
		return
	game.lives = 9
	game._apply_pickup("life")
	if game.lives != 9:
		_fail("Extra life must respect cap.")
		return
	game._apply_pickup("barrier")
	game.remaining = 0.01
	game._physics_process(0.02)
	if game.phase != 4 or game.lives != 8:
		_fail("Timeout must bypass barrier.")
		return
	game._reset_board()
	game.phase = 1
	if not game.effects.is_empty() or not game.pickups.active.is_empty() or game.active_weapon != "basic":
		_fail("Retry must clear pickup and effects.")
		return
	var dirty: int = game.dirty_count
	game._apply_pickup("warp")
	if game.phase != 3 or not game.warped or game.dirty_count != dirty or game.scenery_fade != 0.0:
		_fail("Warp must not falsely complete objectives.")
		return
	game._process(2.0)
	if game.scenery_fade != 0.0:
		_fail("Warp must not restore skipped scenery.")
		return
	print("PASS: pickup schedule, offscreen lifetime, weights, time, utilities, cap, barrier, pause, warp")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
