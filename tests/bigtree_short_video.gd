extends "res://tests/tree_short.gd"
## Short: the biggest tree (`shorts-scenarios.md` #24). A late-game skill tree of three connectors a node, full
## of points: one node at the tree's closest zoom, then step by step out to the whole of it; the payoff counts
## its nodes.

const WIDE := 3
const DEEP := 4
## The zoom out: how many cuts, each how long, from a view this many times closer than the window.
const CUTS := 40
const CUT := 0.075
const CLOSEST := 4.0


func _run() -> void:
	await _open_main("bigtree")
	var paths := _wide_paths()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	main.inventory.equipment.equip(Equipment.Socket.WEAPON,
			Item.rolled("Golden Greatsword", ItemRarity.Rarity.RARE, rng, NODE_LEVEL))
	for path in paths:
		grown[path] = _wide_node(path, rng)
	_stage(paths)
	_earn_quietly()
	_no_banners()
	await _open_tree()
	var view: SkillTreeView = main.bag_page._tree
	# In and out again: the zoom's way back lays the whole tree out in its box, its scroll at the start.
	for step: int in [1, 1, 1, -1, -1, -1]:
		view.zoom_by(step, view._at("0") + view._canvas.position)
		await process_frame
	await create_timer(0.3).timeout
	var seed_at: Vector2 = view.squares["0"].get_global_rect().get_center()
	print("Root at ", seed_at)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_close_up(_around(seed_at, CLOSEST))
	_away()

	_start()
	_say("my tree got\na little big", "")
	await create_timer(1.6).timeout
	_say("", "")
	# The encoder's own zoom: a view a cut, each a little wider, out to the whole window.
	for cut in range(1, CUTS + 1):
		var t := cut / float(CUTS)
		_close_up(_around(seed_at, pow(CLOSEST, 1.0 - t * t * (3.0 - 2.0 * t))), cut < CUTS * 0.6)
		await create_timer(CUT).timeout
	_close_up(whole, false)
	await create_timer(0.6).timeout
	_say("%d nodes. ripped each\none off a monster" % paths.size(), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## A 9:16 view `closer` times closer than the window, about `spot` but never past the window's edge.
func _around(spot: Vector2, closer: float) -> Rect2:
	var size := (Vector2(root.size) / closer).round()
	var corner := (spot - size / 2.0).clamp(Vector2.ZERO, Vector2(root.size) - size).round()
	return Rect2(corner, size)


## Every slot down to `DEEP`, `WIDE` connectors a node.
func _wide_paths() -> Array[String]:
	var paths: Array[String] = []
	var queue: Array[String] = ["0"]
	while not queue.is_empty():
		var path: String = queue.pop_front()
		paths.append(path)
		if SkillTree.depth_of(path) < DEEP:
			for child in WIDE:
				queue.append("%s.%d" % [path, child])
	return paths


func _wide_node(path: String, rng: RandomNumberGenerator) -> Item:
	var steps := path.split(".")
	var base: String = BASES[int(steps[-1]) % BASES.size()]
	var tier := clampi(steps.size() + 1, 1, SkillTree.MOST_TIER)
	var connectors := WIDE if SkillTree.depth_of(path) < DEEP else 0
	while true:
		var node := Item.rolled(base, ItemRarity.Rarity.ELITE, rng, NODE_LEVEL, tier, connectors)
		if not node.mods.any(func(mod: Dictionary) -> bool: return mod["id"] == "added_stone_ranks"):
			return node
	return null
