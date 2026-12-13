extends RefCounted
## Attempt-local trap timing and teleport entry state.
var traps: Dictionary = {}
var enabled := false
var last_cell := Vector2i(-1, -1)
var arrival_lock := Vector2i(-1, -1)
var warning_cue := false


func reset(terrain: Dictionary) -> void:
	traps.clear()
	last_cell = Vector2i(-1, -1)
	arrival_lock = Vector2i(-1, -1)
	warning_cue = false
	enabled = false
	for cell in terrain:
		var tile: Dictionary = terrain[cell]
		if tile.kind == "teleport":
			enabled = true
		elif tile.kind == "trap":
			enabled = true
			var phase: String = "danger" if str(tile.mode) == "permanent" else ("safe" if str(tile.mode) == "timed" else "armed")
			traps[cell] = {"mode": tile.mode, "phase": phase, "left": float(tile.safe) if tile.mode == "timed" else 0.0, "safe": tile.safe, "danger": tile.danger, "delay": tile.delay, "rearm": tile.rearm, "latched": false}


func visual_state(cell: Vector2i) -> Dictionary:
	if not traps.has(cell):
		return {}
	var trap: Dictionary = traps[cell]
	return {"phase": trap.phase, "warning": trap.phase == "warning" or (trap.mode == "timed" and trap.phase == "safe" and float(trap.left) <= 0.5)}


func _hit(trap: Dictionary, occupied: bool) -> bool:
	if not occupied or trap.phase != "danger":
		trap.latched = false
		return false
	if trap.latched:
		return false
	trap.latched = true
	return true


func tick(delta: float, occupied_cell: Vector2i) -> bool:
	warning_cue = false
	var hit := false
	for cell in traps:
		var trap: Dictionary = traps[cell]
		var occupied: bool = cell == occupied_cell
		if _hit(trap, occupied):
			hit = true
		if trap.mode == "permanent" or trap.phase == "armed":
			continue
		var left := maxf(0.0, delta)
		while left > 0.000001 and trap.phase != "armed":
			var dt := minf(left, float(trap.left))
			var previous := float(trap.left)
			trap.left = maxf(0.0, previous - dt)
			left -= dt
			if trap.mode == "timed" and trap.phase == "safe" and previous > 0.5 and float(trap.left) <= 0.5:
				warning_cue = true
			if float(trap.left) > 0.000001:
				break
			match trap.phase:
				"safe", "warning":
					trap.phase = "danger"
					trap.left = float(trap.danger)
				"danger":
					trap.phase = "safe" if trap.mode == "timed" else "rearm"
					trap.left = float(trap.safe) if trap.mode == "timed" else float(trap.rearm)
				"rearm":
					trap.phase = "armed"
					trap.left = 0.0
			if _hit(trap, occupied):
				hit = true
	return hit


func visit(terrain: Dictionary, cell: Vector2i) -> Dictionary:
	var outcome := {"hit": false, "warning": false}
	var entered := cell != last_cell
	if entered:
		if traps.has(last_cell):
			traps[last_cell].latched = false
		if cell != arrival_lock:
			arrival_lock = Vector2i(-1, -1)
		last_cell = cell
	if traps.has(cell):
		var trap: Dictionary = traps[cell]
		if entered and trap.mode == "triggered" and trap.phase == "armed":
			trap.phase = "warning"
			trap.left = float(trap.delay)
			outcome.warning = true
		outcome.hit = _hit(trap, true)
	if entered and cell != arrival_lock:
		var tile: Dictionary = terrain.get(cell, {})
		if tile.get("kind", "") == "teleport" and tile.has("destination"):
			var destination: Vector2i = tile.destination
			arrival_lock = destination
			outcome.destination = destination
	return outcome
