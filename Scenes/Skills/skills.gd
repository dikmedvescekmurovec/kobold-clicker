class_name Skills
extends RefCounted
## The player's skill tree: what stands where and what it adds up to. The rules, and what a path is,
## are `SkillTree`'s.
##
## The stones are kept from world to world; one placed during a run is inert until the next (`place`), and
## one moved keeps its points (`move`). The ranks are a world's. The points
## to spend are not stored: they are the level's (`earned`) less what is spent, so a save can never disagree
## with itself about how many there are.

## The placed stones, path -> Item. The root is no stone and is not here. A new hero has none: the root
## alone, its one slot empty (the user's, 2026-10-10; a dexterity stone stood in it until then, and a save
## that holds one keeps it).
var stones := {}
## path -> points, only for stones holding any, and the root's under "" once it holds any.
var ranks := {}


## Points a player at `level` has earned: one a level past the first.
static func earned(level: int) -> int:
	return maxi(level - 1, 0)


func rank_of(path: String) -> int:
	return int(ranks.get(path, 0))


func spent() -> int:
	var total := 0
	for path: String in ranks:
		total += int(ranks[path])
	return total


## Points still to spend at `level`.
func points(level: int) -> int:
	return maxi(earned(level) - spent(), 0)


## `more` is attribute -> points more each node of that base takes (`SkillTree.most_ranks`).
func why_not(path: String, level: int, more := {}) -> String:
	return SkillTree.why_not(path, stones, ranks, points(level), more)


func rank_up(path: String, level: int, more := {}) -> bool:
	if not why_not(path, level, more).is_empty():
		return false
	ranks[path] = rank_of(path) + 1
	return true


## Takes every point back. What that costs is the inventory's business.
func reset() -> void:
	ranks = {}


## Every stat the stones holding points add before anything multiplies -- their base stats and FLAT
## lines, each once a rank -- less the attributes, which `attributes` counts, the tree's own lines
## (`SkillTree.TREE_STATS`) and the power lines, which `power` counts; and the root's damage, a point each
## (`SkillTree.ROOT_DAMAGE`, over `root_points`).
## In all three sums `extra` is ranks more on every stone holding a point (the Sage's Abacus at IV) and
## `bases` attribute -> points more the stones of that base take (a book's line): `_times`. In this and
## `percent`, never `attributes`, `power` is attribute -> how much more that base's lines are worth, in
## percent (a book's line, the user's, 2026-11-05).
func flat(extra := 0, bases := {}, power := {}) -> Dictionary:
	var out := _root_line(SkillTree.ROOT_DAMAGE, extra, bases)
	for path: String in _stones_held():
		var stats := (stones[path] as Item).effective_stats()
		var worth := _worth(path, extra, bases, power)
		for stat: String in stats:
			if not stat in SkillTree.TREE_STATS and not stat in SkillTree.ATTRIBUTES \
					and not stat.ends_with(Inventory.SKILL_POWER):
				out[stat] = float(out.get(stat, 0.0)) + float(stats[stat]) * worth
	return out


## Every stat they increase, in percent: their GLOBAL lines, a rank each, the linked-damage line, a rank
## and a node of `siblings` each, and the root's increased damage (`SkillTree.ROOT_PERCENT`). Summed, not
## compounded: two of 10% increased damage are 20%.
func percent(extra := 0, bases := {}, power := {}) -> Dictionary:
	var out := _root_line(SkillTree.ROOT_PERCENT, extra, bases)
	for path: String in _stones_held():
		var stone: Item = stones[path]
		var lines := stone.global_percents()
		var each := float(stone.effective_stats().get(SkillTree.LINKED_STAT, 0.0))
		if each > 0.0:
			lines["damage"] = float(lines.get("damage", 0.0)) + each * siblings(path)
		var worth := _worth(path, extra, bases, power)
		for stat: String in lines:
			out[stat] = float(out.get(stat, 0.0)) + float(lines[stat]) * worth
	return out


## Every stat they multiply, in hundredths over 1 as a MORE line is (`Equipment.totals`): a rank each.
func more(extra := 0, bases := {}, power := {}) -> Dictionary:
	var out := {}
	for path: String in _stones_held():
		var lines := (stones[path] as Item).global_percents(0.0, ModifierTable.Kind.MORE)
		if lines.is_empty():
			continue
		var worth := _worth(path, extra, bases, power)
		for stat: String in lines:
			out[stat] = float(out.get(stat, 0.0)) + float(lines[stat]) * worth
	return out


## Attribute -> how much more that base's nodes are worth, in percent: the stones' own power lines
## (`<attribute>_power`), a rank each, and the Warlord's, the Duelist's or the Archmage's `CAPSTONE_POWER` once
## (their effect is the stat's name), which `Inventory._tree` adds to the gear's.
func power(extra := 0, bases := {}) -> Dictionary:
	var out := {}
	for attribute: String in SkillTree.ATTRIBUTES:
		out[attribute] = 0.0
	for path: String in _stones_held():
		var stats := (stones[path] as Item).effective_stats()
		var times := _times(path, extra, bases)
		for attribute: String in out:
			out[attribute] += float(stats.get(attribute + Inventory.SKILL_POWER, 0.0)) * times
	var held_effects := effects()
	for attribute: String in out:
		if attribute + Inventory.SKILL_POWER in held_effects:
			out[attribute] += SkillTree.CAPSTONE_POWER
	return out


## How many of the other nodes under the node `path` hangs from hold a point and are of its base: what the
## `LINKED_STAT` line counts (the user's, 2026-12-15; the nodes linked to it until then).
func siblings(path: String) -> int:
	var base := SkillTree.base_of(stones[path])
	var count := 0
	for other: String in _stones_held():
		if other != path and SkillTree.parent_of(other) == SkillTree.parent_of(path) \
				and SkillTree.base_of(stones[other]) == base:
			count += 1
	return count


## The points the root counts: its own, and for every point in a node with the root-points line (its
## `_times`) as many as the line says (the user's, 2026-12-08, 2026-12-15).
func root_points(extra := 0, bases := {}) -> int:
	var total := rank_of("")
	for path: String in _stones_held():
		var line := roundi(float((stones[path] as Item).effective_stats().get(SkillTree.ROOT_STAT, 0.0)))
		if line != 0:
			total += line * _times(path, extra, bases)
	return total


## The best of a line counted once (`SkillTree.ONCE_STATS`) among the stones holding a point: never a rank each,
## and two nodes never added (the user's, 2026-12-16).
func best(stat: String) -> float:
	var out := 0.0
	for path: String in _stones_held():
		out = maxf(out, float((stones[path] as Item).effective_stats().get(stat, 0.0)))
	return out


## The three attributes the tree adds: every stone holding a point's, a rank each.
func attributes(extra := 0, bases := {}) -> Dictionary:
	var out := {}
	for attribute: String in SkillTree.ATTRIBUTES:
		out[attribute] = 0.0
	for path: String in _stones_held():
		var stats := (stones[path] as Item).effective_stats()
		var times := _times(path, extra, bases)
		for attribute: String in out:
			out[attribute] += float(stats.get(attribute, 0.0)) * times
	return out


## The effects of the capstones holding a point, for `Encounter.effects`: once each, however many are
## placed.
func effects() -> Array:
	var out := []
	for path: String in _stones_held():
		var stone: Item = stones[path]
		if not stone.capstone.is_empty():
			var effect: String = SkillTree.CAPSTONES[stone.capstone]["effect"]
			if not effect.is_empty() and not effect in out:
				out.append(effect)
	return out


## The paths of the stones holding a point: `ranks` less the root's, which is in no `stones` and never
## multiplied by `extra` or `bases`.
func _stones_held() -> Array:
	return ranks.keys().filter(func(path: String) -> bool: return not path.is_empty())


## The root's damage, `per` a point it counts (`root_points`), or nothing while it counts none.
func _root_line(per: float, extra: int, bases: Dictionary) -> Dictionary:
	var counted := root_points(extra, bases)
	return {"damage": per * counted} if counted > 0 else {}


## How many times a stone's lines count: its ranks up to its most at `bases` (points spent while a book was
## worn count only while it is; the user's, 2026-11-06), and the `extra` rank.
func _times(path: String, extra: int, bases: Dictionary) -> int:
	return mini(rank_of(path), SkillTree.most_ranks(stones[path], bases)) + extra


## `_times`, at what `power` says that stone's base is worth.
func _worth(path: String, extra: int, bases: Dictionary, power: Dictionary) -> float:
	var more := float(power.get(SkillTree.base_of(stones[path]), 0.0))
	return _times(path, extra, bases) * (1.0 + more / 100.0)


## Puts `stone` in `path` (`SkillTree.can_place` first; refused, it is handed straight back) and returns
## what that takes out of the tree: the stone that stood there, and every stone under a connector the
## new one does not have -- whole, with all that hangs off it. Their points come back.
func place(stone: Item, path: String) -> Array[Item]:
	var out: Array[Item] = []
	if not SkillTree.can_place(stone, path, stones):
		out.append(stone)
		return out
	if stones.has(path):
		out.append(stones[path])
	stones[path] = stone
	ranks.erase(path)
	for key: String in stones.keys():
		# The step straight under `path` on the way down to `key` says which connector it hangs off.
		var under := key.left(path.length() + 2)
		if key.begins_with(path + ".") and SkillTree.index_of(under) >= stone.connectors:
			out.append(stones[key])
			stones.erase(key)
			ranks.erase(key)
	settle()
	return out


## The working stone at `path` made inert until the next world, an orb having gone into it during a run (the
## user's, 2026-12-16): its points come back, and every point under it that nothing leads to now (`settle`).
func lull(path: String) -> void:
	(stones[path] as Item).inert = true
	ranks.erase(path)
	settle()


## Moves the stone at `path`, with all that hangs off it and their points, into the empty slot `to`
## (`SkillTree.can_move`). Whether it moved.
func move(path: String, to: String) -> bool:
	if not SkillTree.can_move(path, to, stones):
		return false
	var moved := {}
	for key: String in stones.keys():
		if key == path or key.begins_with(path + "."):
			moved[to + key.substr(path.length())] = [stones[key], rank_of(key)]
			stones.erase(key)
			ranks.erase(key)
	for key: String in moved:
		stones[key] = moved[key][0]
		if moved[key][1] > 0:
			ranks[key] = moved[key][1]
	settle()
	return true


## Hands back every point nothing leads to any more (`SkillTree.is_open`), shallowest first so a point taken
## out of a node frees the ones under it too: a swap or a move during a run leaves no point `from_dict` would
## refuse the whole tree over.
func settle() -> void:
	var paths: Array = ranks.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return SkillTree.depth_of(a) < SkillTree.depth_of(b))
	for path: String in paths:
		if not SkillTree.is_open(path, ranks) or not path.is_empty() and not stones.has(path):
			ranks.erase(path)


## For the save: path -> the stone's own save.
func tree_dict() -> Dictionary:
	var out := {}
	for path: String in stones:
		out[path] = (stones[path] as Item).to_dict()
	return out


## Read back for a player at `level`. A save with no tree (from before there was one, or a new game)
## starts with the root alone. Stones are taken shallowest first and only where they may stand, so a
## stone whose parent is gone goes with it. A rank past a stone's own most is kept, since a worn book may
## allow it, and counts only up to the most (`_times`); then, if the points are more than the level has
## earned, or hold a point nothing leads to, every point is handed
## back: after a change there is no honest way to guess which the player would have kept. A stone the
## tree has no slot for goes into `unplaced`, for the bag (the root's 3rd- and 5th-wall branches went
## 2026-12-09); one that cannot be read is named in `lost` (`Item.from_dict`).
static func from_dict(tree: Variant, saved_ranks: Variant, level: int, lost: Array = [],
		unplaced: Array = []) -> Skills:
	var skills := Skills.new()
	if typeof(tree) != TYPE_DICTIONARY:
		return skills
	var paths: Array = (tree as Dictionary).keys().map(func(key: Variant) -> String: return str(key))
	paths.sort_custom(func(a: String, b: String) -> bool:
		var deep := SkillTree.depth_of(a) - SkillTree.depth_of(b)
		return deep < 0 or deep == 0 and a < b)
	for path: String in paths:
		var stone := Item.from_dict(tree[path], lost)
		if SkillTree.can_place(stone, path, skills.stones):
			skills.stones[path] = stone
		elif stone != null:
			unplaced.append(stone)
	if typeof(saved_ranks) != TYPE_DICTIONARY:
		return skills
	for key: Variant in saved_ranks:
		var path := str(key)
		var value: Variant = saved_ranks[key]
		if not typeof(value) in [TYPE_INT, TYPE_FLOAT] or int(value) <= 0:
			continue
		if path.is_empty():
			skills.ranks[path] = int(value)
		elif skills.stones.has(path) and not (skills.stones[path] as Item).inert:
			# A capstone took more than one point until 2026-12-15: the rest come back.
			skills.ranks[path] = int(value) if (skills.stones[path] as Item).capstone.is_empty() else 1
	if skills.spent() > earned(level) or skills.ranks.keys().any(
			func(path: String) -> bool: return not SkillTree.is_open(path, skills.ranks)):
		skills.ranks = {}
	return skills
