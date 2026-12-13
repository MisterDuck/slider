extends RefCounted
## Campaign-only scheduler. No gameplay mutations except its own pickup state.
const FIRST_MAX := 50.0
const GAP := 15.0
const LIFETIME := 7.5
const EFFECT_DURATION := 20.0
const COLLECT_RADIUS := 0.45
const POSITIVE_WEIGHTS := {"extra_time": 12, "random_weapon": 12, "speed": 10, "barrier": 8, "grip": 8, "freeze": 8, "life": 2}
const NEGATIVE_WEIGHTS := {"lose_time": 12, "reduced": 10, "reverse": 8, "lose_weapon": 5, "spawn_enemies": 5}
const MYSTERY_KINDS := ["extra_time", "random_weapon", "speed", "barrier", "grip", "freeze", "life", "lose_time", "reduced", "reverse", "lose_weapon", "spawn_enemies"]
const DIRECT_KINDS := ["bronze", "silver", "gold", "triple", "four", "eight", "bouncing", "speed", "barrier", "grip", "life", "warp"]
const WEIGHTS := {"bronze": 20, "silver": 4, "gold": 2, "triple": 10, "four": 8, "eight": 5, "bouncing": 8, "speed": 10, "barrier": 10, "grip": 5, "mystery": 16, "life": 1, "warp": 1}
const TIME_BONUSES := {"bronze": 10, "silver": 20, "gold": 30}
const NAMES := {"triple": "TRIPLE SHOT", "four": "FOUR-WAY", "eight": "EIGHT-WAY", "bouncing": "BOUNCING", "speed": "SPEED BOOST", "barrier": "BARRIER", "grip": "GRIP SHOES"}

var rng := RandomNumberGenerator.new()
var active: Dictionary = {}
var wait_left := 0.0
var enabled := false


func _init() -> void:
	rng.randomize()


func clear() -> void:
	active.clear()
	enabled = false
	wait_left = 0.0


func reset(is_enabled: bool) -> void:
	clear()
	enabled = is_enabled
	if enabled:
		wait_left = rng.randf_range(0.0, FIRST_MAX)


func remove() -> void:
	active.clear()
	wait_left = GAP + rng.randf_range(0.0, FIRST_MAX)


func place(kind: String, pos: Vector2) -> void:
	active = {"kind": kind, "pos": pos, "left": LIFETIME}


func collect(pos: Vector2) -> String:
	if not enabled or active.is_empty() or pos.distance_to(active.pos) > COLLECT_RADIUS:
		return ""
	var kind: String = active.kind
	remove()
	return kind


static func eligible_weights(lives: int, max_lives: int) -> Dictionary:
	var weights := WEIGHTS.duplicate()
	if lives >= max_lives:
		weights.erase("life")
	return weights


static func mystery_weights(positive: bool, can_life: bool, can_freeze: bool, can_lose_weapon: bool, can_spawn: bool) -> Dictionary:
	var weights := POSITIVE_WEIGHTS.duplicate() if positive else NEGATIVE_WEIGHTS.duplicate()
	if positive:
		if not can_life:
			weights.erase("life")
		if not can_freeze:
			weights.erase("freeze")
	else:
		if not can_lose_weapon:
			weights.erase("lose_weapon")
		if not can_spawn:
			weights.erase("spawn_enemies")
	return weights


func choose_mystery(can_life: bool, can_freeze: bool, can_lose_weapon: bool, can_spawn: bool) -> String:
	# Category selection comes first, independent of eligibility.
	return _weighted_kind(mystery_weights(rng.randf() < 0.6, can_life, can_freeze, can_lose_weapon, can_spawn))


func choose_kind(lives: int, max_lives: int) -> String:
	return _weighted_kind(eligible_weights(lives, max_lives))


func _weighted_kind(weights: Dictionary) -> String:
	var total := 0
	for weight in weights.values():
		total += int(weight)
	var roll := rng.randi_range(1, total)
	for kind in weights:
		roll -= int(weights[kind])
		if roll <= 0:
			return str(kind)
	return ""


static func candidates(rows: Array[String], view: Rect2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for y in range(maxi(0, floori(view.position.y)), mini(rows.size(), ceili(view.end.y))):
		for x in range(maxi(0, floori(view.position.x)), mini(rows[y].length(), ceili(view.end.x))):
			var center := Vector2(x + 0.5, y + 0.5)
			# Current certified terrain is ordinary floor only; portals are neutral.
			if rows[y][x] == "." and view.has_point(center):
				result.append(center)
	return result


func tick(rows: Array[String], view: Rect2, lives: int, max_lives: int, delta: float) -> void:
	if not enabled:
		return
	var left := maxf(0.0, delta)
	# Advance across timer boundaries without losing remainder. If there is
	# no eligible cell, hold a ready spawn rather than reroll the cooldown.
	while left > 0.000001 or (active.is_empty() and wait_left <= 0.0):
		if not active.is_empty():
			var step := minf(left, float(active.left))
			active.left = maxf(0.0, float(active.left) - step)
			left -= step
			if float(active.left) <= 0.000001:
				remove()
			else:
				return
		else:
			var step := minf(left, wait_left)
			wait_left = maxf(0.0, wait_left - step)
			left -= step
			if wait_left > 0.000001:
				return
			var options := candidates(rows, view)
			if options.is_empty():
				wait_left = 0.0
				return
			place(choose_kind(lives, max_lives), options[rng.randi_range(0, options.size() - 1)])
			if left <= 0.000001:
				return


func is_visible() -> bool:
	if active.is_empty():
		return false
	var left := float(active.left)
	if left > 3.0:
		return true
	# Quadratic phase advances faster as expiry approaches.
	var elapsed := 3.0 - left
	return int(floor(elapsed * 2.0 + elapsed * elapsed * 1.5)) % 2 == 0
