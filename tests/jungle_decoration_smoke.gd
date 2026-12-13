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
		_fail("Cluster-anchor density should be near 78 percent.")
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
	# Test shared stamp geometry across world-cell seams and actual
	# source pixels on both sides of at least one seam, not just metadata.
	var art := Decor.new()
	var crossing := false
	for y in range(-2, 8):
		for x in range(-2, 8):
			var cell := Vector2i(x, y)
			var left: Array[Dictionary] = Decor.floor_stamps(cell, 43)
			var right: Array[Dictionary] = Decor.floor_stamps(cell + Vector2i.RIGHT, 43)
			var split: int = (x + 1) * 32
			for stamp in left:
				var rect: Rect2i = stamp["rect"]
				if rect.position.x >= split or rect.end.x <= split:
					continue
				if stamp not in right:
					_fail("A crossing stamp must be shared by both tiles.")
					return
				var img_a := Image.create(32, 32, false, Image.FORMAT_RGBA8)
				var img_b := Image.create(32, 32, false, Image.FORMAT_RGBA8)
				var single: Array[Dictionary] = [stamp]
				art.stamp_floor_cluster(img_a, cell, single)
				art.stamp_floor_cluster(img_b, cell + Vector2i.RIGHT, single)
				if img_a.get_used_rect().has_area() and img_b.get_used_rect().has_area():
					crossing = true
	if not crossing:
		_fail("Expected actual visible flat artwork crossing a cell boundary.")
		return
	# Confirm the new vine sprites have visible contiguous pixels at seams.
	for length in range(2, 5):
		for variant in range(2):
			for vertical in range(2):
				for i in range(length - 1):
					var a: Image = art.vine_sprite(Vector4i(length, i, variant, vertical), true)
					var b: Image = art.vine_sprite(Vector4i(length, i + 1, variant, vertical), true)
					var joined := false
					for t in range(32):
						var ca: Color = a.get_pixel(t, 31) if vertical == 1 else a.get_pixel(31, t)
						var cb: Color = b.get_pixel(t, 0) if vertical == 1 else b.get_pixel(0, t)
						if ca.a > 0.0 and cb.a > 0.0:
							joined = true
					if not joined:
						_fail("Vine artwork must actually join across the seam.")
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
			if game.rows[y][x] != ".":
				continue
			var candidate: Dictionary = game.organic_floor._base_for(cell)
			if candidate.image.get_data() != candidate.underlay.get_data():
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
	print("PASS: independent underlay, shared world-space floor clusters, actual connected vine pixels and no gameplay changes")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
