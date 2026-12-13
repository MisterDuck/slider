extends GdUnitTestSuite
## Integration tests for controller actions and deterministic gameplay bots.

const Generator = preload("res://scripts/level_generator.gd")
const PlayerBot = preload("res://qa/bots/player_bot.gd")
const BOT_CONFIG_PATH := "res://qa/profiles/bots.json"
const DEFAULT_SEED := 638013314


func test_controller_action_opens_level_code_entry() -> void:
	var runner := scene_runner("res://scenes/graybox.tscn")
	await runner.simulate_frames(1)
	var game: Variant = runner.scene()
	runner.simulate_action_pressed("move_down")
	await runner.await_input_processed()
	assert_int(game.menu_index).is_equal(1)
	runner.simulate_action_pressed("confirm")
	await runner.await_input_processed()
	assert_int(game.phase).is_equal(8) # CODE_ENTRY


func test_release_presets_exclude_qa_and_test_resources() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_bool(presets.contains("tests/**,qa/**,addons/gdUnit4/**,tools/**")).is_true()
	assert_bool(presets.contains("docs/**,reference/**")).is_true()


func test_configured_bot_plays_deterministic_gameplay_scenario() -> void:
	var profile_name := OS.get_environment("QA_BOT_PROFILE")
	if profile_name.is_empty():
		profile_name = "certified_witness"
	var stats: Dictionary = await _run_bot_profile(profile_name, _qa_seed())
	_write_gameplay_stats(stats)
	assert_bool(stats.valid_position).is_true()
	assert_int(stats.invalid_positions).is_equal(0)
	assert_int(stats.seed).is_equal(_qa_seed())
	assert_bool(stats.frames <= stats.max_frames).is_true()
	if stats.strategy == "generator_witness":
		assert_bool(stats.completed).is_true()
		assert_int(stats.tiles_after).is_equal(0)
		assert_int(stats.blocked_actions).is_equal(0)
	else:
		assert_bool(stats.frames > 0).is_true()


func test_seeded_wander_replays_identically() -> void:
	var deterministic_seed := _qa_seed() ^ 0x5eed123
	var first: Dictionary = await _run_bot_profile("seeded_wander", deterministic_seed)
	var second: Dictionary = await _run_bot_profile("seeded_wander", deterministic_seed)
	assert_that(first.end_position).is_equal(second.end_position)
	assert_int(first.frames).is_equal(second.frames)
	assert_int(first.tiles_after).is_equal(second.tiles_after)
	assert_bool(first.valid_position).is_true()


func _run_bot_profile(profile_name: String, seed_value: int) -> Dictionary:
	var runner := scene_runner("res://scenes/graybox.tscn")
	await runner.simulate_frames(1)
	var game: Variant = runner.scene()
	game.set_physics_process(false)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BOT_CONFIG_PATH))
	if not config.profiles.has(profile_name):
		fail("Unknown QA bot profile: %s" % profile_name)
		return {}
	var profile: Dictionary = config.profiles[profile_name].duplicate(true)
	profile.name = profile_name
	var preset := int(profile.get("preset", 0))
	var level: Dictionary = Generator.generate(seed_value, preset)
	if level.is_empty():
		fail("Generator rejected QA seed %d preset %d" % [seed_value, preset])
		return {}
	if not game._load_generated(preset, seed_value):
		fail("Game failed to load generated QA seed %d" % seed_value)
		return {}
	game.phase = 1 # PLAYING
	var bot := PlayerBot.new(profile, seed_value)
	var stats: Dictionary = bot.run(game, level)
	stats["max_frames"] = int(profile.get("max_frames", profile.get("frames", 1800)))
	return stats


func _qa_seed() -> int:
	var text := OS.get_environment("QA_SEED")
	return DEFAULT_SEED if text.is_empty() else text.to_int()


func _write_gameplay_stats(stats: Dictionary) -> void:
	var path := OS.get_environment("QA_GAMEPLAY_REPORT")
	if path.is_empty():
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		fail("Could not write QA bot statistics to %s" % path)
		return
	file.store_string(JSON.stringify({"scenario": "generated_level_bot", "stats": stats}, "\t"))
