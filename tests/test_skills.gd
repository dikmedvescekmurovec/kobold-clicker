extends "res://tests/harness.gd"
## Headless checks for the skill tree: a new hero's tree, what a path is and where a stone may stand, how
## points are earned and spent, what the stones add up to and how that stacks with gear, the paid reset,
## placing stones on the black screen, moving them, the save, the capstones' effects, the page and its list, what the Fortune stats do to a drop, and how stones drop. Run from the project folder:
##   python tests/run_all.py skills

## Never Inventory.SAVE_PATH: these tests write and delete, and that is the player's own save.
const TEST_PATH := "user://test_skills.json"
const SHAPE_ROLLS := 6000


func _run() -> void:
	_check(_test_starter() == true, "starter tests ran to the end")
	_check(_test_paths() == true, "path tests ran to the end")
	_check(_test_spending() == true, "spending tests ran to the end")
	_check(_test_fill() == true, "spend all tests ran to the end")
	_check(_test_stacking() == true, "stacking tests ran to the end")
	_check(_test_tree_lines() == true, "tree line tests ran to the end")
	_check(_test_respec() == true, "reset tests ran to the end")
	_check(_test_placing() == true, "placing tests ran to the end")
	_check(_test_placing_in_run() == true, "placing in a run tests ran to the end")
	_check(_test_moving() == true, "moving tests ran to the end")
	_check(_test_save() == true, "save tests ran to the end")
	_check(_test_effects() == true, "effect tests ran to the end")
	_check(_test_unique_nodes() == true, "unique node tests ran to the end")
	_check(_test_intelligence_reach() == true, "intelligence reach tests ran to the end")
	_check(await _test_page() == true, "page tests ran to the end")
	_check(await _test_inert_on_page() == true, "inert node page tests ran to the end")
	_check(await _test_all_slots() == true, "every empty slot tests ran to the end")
	_check(_test_kept_rows() == true, "kept rows tests ran to the end")
	_check(await _test_layout() == true, "layout tests ran to the end")
	_check(_test_rarity() == true, "rarity tests ran to the end")
	_check(_test_gold_and_orbs() == true, "gold and orb find tests ran to the end")
	_check(_test_wide_root() == true, "wide root tests ran to the end")
	_check(_test_stone_drops() == true, "stone drop tests ran to the end")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	_report("skill")


## A stone of `type` made by hand: `tier`, `connectors`, and `lines` as [id, value] pairs, each value in the line's
## written unit (3 is 3%), stored in the node's (`ModifierTable.unit_of`).
func _stone(type: String, tier: int, connectors := 0, lines := []) -> Item:
	var stone := Item.new()
	stone.type = type
	stone.rarity = ItemRarity.Rarity.RARE
	stone.stone_tier = tier
	stone.connectors = connectors
	stone.stats = Item.scaled_stats(type, 1)
	for line: Array in lines:
		stone.mods.append({"id": line[0], "value": line[1] * ModifierTable.unit_of(line[0], true)})
	return stone


## Every hero starts with the root alone, its one slot empty.
func _test_starter() -> bool:
	var skills := Skills.new()
	_check(SkillTree.ROOT_CONNECTORS == 1 and skills.stones.is_empty(),
			"no stone in the root's one slot (%s)" % [skills.stones.keys()])
	_check(SkillTree.exists("0", skills.stones) and not SkillTree.exists("1", skills.stones),
			"which is there to be filled, and the only one")
	_check(skills.attributes() == {"strength": 0.0, "dexterity": 0.0, "intelligence": 0.0},
			"the tree adds no attribute")
	_check(skills.flat().is_empty() and skills.percent().is_empty(), "and adds nothing else")
	_check(skills.rank_up("", 2) and skills.flat() == {"damage": SkillTree.ROOT_DAMAGE},
			"the first point has the root to go into")
	skills.stones["0"] = _stone("Dexterity Node", 1)
	_check(Skills.new().stones.is_empty(), "every tree's stones are its own")
	return true


## A slot is a path, and a stone stands only where a slot is, no deeper than its tier.
func _test_paths() -> bool:
	_check(SkillTree.depth_of("") == 0 and SkillTree.depth_of("2") == 1 and SkillTree.depth_of("2.1.0") == 3,
			"depth is the number of steps")
	_check(SkillTree.parent_of("2.1.0") == "2.1" and SkillTree.parent_of("2") == "", "the parent is a step up")
	_check(SkillTree.index_of("2.1") == 1 and SkillTree.child_of("2", 1) == "2.1" and SkillTree.child_of("", 0) == "0",
			"and a child a connector down")
	_check(SkillTree.branch_of("2.1.0") == "2" and SkillTree.branch_of("1") == "1", "the branch is the first step")

	var stones := {"0": _stone("Strength Node", 1, 2)}
	_check(SkillTree.exists("0", stones) and SkillTree.exists("0.1", stones), "the root's and a stone's slots exist")
	_check(not SkillTree.exists("1", stones), "but the root has one")
	_check(not SkillTree.exists("0.2", stones), "and none past a stone's connectors")
	_check(not SkillTree.exists("0.0.0", stones), "nor under an empty slot")
	for bad: String in ["", "3", "1.", "a", "1..0", "-1"]:
		_check(not SkillTree.exists(bad, stones), "%s is no slot" % bad)
	var deep := _stone("Dexterity Node", 2)
	_check(SkillTree.can_place(deep, "0", stones) and SkillTree.can_place(deep, "0.0", stones),
			"a tier-2 stone stands at depth 1 or 2")
	stones["0.0"] = _stone("Strength Node", 2, 1)
	_check(not SkillTree.can_place(deep, "0.0.0", stones), "and never at 3")
	_check(SkillTree.can_place(_stone("Dexterity Node", 3), "0.0.0", stones), "where a tier-3 one may")
	_check(SkillTree.too_deep(deep, "0.0.0", stones) == SkillTree.TOO_DEEP % 3
			and SkillTree.too_deep(deep, "0.0", stones).is_empty() and SkillTree.too_deep(deep, "0.0.0.0", stones).is_empty(),
			"the tier is the reason said only where it is the reason")
	_check(not SkillTree.can_place(Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, RandomNumberGenerator.new()),
			"0", stones), "a sword is no stone")
	return true


## A level is a point, a point is a rank, a stone opens once every stone above it is full, and a stone
## holds its tier and two ranks and its "Takes +N skill points" more. Its lines count once a rank.
func _test_spending() -> bool:
	var skills := Skills.new()
	skills.stones["0"] = _stone("Strength Node", 1, 1, [["added_damage", 2], ["added_stone_ranks", 1]])
	skills.stones["0.0"] = _stone("Strength Node", 2, 0, [["global_increased_damage", 10]])
	_check(Skills.earned(1) == 0 and Skills.earned(5) == 4, "a point a level past the first")
	_check(SkillTree.most_ranks(skills.stones["0"]) == 4 and SkillTree.most_ranks(skills.stones["0.0"]) == 4,
			"a stone takes its tier and two ranks, and its ranks line more")
	_check(not skills.rank_up("0.0", 9) and skills.why_not("0.0", 9) == SkillTree.ABOVE,
			"a stone takes no point while the one above it is empty")
	_check(skills.rank_up("0", 9) and skills.rank_up("0", 9) and skills.why_not("0.0", 9) == SkillTree.ABOVE,
			"nor while it is short of full (the user's, 2026-12-10)")
	_check(skills.rank_up("0", 9) and skills.rank_up("0", 9), "four into a stone of four ranks")
	var full := Skills.new()
	full.stones["0"] = _stone("Strength Node", 1)
	for i in 3:
		full.rank_up("0", 9)
	_check(full.rank_of("0") == 3 and full.why_not("0", 9) == SkillTree.FULL and not full.rank_up("0", 9),
			"and no fourth in a tier-I stone of three")
	_check(skills.rank_up("0.0", 9), "and now the one under it opens")
	_check(skills.points(9) == 3 and skills.spent() == 5, "five of eight spent")
	_check(skills.why_not("", 2) == "No skill points left", "a level with nothing left refuses")
	_check(skills.why_not("0.0.0", 5) == "No node here", "where no stone stands takes nothing")

	# Read off the stones' own lines, never restated, so a retune moves both sides together.
	var flat: Dictionary = skills.flat()
	_check(is_equal_approx(flat["damage"], 2.0 * 4), "a flat line counts once a rank (%s)" % flat)
	_check(not flat.has(SkillTree.RANKS_STAT) and not flat.has("strength"),
			"never the stone's ranks, and the attributes are counted apart")
	_check(is_equal_approx(skills.percent()["damage"], 10.0), "a global line goes to the percents")
	_check(is_equal_approx(skills.attributes()["strength"], 5.0 * 5),
			"strength is every rank's of the stones' (%s)" % skills.attributes())
	# The Abacus at IV: a rank more on every stone holding a point. A book's line: points more one base's take.
	_check(is_equal_approx(skills.flat(1)["damage"], 2.0 * 5), "a rank more on every stone holding one")
	_check(SkillTree.most_ranks(skills.stones["0"], {"strength": 2}) == 6
			and SkillTree.most_ranks(skills.stones["0"], {"dexterity": 2}) == 4,
			"a book's points raise its base's most, and no other's")
	skills.ranks.erase("0.0")
	_check(not skills.percent().has("damage"), "a stone with no point adds nothing, however many it is lent")

	# The root (the user's, 2026-10-09): no most, so every point the level has earned, each a point of
	# damage and a percent more of it, and no attribute; the stones under it open without it.
	var rooted := Skills.new()
	_check(rooted.flat().is_empty() and rooted.percent().is_empty(), "a root with no point adds nothing")
	for i in Skills.earned(6):
		rooted.rank_up("", 6)
	_check(rooted.rank_of("") == Skills.earned(6) and rooted.why_not("", 6) == "No skill points left",
			"the root takes every point there is, and is never full (%d)" % rooted.rank_of(""))
	_check(rooted.why_not("", 7).is_empty() and rooted.rank_up("", 7), "a level more is a point more in it")
	_check(is_equal_approx(rooted.flat()["damage"], SkillTree.ROOT_DAMAGE * 6)
			and is_equal_approx(rooted.percent()["damage"], SkillTree.ROOT_PERCENT * 6),
			"each point a point of damage and a percent more (%s, %s)" % [rooted.flat(), rooted.percent()])
	_check(rooted.attributes().values().max() == 0.0 and rooted.effects().is_empty(), "and nothing else")
	rooted.stones["0"] = _stone("Dexterity Node", 1)
	_check(rooted.why_not("0", 8).is_empty(), "the stone under it opens without a point in it")
	var saved := Skills.from_dict(rooted.tree_dict(), rooted.ranks, 7)
	_check(saved.rank_of("") == 6, "its points are saved (%d)" % saved.rank_of(""))
	_check(Skills.from_dict(rooted.tree_dict(), rooted.ranks, 5).ranks.is_empty(),
			"and handed back with the rest when the level cannot pay for them")
	return true


## Spend all and the seventh wall's auto-fill (the user's, 2026-12-09): nearest the root first, each node filled
## to its most before the next, an inert one passed by, and never the root, which would take every point.
func _test_fill() -> bool:
	var player := Inventory.new()
	player.level = 12
	player.skills.stones["0"] = _stone("Strength Node", 1, 2)
	player.skills.stones["0.0"] = _stone("Strength Node", 2)
	player.skills.stones["0.1"] = _stone("Dexterity Node", 2)
	player.skills.stones["0.1"].inert = true
	_check(player.why_not_fill().is_empty() and player.fill_tree() == 7, "seven points go in")
	_check(player.skills.rank_of("0") == 3 and player.skills.rank_of("0.0") == 4 and player.skills.rank_of("0.1") == 0
			and player.skills.rank_of("") == 0, "each node to its most, the inert one and the root passed by")
	_check(player.skills.points(player.level) == 4 and player.why_not_fill() == "No node can take a point",
			"the rest kept for the player")
	var short := Inventory.new()
	short.level = 3
	short.skills.stones["0"] = _stone("Strength Node", 1, 1)
	short.skills.stones["0.0"] = _stone("Strength Node", 2)
	_check(short.fill_tree() == 2 and short.skills.rank_of("0") == 2 and short.skills.rank_of("0.0") == 0,
			"short of points, the node nearest the root fills first")
	_check(short.why_not_fill() == "No skill points left", "and with none left there is nothing to spend")

	var before := Inventory.new()
	before.farthest_land = MapBuilder.START_LAND_RADIUS + (WallUnlocks.WALL[WallUnlocks.AUTOFILL] - 1) * MapBuilder.WALL_STEP
	before.skills.stones["0"] = _stone("Strength Node", 1)
	_check(before.add_xp(PlayerLevel.xp_to_next(1)) == 1 and before.skills.rank_of("0") == 0,
			"short of the seventh wall a level's point waits to be spent")
	var after := Inventory.new()
	after.farthest_land = before.farthest_land + MapBuilder.WALL_STEP
	after.skills.stones["0"] = _stone("Strength Node", 1)
	_check(after.add_xp(PlayerLevel.xp_to_next(1)) == 1 and after.skills.rank_of("0") == 1,
			"once it has fallen the point goes in by itself")
	Settings.tree_auto = false
	_check(after.add_xp(PlayerLevel.xp_to_next(2)) == 1 and after.skills.rank_of("0") == 1
			and after.skills.points(after.level) == 1, "and waits with the tree's auto-fill switched off")
	Settings.tree_auto = true
	return true


## Flat first, then the gear's globals, then the tree's percents, as a separate multiplier.
func _test_stacking() -> bool:
	var worn := Equipment.new()
	var blade := Item.new()
	blade.type = "Wooden Sword"
	blade.stats = Item.scaled_stats("Wooden Sword", 1)
	var ring := Item.new()
	ring.type = "Gold Ring"
	ring.stats = Item.scaled_stats("Gold Ring", 1)
	ring.mods = [{"id": "global_increased_damage", "value": 20}]
	worn.equip(Equipment.Socket.WEAPON, blade)
	worn.equip(Equipment.Socket.RING_LEFT, ring)
	var sword := float(blade.effective_stats()["damage"])

	_check(worn.totals() == worn.totals({}, {}), "no skills is the set alone")
	var flat_only := worn.totals({"damage": 3.0}, {})
	_check(is_equal_approx(flat_only["damage"], (sword + 3.0) * 1.2), "a skill's flat damage is scaled by the ring")
	var both := worn.totals({"damage": 3.0}, {"damage": 10.0})
	_check(is_equal_approx(both["damage"], (sword + 3.0) * 1.2 * 1.1),
			"and the skill's percent multiplies on top rather than adding to the ring's")
	_check(not is_equal_approx(both["damage"], (sword + 3.0) * 1.3), "it does not add to the ring's")

	# A stone of two ranks through the inventory and into a fight, its strength with it.
	var inventory := Inventory.new()
	inventory.level = 10
	inventory.equipment = worn
	inventory.skills.stones["0"] = _stone("Strength Node", 1, 0,
			[["added_damage", 3], ["global_increased_damage", 10], ["added_stone_ranks", 1]])
	inventory.skills.ranks = {"0": 2}
	var strength := float(inventory.attributes()["strength"])
	_check(is_equal_approx(strength, 5.0 * 2), "the tree's strength reaches the hero (%s)" % strength)
	var fight := Encounter.for_tile(Vector2i(1, 0), "grass")
	fight.arm(inventory.stats())
	var want := (sword + 6.0) * 1.2 * 1.2 * (1.0 + Inventory.attribute_bonus(strength) / 100.0) \
			+ Encounter.BARE_DAMAGE
	_check(is_equal_approx(fight.damage, want),
			"a fight hits for gear and stones together (%s, want %s)" % [fight.damage, want])
	return true


## The lines about the tree itself (the user's, 2026-12-08), and the gear lines a node may carry since:
## linked damage counts each sibling of its base holding a point, a rank each; a deeper line lets a node
## sit as many tiers past its own as it says; a root-points line counts its points in the root as often; MORE
## and power lines on a node reach the hero as a worn piece's do.
func _test_tree_lines() -> bool:
	var skills := Skills.new()
	SkillTree.root_slots = 1
	skills.stones["0"] = _stone("Strength Node", 3, 3)
	skills.stones["0.0"] = _stone("Strength Node", 3, 1, [["added_linked_damage", 4]])
	skills.stones["0.1"] = _stone("Strength Node", 3)
	skills.stones["0.2"] = _stone("Dexterity Node", 3)
	skills.stones["0.0.0"] = _stone("Strength Node", 3)
	skills.ranks = {"0": 1, "0.0": 2, "0.2": 1, "0.0.0": 1}
	# "0.1" holds no point, "0.2" is another base, and "0" and "0.0.0" are over and under it.
	_check(skills.siblings("0.0") == 0, "none counts but a sibling of its base (%d)" % skills.siblings("0.0"))
	skills.ranks["0.1"] = 1
	_check(skills.siblings("0.0") == 1, "nor one before it holds a point (%d)" % skills.siblings("0.0"))
	_check(skills.siblings("0") == 0, "and one alone under the root has none")
	_check(is_equal_approx(skills.percent().get("damage", 0.0), 4.0 * 1 * 2),
			"the line is its value a sibling a rank (%s)" % skills.percent())
	_check(not skills.flat().has(SkillTree.LINKED_STAT), "and none of it is a flat stat")

	# A tier 1 node reaches depth 2 with the deeper line, and the line counts once whatever its ranks.
	var tree := {"0": _stone("Strength Node", 1, 1)}
	var deep := _stone("Strength Node", 1, 0, [["added_node_depth", 1]])
	_check(not SkillTree.can_place(_stone("Strength Node", 1), "0.0", tree), "a tier 1 node stops at depth 1")
	_check(SkillTree.reach_of(deep) == 2 and SkillTree.can_place(deep, "0.0", tree),
			"one with the deeper line goes a tier deeper")
	_check(not SkillTree.can_place(deep, "0.0.0", {"0": tree["0"], "0.0": _stone("Strength Node", 2, 1)}),
			"and no further")
	deep.mods[0]["value"] = 3
	_check(SkillTree.reach_of(deep) == 4, "and a line of 3 goes three deeper (%d)" % SkillTree.reach_of(deep))
	var placed := Skills.new()
	placed.stones = tree.duplicate()
	placed.stones["0.0"] = deep
	placed.ranks = {"0": 1, "0.0": 1}
	var back := Skills.from_dict(placed.tree_dict(), placed.ranks, 10)
	_check(back.stones.has("0.0"), "a save keeps it where it stood")

	# Every point in a root-points node is one the root counts, for its damage and its increased damage.
	var rooted := Skills.new()
	rooted.stones["0"] = _stone("Intelligence Node", 1, 0, [["added_root_points", 1]])
	rooted.ranks = {"": 2, "0": 3}
	_check(rooted.root_points() == 5, "the root counts its points and the node's (%d)" % rooted.root_points())
	_check(is_equal_approx(rooted.flat()["damage"], SkillTree.ROOT_DAMAGE * 5)
			and is_equal_approx(rooted.percent()["damage"], SkillTree.ROOT_PERCENT * 5),
			"and adds what five points in the root would (%s, %s)" % [rooted.flat(), rooted.percent()])
	_check(not rooted.flat().has(SkillTree.ROOT_STAT), "and the line is no flat stat")
	rooted.stones["0"].mods[0]["value"] = 4
	_check(rooted.root_points() == 14, "a line of 4 counts each point four times (%d)" % rooted.root_points())

	# A node's MORE line joins at its own level in `SkillTree.LINES`, not gear's `MORE_FROM`.
	var at: int = SkillTree.LINES["Strength Node"]["more_damage"]
	_check(not "more_damage" in ModifierTable.pool_for("Strength Node", at - 1)
			and "more_damage" in ModifierTable.pool_for("Strength Node", at),
			"a node's MORE line waits for its item level")
	# A node's MORE line multiplies last, a rank each; its power line lifts its base's nodes.
	var inventory := Inventory.new()
	inventory.level = 10
	var blade := Item.new()
	blade.type = "Wooden Sword"
	blade.stats = Item.scaled_stats("Wooden Sword", 1)
	inventory.equipment.equip(Equipment.Socket.WEAPON, blade)
	inventory.skills.stones["0"] = _stone("Strength Node", 1, 0, [["added_damage", 10]])
	inventory.skills.ranks = {"0": 1}
	var plain := float(inventory.stats()["damage"])
	inventory.skills.stones["0"].mods.append({"id": "more_damage",
			"value": 10 * ModifierTable.unit_of("more_damage", true)})
	inventory.skills.ranks = {"0": 2}
	var doubled := Inventory.new()
	doubled.level = 10
	doubled.equipment = inventory.equipment
	doubled.skills.stones["0"] = _stone("Strength Node", 1, 0, [["added_damage", 10]])
	doubled.skills.ranks = {"0": 2}
	var two := float(doubled.stats()["damage"])
	var more := float(inventory.stats()["damage"])
	_check(two > plain and is_equal_approx(more, two * 1.2),
			"two ranks of x1.10 multiply the total by x1.20 (%s, %s)" % [more, two])
	var powered := Inventory.new()
	powered.level = 10
	powered.skills.stones["0"] = _stone("Strength Node", 1, 0, [["added_strength_power", 50]])
	powered.skills.ranks = {"0": 2}
	_check(is_equal_approx(powered.attributes()["strength"], 5.0 * 2 * 1.0),
			"a node's power line never lifts the attributes")
	_check(is_equal_approx(float(powered.stats().get("strength_power", 0.0)), 100.0),
			"and the hero's power is its value a rank (%s)" % powered.stats().get("strength_power"))
	powered.skills.stones["0"].mods.append({"id": "added_damage",
			"value": 10 * ModifierTable.unit_of("added_damage", true)})
	var lifted := float(powered.skills.flat(0, {}, powered._tree()[2]).get("damage", 0.0))
	_check(is_equal_approx(lifted, 10.0 * 2 * 2.0), "and it lifts its base's lines (%s)" % lifted)
	# A node's blow lines reach the fight as sums, a rank each: an increase beside the tree's increased damage,
	# a multiplier as its hundredths, never multiplying a total of nothing.
	var striker := Inventory.new()
	striker.level = 10
	striker.skills.stones["0"] = _stone("Strength Node", 1, 0,
			[["added_click_increase", 20], ["more_click_damage", 10], ["global_increased_damage", 30]])
	striker.skills.ranks = {"0": 2}
	var armed := striker.stats()
	_check(is_equal_approx(float(armed.get("click_increase", 0.0)), 40.0)
			and is_equal_approx(float(armed.get("click_times", 0.0)), 20.0)
			and is_equal_approx(float(armed.get("tree_increase", 0.0)), 60.0),
			"40 increased, x1.20 and the tree's 60%% (%s)" % armed)
	return true


## A reset takes every point back, for gold the level grows; refused when the purse is short.
func _test_respec() -> bool:
	var inventory := Inventory.new()
	inventory.level = 6
	_check(inventory.respec_cost() == 0.0 and not inventory.respec(), "nothing spent is nothing to reset")
	for i in 3:
		inventory.rank_up_skill("")
	var cost := inventory.respec_cost()
	_check(cost == SkillTree.respec_cost(6, 3) and cost > 0.0, "three points cost what the table says")
	inventory.gold = cost - 1.0
	_check(not inventory.respec() and inventory.skills.spent() == 3, "a short purse resets nothing")
	inventory.gold = cost
	_check(inventory.respec() and inventory.skills.spent() == 0 and inventory.gold == 0.0, "a full one takes it all back")
	_check(SkillTree.respec_cost(20, 3) > SkillTree.respec_cost(6, 3), "and costs more the higher the level")
	return true


## On the black screen: a stone out of the bag into a slot it fits, what stood there and every stone under
## a connector the new one lacks back into the bag, whole; and the new world keeps the tree and none of
## the bag's stones or the points.
func _test_placing() -> bool:
	var skills := Skills.new()
	skills.stones["0"] = _stone("Strength Node", 1, 3)
	skills.stones["0.0"] = _stone("Strength Node", 2, 1)
	skills.stones["0.0.0"] = _stone("Intelligence Node", 3)
	skills.stones["0.2"] = _stone("Dexterity Node", 2)
	skills.ranks = {"0": 1, "0.0": 1, "0.2": 1}
	var leaf := _stone("Dexterity Node", 1)
	var refused := skills.place(leaf, "0.0")
	_check(refused == [leaf] and skills.stones["0.0"] != leaf, "a tier-1 stone is handed back from depth 2")
	var narrow := _stone("Intelligence Node", 1, 1)
	var old_one: Item = skills.stones["0"]
	var past: Item = skills.stones["0.2"]
	var out := skills.place(narrow, "0")
	_check(skills.stones["0"] == narrow and not skills.ranks.has("0"), "the new stone stands there, no point in it")
	_check(out == [old_one, past], "out comes the old one and the stone past the one connector (%d)" % out.size())
	_check(skills.stones.has("0.0") and skills.stones.has("0.0.0"), "what hangs off the kept connector stays, whole")
	_check(not skills.stones.has("0.2") and not skills.ranks.has("0.2"), "and the rest goes, its point with it")
	var bare := skills.place(_stone("Dexterity Node", 1), "0")
	_check(bare.size() == 3 and not skills.stones.has("0.0.0"), "a leaf takes a whole subtree out under it")

	var inventory := Inventory.new()
	inventory.level = 4
	var found := _stone("Strength Node", 1, 2)
	var spare := _stone("Intelligence Node", 1)
	inventory.add(found)
	inventory.add(spare)
	var was := _stone("Dexterity Node", 1)
	inventory.skills.stones["0"] = was
	inventory.rank_up_skill("0")
	_check(not inventory.place_stone(_stone("Dexterity Node", 1), "0"), "only a stone from the bag")
	_check(inventory.place_stone(found, "0") and inventory.items.has(was) and not inventory.items.has(found),
			"the bag's stone goes in and the old one comes out to the bag")
	var next := inventory.transcended()
	_check(next.skills.stones["0"].type == "Strength Node" and next.skills.stones["0"].connectors == 2,
			"the new world keeps the tree")
	_check(next.skills.stones["0"] != found, "as a copy")
	_check(next.skills.ranks.is_empty() and not next.items.has(spare) and next.items.is_empty(),
			"but not its points, nor a stone left in the bag")
	return true


## During a run: a node goes into an empty slot or over another, one already working too (the user's, 2026-12-10),
## and stays inert, taking no point and adding nothing, until the next world wakes it.
func _test_placing_in_run() -> bool:
	var inventory := Inventory.new()
	inventory.level = 20
	var awake := _stone("Strength Node", 1, 3, [["added_damage", 3]])
	inventory.skills.stones["0"] = awake
	inventory.rank_up_skill("0")
	var before := inventory.stats().duplicate()

	var capstone := Item.rolled_capstone("titan")
	var wide := _stone("Dexterity Node", 2, 2, [["added_damage", 50]])
	var over := _stone("Intelligence Node", 1, 1)
	inventory.add(capstone)
	inventory.add(wide)
	inventory.add(over)
	_check(inventory.can_place_stone(over, "0"),
			"over a node already working too, in a run as on the black screen")
	_check(inventory.place_stone(wide, "0.0", true) and wide.inert and not inventory.items.has(wide),
			"an empty slot takes a node, out of the bag and inert")
	_check(inventory.place_stone(capstone, "0.1", true), "a capstone too")

	_check(inventory.why_not_skill("0.0") == SkillTree.INERT and not inventory.rank_up_skill("0.0"),
			"an inert node takes no point")
	_check(not inventory.rank_up_skill("0.1") and not "giant_slayer" in inventory.effects(),
			"so an inert capstone is no effect")
	# `bag_pieces` is the count the bag's own uniques read, which a node leaving the bag does move.
	var after := inventory.stats().duplicate()
	before.erase("bag_pieces")
	after.erase("bag_pieces")
	_check(after == before, "and nothing placed changes what the hero is (%s)" % after)
	_check(Achievements.state(inventory)["mastery"] == 3.0, "but the tree has grown, for Mastery")

	# Over an inert node: it and its branch come back awake, the new one inert.
	var leaf := _stone("Intelligence Node", 2)
	inventory.add(leaf)
	_check(not inventory.place_stone(leaf, "0.0.1", true), "tier 2 stands no deeper than depth 2")
	var under := _stone("Intelligence Node", 3)
	inventory.add(under)
	_check(inventory.place_stone(under, "0.0.1", true) and under.inert, "a node under an inert one is inert too")
	_check(inventory.place_stone(leaf, "0.0", true), "a leaf goes over the inert node")
	_check(inventory.items.has(wide) and inventory.items.has(under) and not wide.inert and not under.inert,
			"which comes back to the bag awake, with its branch")
	_check(inventory.skills.stones["0.0"] == leaf and leaf.inert and not inventory.skills.stones.has("0.0.1"),
			"and the leaf stands there, inert")

	# Nodes take no room (the user's, 2026-12-10): a bag full of gear still takes back what a swap pushes out.
	var bare_leaf := _stone("Strength Node", 1)
	var one_connector := _stone("Strength Node", 1, 1)
	var full := Inventory.new()
	full.skills.stones["0"] = _stone("Strength Node", 1, 1)
	full.skills.stones["0"].inert = true
	full.skills.stones["0.0"] = _stone("Strength Node", 2)
	full.skills.stones["0.0"].inert = true
	full.add(bare_leaf)
	full.add(one_connector)
	while not full.is_full():
		full.add(Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, RandomNumberGenerator.new()))
	_check(full.total() == full.capacity() and full.items.size() == full.capacity() + 2, "the nodes take no room")
	var bag_before := full.items.size()
	_check(full.place_stone(bare_leaf, "0", true) and full.items.size() == bag_before + 1 and not full.encumbered(),
			"two coming back for one going in still fit a full bag")
	_check(full.place_stone(one_connector, "0", true) and full.skills.stones.has("0.0") == false
			and full.items.size() == bag_before + 1, "one for one is no more than it held")

	# Over a node already working: it comes back to the bag awake, its points with it, and the points under it,
	# which nothing leads to now, come back too.
	var working := Inventory.new()
	working.level = 20
	working.skills.stones["0"] = _stone("Strength Node", 1, 1)
	working.skills.stones["0.0"] = _stone("Strength Node", 2)
	working.rank_up_skill("0")
	working.rank_up_skill("0.0")
	var replaced: Item = working.skills.stones["0"]
	var newcomer := _stone("Dexterity Node", 1, 1)
	working.add(newcomer)
	_check(working.place_stone(newcomer, "0", true) and newcomer.inert and working.items.has(replaced)
			and not replaced.inert, "a working node gives way, back to the bag awake, the new one inert")
	_check(working.skills.stones.has("0.0") and working.skills.spent() == 0,
			"what hangs off it stays, every point there handed back (%s)" % working.skills.ranks)

	# The next world wakes all of it; the old world's stones stay as they were, for a write that fails.
	var next := inventory.transcended()
	_check(next.skills.stones.values().all(func(stone: Item) -> bool: return not stone.inert),
			"the next world wakes every node")
	_check(next.skills.ranks.is_empty() and next.skills.why_not("0", 5).is_empty(), "and they take points there")
	_check(inventory.skills.stones["0.1"].inert and inventory.skills.stones["0.0"].inert,
			"while the world left behind is untouched")
	return true


## A node moves into a slot nothing stands in with all that hangs off it and their points (the list's drag, the
## user's, 2026-12-10): never onto a node, into its own branch or deeper than any of them reaches, and a point
## left with nothing leading to it comes back.
func _test_moving() -> bool:
	var skills := Skills.new()
	skills.stones["0"] = _stone("Strength Node", 5, 3)
	var branch := _stone("Strength Node", 5, 1)
	skills.stones["0.0"] = branch
	var leaf := _stone("Intelligence Node", 3)
	skills.stones["0.0.0"] = leaf
	skills.stones["0.1"] = _stone("Strength Node", 2, 1)
	skills.ranks = {"0": 2, "0.0": 1, "0.0.0": 1}
	_check(not SkillTree.can_move("0.0", "0.1", skills.stones) and not SkillTree.can_move("", "0.2", skills.stones),
			"never onto a node, and the root never moves")
	_check(not SkillTree.can_move("0", "0.2", skills.stones), "never into its own branch")
	_check(not SkillTree.can_move("0.0", "0.1.0", skills.stones) and not skills.move("0.0", "0.1.0")
			and skills.stones["0.0"] == branch, "nor where one it carries would stand deeper than it reaches: refused whole")
	_check(skills.move("0.0", "0.2") and skills.stones["0.2"] == branch and skills.stones["0.2.0"] == leaf
			and not skills.stones.has("0.0") and not skills.stones.has("0.0.0"), "it moves with what hangs off it")
	_check(skills.ranks == {"0": 2, "0.2": 1, "0.2.0": 1}, "and their points (%s)" % skills.ranks)
	_check(skills.move("0.2.0", "0.1.0") and skills.stones["0.1.0"] == leaf and skills.ranks == {"0": 2, "0.2": 1},
			"under a node holding none, its point comes back (%s)" % skills.ranks)
	return true


## The tree and its points go into the save and come back; a save from before the tree starts from the
## starter with every point free, and points that overspend or that nothing leads to are handed back.
func _test_save() -> bool:
	var inventory := Inventory.new()
	inventory.level = 5
	inventory.skills.stones["0"] = _stone("Strength Node", 2, 1, [["added_stone_ranks", 2]])
	inventory.skills.stones["0.0"] = _stone("Intelligence Node", 2)
	inventory.skills.ranks = {"0": 3, "0.0": 1}
	_check(inventory.save(TEST_PATH), "saved")
	var back := Inventory.load_from(TEST_PATH)
	_check(back.skills.tree_dict() == inventory.skills.tree_dict(), "the tree comes back stone for stone")
	_check(back.skills.ranks == {"0": 3, "0.0": 1}, "and its points (%s)" % back.skills.ranks)

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_PATH))
	data.erase("skill_tree")
	data.erase("skill_ranks")
	data["skills"] = {"sharpened_edge": 3}
	data["skill_bursts"] = 1
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var old := Inventory.load_from(TEST_PATH)
	_check(old.skills.tree_dict() == Skills.new().tree_dict() and old.skills.points(5) == 4,
			"a save from before the tree is the root alone, every point free")

	var loose := Skills.from_dict(inventory.skills.tree_dict(), {"0.0": 1}, 5)
	_check(loose.ranks.is_empty(), "a point nothing leads to hands every point back")
	var greedy := Skills.from_dict(inventory.skills.tree_dict(), {"0": 3, "0.0": 1}, 3)
	_check(greedy.ranks.is_empty(), "and so does more than the level earned")
	var capped := Skills.from_dict(inventory.skills.tree_dict(), {"0": 9}, 20)
	var six := Skills.from_dict(inventory.skills.tree_dict(), {"0": 6}, 20)
	_check(capped.ranks == {"0": 9} and capped.flat() == six.flat(),
			"a rank past a stone's most is kept, a book may allow it, and counts only up to the most")
	var tree := inventory.skills.tree_dict()
	tree.erase("0")
	_check(not Skills.from_dict(tree, {}, 5).stones.has("0.0"), "a stone whose parent is gone goes with it")

	# Inert survives the save, and is written only where it is set.
	var plain := _stone("Strength Node", 1)
	_check(not plain.to_dict().has("inert"), "an awake node writes no such field")
	inventory.skills.stones["0.0"].inert = true
	inventory.skills.ranks = {"0": 3}
	_check(inventory.save(TEST_PATH), "saved with an inert node")
	back = Inventory.load_from(TEST_PATH)
	_check(back.skills.stones["0.0"].inert and not back.skills.stones["0"].inert, "and it comes back inert")
	var hand_edited := Skills.from_dict(inventory.skills.tree_dict(), {"0": 3, "0.0": 1}, 5)
	_check(hand_edited.ranks == {"0": 3}, "a point saved in an inert node is dropped (%s)" % hand_edited.ranks)
	return true


## A unique node (a capstone) takes one point, has no tier and sits at any depth (the user's, 2026-12-15); the
## user's three make their base's nodes CAPSTONE_POWER% stronger, once however many, and a save's old points past one
## come back.
func _test_unique_nodes() -> bool:
	for id: String in ["warlord", "duelist", "archmage"]:
		var node := Item.rolled_capstone(id, 30)
		var base := SkillTree.base_of(node)
		_check(node.is_stone() and node.connectors == 0 and SkillTree.most_ranks(node, {base: 3}) == 1
				and SkillTree.base_ranks(node) == 1 and SkillTree.shape_text(node) == "Leaf", "%s is a 1 SP leaf" % id)
		_check(node.mods.is_empty() and node.icon() != null and node.effect_text().contains("10%"),
				"%s is its effect alone" % id)
		var skills := Skills.new()
		skills.stones["0"] = _stone(SkillTree.BASES[0], 1, 2)
		skills.stones["0.0"] = _stone(SkillTree.BASES[0], 2, 1)
		_check(SkillTree.can_place(node, "0.0.0", skills.stones), "%s sits deeper than tier 1 reaches" % id)
		skills.stones["0.0.0"] = node
		skills.stones["0.1"] = Item.rolled_capstone(id)
		skills.ranks = {"0": 1, "0.0": 1, "0.0.0": 1}
		_check(is_equal_approx(skills.power()[base], SkillTree.CAPSTONE_POWER),
				"%s's point is %s node power (%s)" % [id, base, skills.power()])
		skills.ranks["0.1"] = 1
		_check(is_equal_approx(skills.power()[base], SkillTree.CAPSTONE_POWER), "and two are no more than one")
	var titan := Item.rolled_capstone("titan")
	var back := Skills.from_dict({"0": titan.to_dict()}, {"0": 4}, 10)
	_check(back.rank_of("0") == 1 and back.points(10) == 8, "an old capstone's points past one come back")
	return true


## Intelligence's lines past the fight and the Prospector (the user's, 2026-12-16): the rune line is the best one in
## the tree, never a rank each nor summed; the bounty line a rank each, on a posting's gold and experience; the
## Prospector's points on the three finders; a held node's line its base no longer rolls is drawn again alone.
func _test_intelligence_reach() -> bool:
	var inventory := Inventory.new()
	inventory.level = 20
	inventory.skills.stones["0"] = _stone("Intelligence Node", 1, 2, [["added_rune_kills", 15], ["added_bounty_pay", 2]])
	inventory.skills.stones["0.0"] = _stone("Intelligence Node", 2, 0, [["added_rune_kills", 20]])
	inventory.skills.stones["0.1"] = Item.rolled_capstone("prospector")
	var before := inventory.stats()
	for i in 3:
		inventory.rank_up_skill("0")
	_check(inventory.rune_kills() == 15 and is_equal_approx(inventory.bounty_more(), 6.0),
			"three points: one rune line, the bounty line thrice (%d, %s)"
			% [inventory.rune_kills(), inventory.bounty_more()])
	inventory.rank_up_skill("0.0")
	inventory.rank_up_skill("0.0")
	_check(inventory.rune_kills() == 20, "two nodes' rune lines: the best, not the sum (%d)" % inventory.rune_kills())
	inventory.add_rune(RuneTable.DEPTH)
	_check(inventory.use_rune(RuneTable.DEPTH, Vector2i(3, 4), [])
			and inventory.rune_work(Vector2i(3, 4))["depth"] == [RuneTable.KILLS + 20],
			"a rune lasts the line's kills more")
	var posting := {BountyBoard.GOLD: 100.0, BountyBoard.XP: 50}
	_check(BountyBoard.gold_paid(posting, 6.0) == 106.0 and BountyBoard.xp_paid(posting, 6.0) == 53
			and BountyBoard.gold_paid(posting) == 100.0, "a bounty pays its percent more")
	inventory.rank_up_skill("0.1")
	var after := inventory.stats()
	for stat: String in SkillTree.PROSPECTOR_STATS:
		_check(is_equal_approx(float(after.get(stat, 0.0)) - float(before.get(stat, 0.0)), SkillTree.PROSPECTOR_FIND),
				"the Prospector adds %s to %s" % [SkillTree.PROSPECTOR_FIND, stat])
	var held := _stone("Intelligence Node", 1, 0, [["added_intelligence", 4]])
	var saved := held.to_dict()
	saved["mods"].append({"id": "added_orb_find", "value": 2, "locked": true})
	var back := Item.from_dict(saved)
	_check(back.mods.size() == 2 and back.mods[0]["id"] == "added_intelligence"
			and back.mods[0]["value"] == held.mods[0]["value"]
			and back.mods[1]["id"] != "added_orb_find" and back.mods[1].has("locked"),
			"a retired line is drawn again alone, its lock kept (%s)" % [back.mods])
	return true


## A capstone holding a point is its effect, once however many are placed; one with none is nothing.
func _test_effects() -> bool:
	var rng := RandomNumberGenerator.new()
	var inventory := Inventory.new()
	inventory.level = 10
	inventory.skills.stones["0"] = _stone("Strength Node", 1, 2)
	inventory.skills.stones["0.0"] = Item.rolled_capstone("titan")
	inventory.skills.stones["0.1"] = Item.rolled_capstone("titan")
	# Full, so the ones under it take points (the user's, 2026-12-10).
	for i in 3:
		inventory.rank_up_skill("0")
	_check(not "giant_slayer" in inventory.effects(), "a capstone with no point does nothing")
	inventory.rank_up_skill("0.0")
	inventory.rank_up_skill("0.1")
	_check(inventory.effects().count("giant_slayer") == 1, "two give their effect once (%s)" % [inventory.effects()])
	return true


## The light round the stone on the shelf at `path`.
func _glow(view: SkillTreeView, path: String) -> ShaderMaterial:
	return (view._lights[path] as Polygon2D).material as ShaderMaterial


## The words on the badge at `path`, and the lines on its shelf.
func _badge(view: SkillTreeView, path: String) -> String:
	return (view._badges[path] as Label).text


func _said(view: SkillTreeView, path: String) -> Array:
	return (view._words[path] as Node).get_children().map(func(line: Label) -> String: return line.text)


## A left press at `at` in the view's own pixels, down or up.
func _left(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	return event


## The list draws the tree, a press on a shelf puts a point in its node, a grip lifts one, and the Reset takes
## the points back.
## The toggle's tree (`all_slots`): every empty slot a socket with nothing held, and drawn again for its elbows.
func _test_all_slots() -> bool:
	var skills := Skills.new()
	var view := SkillTreeView.new()
	root.add_child(view)
	view.fill(skills)
	_check(view.shelves.keys() == [""], "with nothing held no empty slot shows")
	view.all_slots = true
	view.fill(skills)
	_check(view.shelves.keys() == ["", "0"] and view.squares["0"] == view.shelves["0"],
			"with the toggle on the root's empty slot stands as a socket (%s)" % [view.shelves.keys()])
	skills.place(_stone("Strength Node", 2, 2), "0")
	view.fill(skills)
	_check(view.shelves.keys() == ["", "0", "0.0", "0.1"], "and one under the node for each of its two connectors")
	await process_frame
	await process_frame
	var indented: float = (view.shelves["0.0"] as Control).get_parent().get_child(0).size.x
	view.flat = true
	view.fill(skills)
	await process_frame
	_check(indented > 0.0 and is_zero_approx((view.shelves["0.0"] as Control).get_parent().get_child(0).size.x),
			"flattened, a node two down stands flush with the root")
	view.free()
	return true


## A build makes only the rows whose node is new or changed (2026-12-16): the rest are kept, moved where they now
## stand, and a node an orb changed is written again.
func _test_kept_rows() -> bool:
	var skills := Skills.new()
	var first := _stone("Strength Node", 2, 2)
	var second := _stone("Dexterity Node", 2, 1)
	skills.place(first, "0")
	skills.place(second, "0.0")
	var view := SkillTreeView.new()
	root.add_child(view)
	view.fill(skills)
	var root_shelf: Control = view.shelves[""]
	var first_shelf: Control = view.shelves["0"]
	var second_shelf: Control = view.shelves["0.0"]
	view.all_slots = true
	view.fill(skills)
	_check(view.shelves[""] == root_shelf and view.shelves["0"] == first_shelf and view.shelves["0.0"] == second_shelf
			and view.shelves.keys() == ["", "0", "0.0", "0.0.0", "0.1"],
			"the free slots coming up keep every node's shelf (%s)" % [view.shelves.keys()])
	_check(first_shelf.get_parent().get_index() == 1 and view.shelves["0.1"].get_parent().get_index() == 4,
			"and the rows stand in the list's order")
	var line: String = SkillTree.LINES["Strength Node"].keys()[0]
	first.mods.append({"id": line, "value": ModifierTable.unit_of(line, true)})
	view.fill(skills)
	_check(view.shelves["0"] != first_shelf and view.shelves["0.0"] == second_shelf,
			"a node an orb changed gets a new shelf, the others keep theirs")
	_check(first_shelf.get_parent().is_queued_for_deletion() and first_shelf.get_parent().get_parent() == null,
			"and its old row goes")
	view.free()
	return true


func _test_page() -> bool:
	var inventory := Inventory.new()
	inventory.level = 3
	var page := SkillsPage.new(inventory, TEST_PATH, 1.0)
	root.add_child(page)
	await process_frame
	var view: SkillTreeView = page._view
	_check(view.shelves.keys() == [""] and view.squares[""] is ItemSlot,
			"a new hero's list is the root alone: the slot under it shows only while a node is held")
	_check(view._rings == [""] and _badge(view, "") == "0", "with points to spend one can go into the root, its badge 0")
	# What a point can go into is lit, the root in grey -- and breathing, a new player's cue, until their first
	# point ever is spent.
	var lit_in := func(path: String) -> Color:
		return Color(_glow(view, path).get_shader_parameter("colour"), 1.0)
	_check(view._lights[""].visible and lit_in.call("") == SkillTreeView.ROOT_LIGHT
			and _glow(view, "").get_shader_parameter("pulse") > 0.0
			and _glow(view, "").get_shader_parameter("reach") == SkillTreeView.TEACH_REACH,
			"the root is lit, wide and breathing for the first point")
	Settings.animations = Settings.Anim.NONE
	page.open()
	_check(view._lights[""].visible and _glow(view, "").get_shader_parameter("pulse") == 0.0,
			"with animations off it is lit all the same, and still")
	Settings.animations = Settings.Anim.DEFAULT
	page.open()
	var flashes: Array = []
	page.learned.connect(func(lit: Color) -> void: flashes.append(lit))
	view.slot_pressed.emit("")
	_check(inventory.skills.rank_of("") == 1 and flashes == [SkillTreeView.ROOT_GLOW] and _badge(view, "") == "1",
			"the first point goes into the root, on its badge, its card lit in the root's grey (%s)" % [flashes])
	var shine := view.get_node_or_null(ItemCard.SHINE_NAME) as Node2D
	_check(shine != null and (shine.material as ShaderMaterial).get_shader_parameter("hollow") == true,
			"and a light swells round its shelf, as round a card an orb went into")
	_check(Inventory.FIRST_POINT in inventory.tips and view._lights[""].visible
			and _glow(view, "").get_shader_parameter("pulse") == 0.0
			and _glow(view, "").get_shader_parameter("reach") == SkillTreeView.GLOW_REACH
			and SkillTreeView.GLOW_REACH < SkillTreeView.TEACH_REACH,
			"and the breathing is over: the root stands lit, still and nearer, while a point is left")
	_check(_said(view, "") == ["+1 Damage", "+1% increased Damage"],
			"its shelf says what its points add up to (%s)" % [_said(view, "")])
	inventory.gold = 1.0e9
	page.open()
	page._reset.pressed.emit()
	_check(inventory.skills.spent() == 0 and _glow(view, "").get_shader_parameter("pulse") == 0.0,
			"nor does a Reset bring it back")
	_check(Inventory.FIRST_POINT in inventory.transcended().tips, "nor a new world, which keeps what was learned")
	# A node in the root's slot: a shelf of its own a step in, lit in its base's colour, its points on its badge.
	var stone := _stone("Dexterity Node", 1, 0, [["global_increased_attack_speed", 4]])
	inventory.skills.stones["0"] = stone
	inventory.level = 5
	page.open()
	await process_frame
	_check(view.shelves.keys() == ["", "0"]
			and view.shelves["0"].get_parent().get_child(0).custom_minimum_size.x == SkillTreeView.INDENT,
			"the node stands on a shelf under the root's, a step in")
	_check(view._rings.has("") and view._rings.has("0") and _badge(view, "0") == "0/3",
			"with points to spend one can go into the root or the node, its badge 0 of its 3 (%s)" % _badge(view, "0"))
	_check(view._lights["0"].visible and lit_in.call("0") == SkillTreeView.LIGHTS["dexterity"],
			"the dexterity node lit in green (%s)" % [lit_in.call("0")])
	_check(_said(view, "0") == Array(stone.stat_lines()) + Array(stone.mod_lines()),
			"its shelf writing its lines, never the detailed ones off the black screen (%s)" % [_said(view, "0")])
	view.slot_pressed.emit("0")
	_check(inventory.skills.rank_of("0") == 1 and _badge(view, "0") == "1/3", "a press is a point, on the badge")
	view.slot_pressed.emit("0")
	view.slot_pressed.emit("0")
	_check(page._points.text == "1 skill point", page._points.text)
	_check(flashes.back() == SkillTreeView.GLOWS["dexterity"],
			"which lights its card in the node's colour (%s)" % [flashes])
	_check(not view._lights["0"].visible and view._lights[""].visible,
			"a node at its most goes dark, the root stays lit while a point is left")
	page.open()
	page._reset.pressed.emit()
	_check(inventory.skills.spent() == 0, "and the Reset takes it back")
	_check(page._scroll.custom_minimum_size.x >= BagPage.WIDTH
			and page._scroll.custom_minimum_size.x <= BagPage.TREE_MOST,
			"the page as wide as the bag at the least, the star's tree at the most")

	# A press anywhere on a shelf counts as it lets go, and a drag presses nothing.
	await process_frame
	var on: Vector2 = view._rect_of(view.shelves["0"]).get_center()
	var pressed: Array = []
	view.slot_pressed.connect(func(path: String) -> void: pressed.append(path))
	view._gui_input(_left(on, true))
	_check(pressed.is_empty(), "nothing as a press goes down")
	view._gui_input(_left(on, false))
	_check(pressed == ["0"], "and the shelf as it lets go (%s)" % [pressed])
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(0.0, BagPage.DRAG_THRESHOLD * 3.0)
	view._gui_input(_left(on, true))
	view._gui_input(drag)
	view._gui_input(_left(on, false))
	_check(pressed == ["0"], "a drag presses nothing (%s)" % [pressed])
	# The root takes a press, and has no card: its shelf writes what its points add up to (the user's, 2026-12-11).
	var centre: Vector2 = view._rect_of(view.shelves[""]).get_center()
	view._gui_input(_left(centre, true))
	view._gui_input(_left(centre, false))
	_check(pressed == ["0", ""], "a press on the root is the root's (%s)" % [pressed])
	_check(flashes.back() == SkillTreeView.ROOT_GLOW, "and lights in its grey (%s)" % [flashes])
	var middle: ItemSlot = view.squares[""]
	_check(not middle.hint.is_valid() and middle.tooltip_text.is_empty(), "the root's stone has no card")
	_check(middle.has_meta(ItemCard.STAYS) and view.squares["0"].has_meta(ItemCard.STAYS),
			"and a card stays up through the press that spends a point")
	# The grip, the black screen's alone (the user's, 2026-12-14), on a node's right and never the root's: a press
	# there let go where it went down picks the node up, one that travels lifts it, and neither spends a point.
	var tapped: Array = []
	var lifted: Array = []
	view.grip_tapped.connect(func(path: String) -> void: tapped.append(path))
	view.lift_asked.connect(func(path: String) -> void: lifted.append(path))
	var shelf_rect: Rect2 = view._rect_of(view.shelves["0"])
	var grip := Vector2(shelf_rect.end.x - 4.0, shelf_rect.get_center().y)
	_check(view._grip_at(grip) == null, "no grip off the black screen: a press there is the shelf's")
	view.black = true
	_check(view._grip_at(grip) == "0" and view._grip_at(on) == null
			and view._grip_at(Vector2(view._rect_of(view.shelves[""]).end.x - 4.0, centre.y)) == null,
			"a node's grip is its shelf's right, and the root has none")
	var spent := inventory.skills.spent()
	view._gui_input(_left(grip, true))
	view._gui_input(_left(grip, false))
	_check(tapped == ["0"] and lifted.is_empty(), "a tap on the grip picks the node up (%s)" % [tapped])
	view._gui_input(_left(grip, true))
	view._gui_input(drag)
	view._gui_input(_left(grip, false))
	_check(lifted == ["0"] and tapped == ["0"], "a drag from it lifts the node (%s)" % [lifted])
	_check(pressed == ["0", ""] and inventory.skills.spent() == spent, "and neither is a point")
	view.black = false
	# A press held still puts a point in again and again, and letting go adds none more.
	inventory.level = 20
	page.open()
	var ended: Array = []
	view.hold_ended.connect(func() -> void: ended.append(true))
	view._gui_input(_left(centre, true))
	var before := inventory.skills.rank_of("")
	view._process(SkillTreeView.HOLD_DELAY / 2.0)
	_check(inventory.skills.rank_of("") == before, "nothing before the hold's first wait")
	for i in 3:
		view._process(SkillTreeView.HOLD_DELAY)
	_check(inventory.skills.rank_of("") == before + 3,
			"then a point each time it runs out (%d)" % inventory.skills.rank_of(""))
	view._gui_input(_left(centre, false))
	_check(inventory.skills.rank_of("") == before + 3 and ended.size() == 1,
			"letting go adds none and ends the hold (%d, %d)" % [inventory.skills.rank_of(""), ended.size()])
	# A finger's first tap learns at once, as a mouse's does (the user's, 2026-12-10).
	Cursors.touched = true
	before = inventory.skills.rank_of("")
	view.slot_pressed.emit("")
	_check(inventory.skills.rank_of("") == before + 1, "a finger's first tap on a node spends a point")
	Cursors.touched = false
	page.queue_free()
	await process_frame
	return true


## An inert node on the skills page: its shelf grey at full strength, - on its badge, no light; a press spends
## nothing and says why until the mouse leaves it, its card put away for that; and the black screen draws it as
## any other.
func _test_inert_on_page() -> bool:
	var inventory := Inventory.new()
	inventory.level = 5
	var stone := _stone("Strength Node", 1)
	stone.inert = true
	inventory.skills.stones["0"] = stone
	var page := SkillsPage.new(inventory, TEST_PATH, 1.0)
	root.add_child(page)
	await process_frame
	await process_frame
	var view: SkillTreeView = page._view
	var shelf: Control = view.shelves["0"]
	_check(shelf.material != null and shelf.modulate == Color.WHITE, "its shelf grey, and not faded")
	_check(_badge(view, "0") == SkillTreeView.INERT_MARK, "with - on its badge")
	_check(not view._rings.has("0") and not view._lights["0"].visible, "and no light: a point cannot go in")
	_check(not view.squares["0"].has_meta(ItemCard.STAYS), "the card goes at a press, for the tooltip's sake")
	var on: Vector2 = view._rect_of(shelf).get_center()
	_check(view._get_tooltip(on).is_empty(), "nothing said before it is pressed")
	view.slot_pressed.emit("0")
	_check(inventory.skills.rank_of("0") == 0 and view._get_tooltip(on) == SkillTree.INERT,
			"a press spends nothing and says why (%s)" % view._get_tooltip(on))
	_check(view.has_meta(TipCard.NOW), "at once")
	var away := InputEventMouseMotion.new()
	away.position = Vector2(-50, -50)
	view._gui_input(away)
	_check(view._get_tooltip(on).is_empty() and not view.has_meta(TipCard.NOW), "until the mouse leaves it")
	var card := VBoxContainer.new()
	root.add_child(card)
	ItemDetails.fill(card, stone, ItemCard.WIDTH)
	_check(card.get_children().any(func(row: Control) -> bool: return row is Label and row.text == "Inert"),
			"its card says so")
	card.queue_free()
	var black := SkillTreeView.new()
	black.black = true
	black.fill(inventory.skills, false)
	_check(black.shelves["0"].material == null and _badge(black, "0") == "0/3",
			"the black screen draws it as any other: it is about to wake")
	black.free()
	page.queue_free()
	await process_frame
	return true


## The list: the root first, then each node followed by all that hangs off it, a step further in each level
## down; a free slot stands as a socket where it is only while what is held fits it, what it would replace
## ringed; a node carried fades with its branch; and a shelf grows round its lines.
func _test_layout() -> bool:
	var skills := Skills.new()
	skills.stones["0"] = _stone("Strength Node", 3, 3)
	skills.stones["0.0"] = _stone("Strength Node", 3, 2)
	skills.stones["0.0.0"] = _stone("Strength Node", 3)
	skills.stones["0.1"] = _stone("Strength Node", 3)
	var view := SkillTreeView.new()
	view.fill(skills)
	_check(view.shelves.keys() == ["", "0", "0.0", "0.0.0", "0.1"],
			"each node under the one it hangs off, no slot shown (%s)" % [view.shelves.keys()])
	var stepped := func(path: String) -> bool:
		var indent: Control = view.shelves[path].get_parent().get_child(0)
		return indent.custom_minimum_size.x == SkillTree.depth_of(path) * SkillTreeView.INDENT
	_check(view.shelves.keys().all(stepped), "each a step further in than the last")
	_check((view.squares["0.1"] as ItemSlot).item == skills.stones["0.1"] and (view.squares[""] as ItemSlot).item == null,
			"a node's stone a square the card can write, and the root's")
	_check(view.shelves["0"].get_child(0).get_child_count() == 2, "no grip on a node during a run")
	var black := SkillTreeView.new()
	black.black = true
	black.fill(skills, false)
	_check(black.shelves["0"].get_child(0).get_child_count() == 3 and black.shelves[""].get_child(0).get_child_count() == 2,
			"on the black screen a node with its grip on the right, the root with none")
	black.free()
	# A deep tree's steps shrink, so its last shelf keeps its width (the user's, 2026-12-14).
	var deep := {}
	for depth in range(1, 10):
		deep["0" + ".0".repeat(depth - 1)] = null
		var step := SkillTreeView._step_for(deep)
		_check(step == SkillTreeView.INDENT if depth <= 4 else step * depth <= SkillTreeView.INDENT_ROOM,
				"%d deep, the indents keep to their room (%d a step)" % [depth, step])
	view.fill(skills, false, func(_path: String) -> bool: return true)
	_check(view.shelves.keys() == ["", "0", "0.0", "0.0.0", "0.0.1", "0.1", "0.2"],
			"held, the free slots stand where they are (%s)" % [view.shelves.keys()])
	_check(not view.shelves["0.2"] is PanelContainer and view._rings.has("0.2") and view._rings.has("0.0")
			and not view._rings.has("") and not view.shelves[""].get_meta("ringed"),
			"as sockets, with the nodes it would replace ringed and never the root")
	view.fill(skills, false, func(path: String) -> bool: return path == "0.2")
	_check(view.shelves.keys() == ["", "0", "0.0", "0.0.0", "0.1", "0.2"] and view._rings == ["0.2"],
			"only those it fits (%s)" % [view._rings])
	view.carried = "0.0"
	view.fill(skills, false, func(path: String) -> bool: return path == "0.2")
	_check(view.shelves["0.0"].get_meta("ringed") and not view.shelves["0.0.0"].get_meta("ringed")
			and not view.shelves[""].get_meta("ringed")
			and not view._rings.has("0.0"), "a node carried is ringed, as the mock drew it, but takes nothing")
	view.carried = ""
	view.fill(skills)
	_check(view.shelves.keys() == ["", "0", "0.0", "0.0.0", "0.1"], "and put down, the sockets go")
	# Spending, a node with one above it short of full is dimmed (the user's, 2026-12-10).
	skills.ranks = {"0": SkillTree.most_ranks(skills.stones["0"])}
	view.fill(skills, true, Callable(), 5)
	_check(view.shelves["0"].modulate == Color.WHITE and view.shelves["0.0"].modulate == Color.WHITE
			and view.shelves["0.0.0"].modulate == OrbSlot.DIM, "only what waits on a node above it is dimmed")
	skills.ranks = {}
	# Long lines wrap, and the shelf grows round them.
	skills.stones["0.1"] = Item.rolled_capstone("midas")
	view.fill(skills)
	var scroll := UITheme.scroll()
	scroll.theme = UITheme.theme()
	scroll.size = Vector2(160, 300)
	root.add_child(scroll)
	scroll.add_child(view)
	await process_frame
	await process_frame
	_check(view.shelves["0.1"].size.y > SkillTreeView.SHELF_LEAST
			and is_equal_approx(view.shelves["0.0.0"].size.y, SkillTreeView.SHELF_LEAST),
			"a shelf grows round its lines, one with few no shorter than the least (%s, %s)"
			% [view.shelves["0.1"].size.y, view.shelves["0.0.0"].size.y])
	_check(view.size.x <= scroll.size.x, "and the list keeps to its scroll's width (%s)" % view.size.x)
	scroll.queue_free()
	await process_frame
	return true


func _test_rarity() -> bool:
	# At nothing the table is drawn exactly as it always was, draw for draw.
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = WORLD_SEED
	b.seed = WORLD_SEED
	var same := true
	for i in 500:
		var tier: EnemyRoster.Tier = [EnemyRoster.Tier.COMMON, EnemyRoster.Tier.ELITE, EnemyRoster.Tier.BOSS][i % 3]
		if ItemRarity.roll(tier, a) != ItemRarity.roll(tier, b, 0.0):
			same = false
	_check(same, "no rarity bonus changes nothing")

	for tier: EnemyRoster.Tier in ItemRarity.TIER_WEIGHTS:
		var lifted := ItemRarity.weights_for(tier, 50.0)
		_check(not lifted.has(ItemRarity.Rarity.UNIQUE), "a bonus never reaches uniques")
		var plain := ItemRarity.weights_for(tier, 0.0)
		var total_plain := 0.0
		var total_lifted := 0.0
		for step: ItemRarity.Rarity in plain:
			total_plain += int(plain[step])
			total_lifted += int(lifted[step])
		var common_share := int(lifted[ItemRarity.Rarity.COMMON]) / total_lifted
		var plain_share := int(plain[ItemRarity.Rarity.COMMON]) / total_plain
		_check(common_share < plain_share, "a bonus shrinks the common share")
		var elite_share := int(lifted[ItemRarity.Rarity.ELITE]) / total_lifted
		_check(elite_share > int(plain[ItemRarity.Rarity.ELITE]) / total_plain, "and grows the elite one")

	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var plain_mean := 0.0
	var lifted_mean := 0.0
	for i in SHAPE_ROLLS:
		plain_mean += ItemRarity.roll(EnemyRoster.Tier.COMMON, rng)
		lifted_mean += ItemRarity.roll(EnemyRoster.Tier.COMMON, rng, 60.0)
	_check(lifted_mean > plain_mean * 1.1, "a rarity bonus lifts the average step (%.3f vs %.3f)"
			% [lifted_mean / SHAPE_ROLLS, plain_mean / SHAPE_ROLLS])
	return true


func _test_gold_and_orbs() -> bool:
	_check(OrbTable.chance_for("Skeleton Warrior", 50.0) > OrbTable.chance_for("Skeleton Warrior"),
			"orb find lifts the orb chance")
	_check(OrbTable.chance_for("Skeleton Warrior", 1e9) <= 1.0, "never past certainty")

	var cell := Vector2i(8, 0)
	var plain := Encounter.for_tile(cell, "grass")
	var rich := Encounter.for_tile(cell, "grass")
	rich.arm({"gold_find": 100.0, "item_rarity": 20.0, "orb_find": 10.0})
	_check(is_equal_approx(rich.gold_find, 100.0) and is_equal_approx(rich.item_rarity, 20.0)
			and is_equal_approx(rich.orb_find, 10.0), "a fight reads the Fortune stats")
	_play_out(plain)
	_play_out(rich)
	_check(plain.gold > 0 and rich.gold >= plain.gold * 2 - plain.enemies,
			"doubled gold find doubles the purse (%d vs %d)" % [rich.gold, plain.gold])
	return true


## Skill nodes fall on a roll of their own (`SkillTree.roll`): a tier no deeper than the ground allows,
## lines lifted by it, now and then a capstone -- a unique-rarity leaf carrying its row's lines -- and
## none at all from a fight nobody told to drop them.
func _test_stone_drops() -> bool:
	# One tier a wall's band of land: I inside the first wall, II past it, III past the second...
	var reach := []
	for level in range(1, 12):
		reach.append(SkillTree.deepest(level))
	_check(reach == [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4] and SkillTree.deepest(100000) == SkillTree.MOST_TIER,
			"the ground sets the deepest tier (%s)" % [reach])
	@warning_ignore("integer_division")
	var per_wall := MapBuilder.WALL_STEP / MapBuilder.LEVEL_TILES
	for walls in range(1, SkillTree.MOST_TIER):
		var past := 1 + walls * per_wall
		_check(SkillTree.deepest(past - 1) == walls and SkillTree.deepest(past) == walls + 1,
				"wall %d's land opens tier %d (item level %d)" % [walls, walls + 1, past])
	var enemy: String = Encounter.for_tile(Vector2i(4, 2), "grass").lineup[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var level := 10
	var tiers := {}
	var capstones := 0
	var stones := 0
	for i in SHAPE_ROLLS:
		var stone := SkillTree.roll(enemy, rng, level, 1.0e6)
		if stone == null:
			continue
		stones += 1
		tiers[stone.stone_tier] = true
		_check(stone.is_stone() and stone.stone_tier >= 1 and stone.stone_tier <= SkillTree.deepest(level),
				"a stone's tier is one the ground allows (%d)" % stone.stone_tier)
		_check(stone.connectors >= 0 and stone.connectors <= SkillTree.MOST_CONNECTORS, "and its connectors 0 to 3")
		_check(stone.mod_level() == stone.level and stone.mods.all(func(mod: Dictionary) -> bool:
				return stone.tier_of(mod) <= stone.level), "its lines' tiers are its level's, never more")
		if stone.capstone.is_empty():
			_check(stone.type in SkillTree.BASES and stone.rarity != ItemRarity.Rarity.UNIQUE,
					"an ordinary stone is one of the three bases")
			continue
		capstones += 1
		_check(stone.rarity == ItemRarity.Rarity.UNIQUE and stone.connectors == 0
				and stone.mods.is_empty() and stone.stats.is_empty(), "a capstone is a unique-rarity leaf, its effect alone")
	_check(tiers.size() == SkillTree.deepest(level), "every tier the ground allows turns up (%s)" % [tiers.keys()])
	_check(stones > 0 and stones < SHAPE_ROLLS, "a stone is a chance, not a certainty (%d)" % stones)
	_check(capstones > 0 and capstones * 4 < stones, "and a capstone a rare one (%d of %d)" % [capstones, stones])

	# A fight drops stones only once told to.
	for told: bool in [false, true]:
		var fight := Encounter.for_tile(Vector2i(4, 2), "grass")
		fight.arm({"damage": 1.0e9, "drop_rate": 1.0e6})
		fight.stone_drops = told
		fight.stone_rng.seed = WORLD_SEED
		var found := [0]
		fight.loot_dropped.connect(func(_index: int, item: Item) -> void:
			if item.is_stone():
				found[0] += 1)
		_play_out(fight)
		_check((found[0] > 0) == told, "a fight %s stones (%d)" % ["drops" if told else "never drops", found[0]])
	return true


func _play_out(fight: Encounter) -> void:
	fight.start()
	for i in 200000:
		if fight.finished:
			return
		if not fight.hit():
			fight.advance(0.05)


## A root the walls have widened past ten branches: a branch's step is then two digits long, where a
## node's own are one, and nothing that reads a path takes branch 1 for branch 10 -- not a slot, not
## what a narrower node pushes out, not the save.
func _test_wide_root() -> bool:
	SkillTree.root_slots = 11
	var skills := Skills.new()
	_check(SkillTree.exists("10", skills.stones) and not SkillTree.exists("11", skills.stones),
			"eleven branches: the eleventh is there, and no twelfth")
	_check(SkillTree.index_of("10") == 10 and SkillTree.depth_of("10.2") == 2 and SkillTree.parent_of("10.2") == "10"
			and SkillTree.branch_of("10.2.1") == "10" and SkillTree.child_of("10", 2) == "10.2",
			"a two-digit step is one step")
	skills.stones["1"] = _stone("Strength Node", 1, 3)
	skills.stones["1.0"] = _stone("Dexterity Node", 2)
	skills.stones["10"] = _stone("Strength Node", 1, 3)
	skills.stones["10.2"] = _stone("Dexterity Node", 2, 1)
	skills.stones["10.2.0"] = _stone("Intelligence Node", 3)
	_check(SkillTree.exists("10.2.0", skills.stones) and not SkillTree.exists("10.10", skills.stones),
			"under the eleventh branch a node's own steps are still its three")
	skills.ranks = {"1": 1, "10": 1, "10.2": 1}
	var out := skills.place(_stone("Intelligence Node", 1), "1")
	_check(out.size() == 2 and skills.stones.has("10.2.0") and skills.ranks == {"10": 1, "10.2": 1},
			"a leaf on branch 1 pushes out branch 1's nodes, and none of branch 10's (%d)" % out.size())
	out = skills.place(_stone("Strength Node", 1, 2), "10")
	_check(out.size() == 3 and not skills.stones.has("10.2") and not skills.stones.has("10.2.0"),
			"a node with two connectors on branch 10 loses what hung off its third (%d)" % out.size())
	skills.stones["10.1"] = _stone("Dexterity Node", 2)
	skills.ranks = {"10": 1, "10.1": 1}
	var back := Skills.from_dict(skills.tree_dict(), skills.ranks, 5)
	_check(back.tree_dict() == skills.tree_dict() and back.ranks == skills.ranks,
			"the save keeps a node on the eleventh branch, and its points (%s)" % [back.stones.keys()])
	SkillTree.root_slots = SkillTree.ROOT_CONNECTORS
	return true
