extends "res://tests/short.gd"
## The base of the skill tree's Shorts: a tree grown by hand, shallowest slot first, and the hero's damage a
## second as the character panel works it out.

## Each branch's, in turn: never dexterity's first, whose attack speed the staged sword is already at the cap of
## (`Encounter.SWING_CAP`), so its nodes add nothing a Short could show.
const BASES := ["Strength Node", "Intelligence Node", "Dexterity Node"]
## Every staged node's connectors but the deepest ring's, which has none: with them the tree's last ring of
## empty slots fans past the panel.
const CONNECTORS := 2
const DEPTH := 4
const NODE_LEVEL := 40
## Points on the root besides, at every step: a level-1 root holds none.
const ROOT_POINTS := 5
## Rolls tried for each node, the one that adds most to the damage a second kept: so every node climbs.
const TRIES := 20

## path -> the node grown there (`_grow`).
var grown: Dictionary = {}


## Where the captions stand: in the map's sky above the tree, which an upright window's sheet holds in its
## lower half.
const OVER_TREE := 0.2


func _say(big: String, small: String) -> void:
	_tell(OVER_TREE, "caption", big, small)


## The first `count` slots of the staged tree, shallowest first.
func _paths(count: int) -> Array[String]:
	var paths: Array[String] = []
	var queue: Array[String] = ["0"]
	while paths.size() < count and not queue.is_empty():
		var path: String = queue.pop_front()
		paths.append(path)
		if SkillTree.depth_of(path) < DEPTH:
			for child in CONNECTORS:
				queue.append("%s.%d" % [path, child])
	return paths


## A node for `path`: its branch's attribute (the root's own slot strength), a tier deep enough to stand there,
## and never the "Takes +N skill points" line, which makes a node take dozens.
func _node(path: String, rng: RandomNumberGenerator, rarity := ItemRarity.Rarity.ELITE) -> Item:
	var steps := path.split(".")
	var base: String = BASES[int(steps[1]) % BASES.size()] if steps.size() > 1 else BASES[0]
	var tier := clampi(steps.size() + 1, 1, SkillTree.MOST_TIER)
	var connectors := CONNECTORS if steps.size() < DEPTH else 0
	while true:
		var node := Item.rolled(base, rarity, rng, NODE_LEVEL, tier, connectors)
		if not node.mods.any(func(mod: Dictionary) -> bool: return mod["id"] == "added_stone_ranks"):
			return node
	return null


## The points `paths`' nodes take, full.
func _most(paths: Array[String]) -> int:
	var total := 0
	for path in paths:
		total += SkillTree.most_ranks(main.inventory.skills.stones[path])
	return total


## The hero's damage a second with the gear and the tree as they stand.
func _dps() -> float:
	return CharacterPage.armed(main.inventory, main.inventory.stats()).per_second()


## The bag open with the tree as its main panel, the corner buttons faded where they stand. Never zoomed: an
## upright window's `ui_scale` is 1, so the tree is drawn at its own pixels already, and closer it scrolls.
func _open_tree() -> void:
	main._open_bag(true)
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	for wait in 3:
		await process_frame


## The tree drawn again from the inventory, after it was changed by hand.
func _redraw_tree() -> void:
	main.bag_page._refresh_worn()
	main._show_damage()


## A good sword worn by hand (it asks for strength the tree has not given yet), and a node grown at each of
## `paths` in turn, the best of `TRIES` for the damage a second with the ones before it.
func _grow(paths: Array[String]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	main.inventory.equipment.equip(Equipment.Socket.WEAPON,
			Item.rolled("Golden Greatsword", ItemRarity.Rarity.RARE, rng, NODE_LEVEL))
	for count in range(1, paths.size() + 1):
		var path := paths[count - 1]
		var best: Item = null
		var best_dps := -1.0
		for attempt in TRIES:
			grown[path] = _node(path, rng)
			_stage(paths.slice(0, count))
			if _dps() > best_dps:
				best = grown[path]
				best_dps = _dps()
		grown[path] = best


## The tree with the nodes at `paths` placed, each full of points (or with `full` false, none), and the
## level that pays for them and `ROOT_POINTS` on the root.
func _stage(paths: Array[String], full := true) -> void:
	var skills: Skills = main.inventory.skills
	skills.stones.clear()
	skills.ranks.clear()
	for path in paths:
		skills.stones[path] = grown[path]
		if full:
			skills.ranks[path] = SkillTree.most_ranks(grown[path])
	if full:
		skills.ranks[""] = ROOT_POINTS
	main.inventory.level = 1 + ROOT_POINTS + _most(paths)
	main._character.set_state(main.inventory.level, 0)
