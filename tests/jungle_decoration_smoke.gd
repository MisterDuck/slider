extends SceneTree
const Decor = preload("res://art/jungle/layered_v1/decoration_layer.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array[String] = ["######", "#....#", "#.##.#", "#....#", "######"]
	var counts: Dictionary = {}
	for kind in Decor.FLOOR_KINDS:
		counts[kind] = 0
	var varied := false
	for y in range(100):
		for x in range(100):
			var cell := Vector2i(x, y)
			var kind: int = Decor.floor_kind(cell, 43)
			if (kind != -1 and kind not in Decor.FLOOR_KINDS) or kind != Decor.floor_kind(cell, 43):
				_fail("Floor decoration must be stable and flat only.")
				return
			if kind >= 0:
				counts[kind] = int(counts[kind]) + 1
			if kind != Decor.floor_kind(cell, 44):
				varied = true
	if not varied or counts.values().min() <= 0:
		_fail("Different visual seeds must provide variation.")
		return
	var decorated_count: int = 0
	for count in counts.values():
		decorated_count += int(count)
	if decorated_count < 7400 or decorated_count > 8200:
		_fail("Layered density should be near 78 percent, without filling every tile.")
		return
	for y in range(rows.size()):
		for x in range(rows[y].length()):
			var cell := Vector2i(x, y)
			for art_seed in range(50):
				var kind: int = Decor.wall_kind(rows, cell, art_seed)
				if rows[y][x] != "#" and kind != -1:
					_fail("Raised decorations must never occupy walkable cells.")
					return
				if kind >= 0 and (kind < 4 or kind > 7):
					_fail("Wall decoration must be a rock or vine.")
					return
	# Check actual contiguous runs in both orientations, including a
	# junction and a floor break. Every claimed segment must refer to
	# exactly the same panel and never extend onto playable terrain.
	var vine_rows: Array[String] = ["###########", "#.........#", "#..#......#", "#..#......#", "#..#......#", "#..####...#", "#.........#", "###########"]
	var lengths: Dictionary = {}
	var orientations: Dictionary = {}
	for art_seed in range(43, 93):
		for y in range(vine_rows.size()):
			for x in range(vine_rows[y].length()):
				var cell := Vector2i(x, y)
				var seg: Vector4i = Decor.vine_segment(vine_rows, cell, art_seed)
				if seg.x == 0:
					continue
				if vine_rows[y][x] != "#" or seg.x < 2 or seg.x > 4 or seg.y < 0 or seg.y >= seg.x:
					_fail("Invalid connected vine segment.")
					return
				lengths[seg.x] = true
				orientations[seg.w] = true
				var axis: Vector2i = Vector2i.DOWN if seg.w == 1 else Vector2i.RIGHT
				for i in range(seg.x):
					var neighbor: Vector2i = cell + axis * (i - seg.y)
					if Decor.vine_segment(vine_rows, neighbor, art_seed) != Vector4i(seg.x, i, seg.z, seg.w):
						_fail("Adjacent vine slices must belong to the same continuous panel.")
						return
	if lengths.size() != 3 or orientations.size() != 2:
		_fail("Must generate both orientations and every length.")
		return
	var game: Variant = load("res://scenes/graybox.tscn").instantiate()
	root.add_child(game)
	game._load_campaign(0)
	game.phase = 1
	game.set_jungle_theme(game.JungleTheme.LAYERED)
	var clean: Dictionary = game.clean_cells.duplicate(true)
	var pos: Vector2 = game.player_pos
	var time: float = game.remaining
	var lives: int = game.lives
	var dirty: int = game.dirty_count
	var chosen := Vector2i(-1, -1)
	for y in range(1, game.rows.size() - 1):
		for x in range(1, game.rows[y].length() - 1):
			var cell := Vector2i(x, y)
			if game.rows[y][x] == "." and Decor.floor_kind(cell, game.organic_floor.decoration_seed) >= 0:
				chosen = cell
				break
		if chosen.x >= 0:
			break
	if chosen.x < 0:
		_fail("Fixture needs at least one decorated floor.")
		return
	var base: Dictionary = game.organic_floor._base_for(chosen)
	var underlay: PackedByteArray = base.underlay.get_data()
	var gray: PackedByteArray = base.gray_image.get_data()
	var decorated: PackedByteArray = base.image.get_data()
	if underlay == decorated:
		_fail("A decoration must be distinct from its underlay.")
		return
	game.jungle_decorations = false
	game._refresh_jungle_decorations()
	base = game.organic_floor._base_for(chosen)
	if base.image.get_data() != underlay or base.gray_image.get_data() != gray:
		_fail("Turning decor off must show the exact unchanged base.")
		return
	game.jungle_decorations = true
	game._refresh_jungle_decorations()
	base = game.organic_floor._base_for(chosen)
	if base.image.get_data() != decorated:
		_fail("Re-enabling must restore identical placement.")
		return
	game.jungle_art_seed += 1
	game._refresh_jungle_decorations()
	base = game.organic_floor._base_for(chosen)
	if base.underlay.get_data() != underlay or base.gray_image.get_data() != gray:
		_fail("Reroll must never change underlying floor.")
		return
	if game.clean_cells != clean or game.player_pos != pos or game.remaining != time or game.lives != lives or game.dirty_count != dirty:
		_fail("Art changes must leave attempt untouched.")
		return
	print("PASS: independent underlay, deterministic decoration seeds, flat pebbles, connected vines and no gameplay changes")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
