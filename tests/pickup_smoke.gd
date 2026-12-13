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
	# Mystery distribution and eligibility are deterministic with a seeded RNG.
	if not Pickups.eligible_weights(3, 9).has("mystery"):
		_fail("Mystery must be back in the normal spawn pool.")
		return
	var positive_count := 0
	for i in range(5000):
		var outcome := scheduler.choose_mystery(false, false, false, false)
		if outcome in ["life", "freeze", "lose_weapon", "spawn_enemies", ""]:
			_fail("Mystery must exclude ineligible outcomes.")
			return
		if Pickups.POSITIVE_WEIGHTS.has(outcome):
			positive_count += 1
	if absf(float(positive_count) / 5000.0 - 0.6) > 0.035:
		_fail("Category-first selection must preserve the 60/40 split.")
		return
	game._load_campaign(0)
	game.phase = 1
	game._resolve_mystery("reduced")
	if game._movement_speed() != 3.0:
		_fail("Reduced speed must multiply by 0.75.")
		return
	game._resolve_mystery("speed")
	if game._movement_speed() != 4.5:
		_fail("Speed effects must multiply independently.")
		return
	game._resolve_mystery("reverse")
	if Vector2(game._control_direction(Vector2(1, 1))).distance_to(Vector2(-1, -1).normalized()) > 0.001:
		_fail("Reversal must invert both axes.")
		return
	game._resolve_mystery("freeze")
	var foe_pos: Vector2 = game.enemy_system.enemies[0].pos
	var portal_left: float = game.enemy_system.portals[0].remaining
	game.enemy_system.projectiles.append({"pos": game.player_pos, "dir": Vector2.RIGHT})
	var stock: int = game.lives
	game.pickups.wait_left = 50.0
	game._physics_process(10.0)
	if game.lives != stock or game.effects.freeze != 1.0 or game.enemy_system.enemies[0].pos != foe_pos or game.enemy_system.portals[0].remaining != portal_left:
		_fail("Freeze must suspend enemies, contact, projectiles and portals through warning.")
		return
	game._physics_process(1.0)
	if game.effects.has("freeze") or game.lives != stock:
		_fail("Freeze warning must finish before resuming enemy simulation.")
		return
	game.enemy_system.projectiles.clear()
	game._resolve_mystery("spawn_enemies")
	if game.enemy_system.pending_mystery.size() != 2:
		_fail("Mystery must reserve two valid positions if capacity allows.")
		return
	for pending in game.enemy_system.pending_mystery:
		if Vector2(pending.pos).distance_to(game.player_pos) < 3.0 or pending.kind != "puff":
			_fail("Mystery spawn must use visible distant positions and level roster.")
			return
	game.enemy_system.tick_mystery(game.rows, 0.25)
	if game.enemy_system.enemies.size() != 1:
		_fail("Mystery enemies must warn before appearing.")
		return
	game.enemy_system.tick_mystery(game.rows, 0.25)
	if game.enemy_system.enemies.size() != 3 or not game.enemy_system.pending_mystery.is_empty():
		_fail("Mystery warning must resolve into enemies.")
		return
	game.enemy_system.cap = 4
	game._resolve_mystery("spawn_enemies")
	if game.enemy_system.pending_mystery.size() != 1 or game.enemy_system.available_slots() != 0:
		_fail("One available slot must produce exactly one reserved mystery spawn.")
		return
	game._equip_weapon("eight")
	game._resolve_mystery("lose_weapon")
	if game.active_weapon != "basic":
		_fail("Lose weapon must restore basic.")
		return
	game.remaining = 5.0
	game._apply_pickup("barrier")
	stock = game.lives
	game._resolve_mystery("lose_time")
	if game.remaining != 0.0 or game.lives != stock - 1 or game.phase != 4:
		_fail("Negative time can cause timeout even with barrier.")
		return
	print("PASS: direct pickups, mystery eligibility/60-40, freeze, reversal, multiplicative speed and spawn reservations")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
