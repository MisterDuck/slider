extends RefCounted
## Test-only bot. It drives production InputMap actions and a fixed 60 Hz game tick.

const TileRules = preload("res://scripts/tile_rules.gd")
const FIXED_DELTA := 1.0 / 60.0
const ACTIONS := ["move_up", "move_right", "move_down", "move_left"]
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var profile: Dictionary
var seed_value: int


func _init(bot_profile: Dictionary, deterministic_seed: int) -> void:
	profile = bot_profile.duplicate(true)
	seed_value = deterministic_seed


func run(game: Node, level: Dictionary) -> Dictionary:
	match str(profile.get("strategy", "generator_witness")):
		"generator_witness":
			return _run_witness(game, level)
		"seeded_wander":
			return _run_wander(game)
		_:
			return {"profile": profile.get("name", "unknown"), "seed": seed_value, "error": "Unknown bot strategy."}


func _run_witness(game: Node, level: Dictionary) -> Dictionary:
	var stats := _start_stats(game, "generator_witness")
	var frames_per_edge: int = int(profile.get("frames_per_edge", 15))
	for direction: Vector2i in level.witness:
		if game.phase != 1 or stats.frames >= int(profile.get("max_frames", 30000)):
			break
		var target: Vector2i = game.player + direction
		var action: String = _action_for(direction)
		_set_direction(action)
		for _frame in frames_per_edge:
			if game.phase != 1:
				break
			game._physics_process(FIXED_DELTA)
			stats.frames += 1
		stats.edges_attempted += 1
		stats.moves_completed += int(game.player == target)
		stats.blocked_actions += int(game.player != target)
		if game.player != target:
			stats.blocked_at = [target.x, target.y]
			break
	_set_direction("")
	return _finish_stats(game, stats)


func _run_wander(game: Node) -> Dictionary:
	var stats := _start_stats(game, "seeded_wander")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var choices := [Vector2i.ZERO, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var hold_frames := maxi(1, int(profile.get("hold_frames", 15)))
	var budget := maxi(1, int(profile.get("frames", 1800)))
	var action := ""
	var start: Vector2 = game.player_pos
	for frame in budget:
		if frame % hold_frames == 0:
			var choice := rng.randi_range(-1, ACTIONS.size() - 1)
			action = ACTIONS[choice] if choice >= 0 else ""
			_set_direction(action)
			stats.actions += 1
		var previous: Vector2 = game.player_pos
		if game.phase == 1:
			game._physics_process(FIXED_DELTA)
		stats.frames += 1
		stats.wall_stops += int(game.player_pos.distance_to(previous) < 0.00001 and not action.is_empty())
		stats.invalid_positions += int(not TileRules.can_occupy(game.rows, game.player_pos))
		if game.phase != 1 or stats.invalid_positions > 0:
			break
	_set_direction("")
	stats.start_position = [start.x, start.y]
	return _finish_stats(game, stats)


func _start_stats(game: Node, strategy: String) -> Dictionary:
	game.set_physics_process(false)
	_set_direction("")
	return {
		"profile": profile.get("name", strategy),
		"strategy": strategy,
		"seed": seed_value,
		"generator_version": game.Generator.VERSION,
		"preset": game.preset,
		"frames": 0,
		"simulated_seconds": 0.0,
		"actions": 0,
		"edges_attempted": 0,
		"moves_completed": 0,
		"blocked_actions": 0,
		"wall_stops": 0,
		"invalid_positions": 0,
		"tiles_before": game.dirty_count,
		"time_before": game.remaining,
	}


func _finish_stats(game: Node, stats: Dictionary) -> Dictionary:
	_set_direction("")
	stats.frames = int(stats.frames)
	stats.simulated_seconds = float(stats.frames) * FIXED_DELTA
	stats.tiles_after = game.dirty_count
	stats.time_after = game.remaining
	stats.final_phase = game.phase
	stats.end_position = [game.player_pos.x, game.player_pos.y]
	stats.completed = game.dirty_count == 0 and game.phase == 3 # WON
	stats.valid_position = TileRules.can_occupy(game.rows, game.player_pos)
	return stats


func _set_direction(action: String) -> void:
	for candidate in ACTIONS:
		if candidate == action:
			Input.action_press(candidate)
		else:
			Input.action_release(candidate)


func _action_for(direction: Vector2i) -> String:
	for index in DIRECTIONS.size():
		if DIRECTIONS[index] == direction:
			return ACTIONS[index]
	return ""
