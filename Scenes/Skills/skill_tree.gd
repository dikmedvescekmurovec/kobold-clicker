class_name SkillTree
extends RefCounted
## The skill tree's rules, tables and no state: what a stone is allowed where, what a point needs, what
## a body leaves and what the root is. What the player has placed and learned is `Skills`.
##
## A slot is a **path**: the root's children "0", "1", "2", a child of "1" is "1.0" or "1.1", and so on,
## one digit a step. Its depth is how many steps it has. A slot exists while the stone above it has the
## connector it hangs off, and a path names a place rather than a stone, so a swap renames nothing.

## How much gold a reset costs per point it gives back, and what each player level multiplies that by:
## gold grows with the level, and a flat price would be free by the middle of the map.
const RESPEC_GOLD := 5.0
const RESPEC_GROWTH := 1.12

const ICON_ROOT := "res://Assets/Skills/"
## An empty slot in the tree: the user's grey stone, small (`tools/skill_stones.py`), whose whole self is
## the root (`icon("root")`).
const EMPTY_NODE := "Stones/base_small"

## The slot every skill stone's kind names in `LootTable.KINDS`: no socket takes it.
const SLOT := "stone"
## The deepest tier a stone can be: the user's carved discs go to IX.
const MOST_TIER := 9
## The most child slots a stone can have.
const MOST_CONNECTORS := 3
## The root (path ""): not a stone, never moved, and one slot under it from the start (the user's,
## 2026-10-09; three until then). It takes every point the player has, with no most (the user's,
## 2026-10-09), each `ROOT_DAMAGE` damage and `ROOT_PERCENT`% increased damage (`Skills.flat`,
## `Skills.percent`).
const ROOT_DAMAGE := 1.0
const ROOT_PERCENT := 1.0
const ROOT_CONNECTORS := 1
## The root's slots now: `ROOT_CONNECTORS`, and more as the walls broken open them
## (`WallUnlocks.root_branches`, the user's, 2026-10-09). `Inventory.load_from` sets it as the save loads
## and `Inventory.reach` as a wall falls. One for the whole game, which only ever has the one inventory
## loaded, so a test that loads another or moves it puts it back.
static var root_slots := ROOT_CONNECTORS
## The three, which the tree adds with the gear's, never at a skill point's worth (`Skills.attributes`).
const ATTRIBUTES := ["strength", "dexterity", "intelligence"]
## What a stone's own count of ranks is read off (`most_ranks`): the `added_stone_ranks` line.
const RANKS_STAT := "stone_ranks"
## The lines about the tree itself (the user's, 2026-12-08), which the fight never reads: `LINKED_STAT` is
## percent increased damage for each sibling node of the same base, a rank each (`Skills.percent`; linked nodes
## until 2026-12-15, hence the name a save holds); `DEEPER_STAT` tiers deeper the node may sit (`reach_of`), once and
## never a rank each; `ROOT_STAT` how many points in the root each of its own counts as (`Skills.root_points`).
const LINKED_STAT := "linked_damage"
const DEEPER_STAT := "node_depth"
const ROOT_STAT := "root_points"
## The lines that count once however many nodes carry them and however many points are in each (the user's
## "doesn't stack", 2026-12-16): the best one line in the tree (`Skills.best`).
const RUNE_STAT := "rune_kills"
const ONCE_STATS := [RUNE_STAT]
## What `Skills.flat` leaves out: the stats a stone's lines name that are about the tree, not the fight, and those
## counted once.
const TREE_STATS := [RANKS_STAT, LINKED_STAT, DEEPER_STAT, ROOT_STAT] + ONCE_STATS
## What `why_not` says of a stone at its most.
const FULL := "Fully learned"
## And of an inert one, which is also what a press on it says (`SkillTreeView.tell`; the user's, 2026-11-05).
const INERT := "Inert until you transcend."
## And of one with a node above it not yet full (the user's, 2026-12-10), which the tree dims (`SkillTreeView._dress`).
const ABOVE := "Fill every node above it first"
## What a press or a drop of a node on a slot deeper than it reaches says (`too_deep`; the user's ask, 2026-12-11).
const TOO_DEEP := "Needs a Tier %d node or higher"
## A capstone's reach (`reach_of`): deeper than any tree grows.
const ANY_DEPTH := 1 << 30
## The capstones (the user's, 2026-10-08), the unique nodes: stones that drop as themselves, a leaf each, carrying
## the effect a fight reads (`Encounter.effects`; the three powers `Skills.power`) and nothing else: no stat and no
## line since 2026-12-15 (the user's), when each also came to take a single point and to have no tier, so it may sit
## at any depth (`reach_of`, `most_ranks`). Keyed by the badge each wears (`icon`), most of them the skill each once
## was. `base` is the stone kind's item. The numbers are `Encounter`'s
## (`EXECUTE_SHARE`, `MIDAS_*`, `UNDYING_*`), `CAPSTONE_POWER` and `PROSPECTOR_FIND`: change a sentence with its
## number.
const CAPSTONES := {
	"assassin": {"name": "Assassin", "base": "Strength Node", "effect": "execute",
		"effect_text": "A blow that leaves an enemy under 20% health kills it."},
	"whirlwind": {"name": "Whirlwind", "base": "Strength Node", "effect": "cleave",
		"effect_text": "Damage past a kill carries into the next enemy."},
	"titan": {"name": "Titan", "base": "Strength Node", "effect": "giant_slayer",
		"effect_text": "Double damage against elites and bosses."},
	"collector": {"name": "Collector", "base": "Intelligence Node", "effect": "collector",
		"effect_text": "Uniques you haven't collected yet are more likely to drop."},
	"midas": {"name": "Midas", "base": "Intelligence Node", "effect": "midas",
		"effect_text": "An item has a 20% chance to drop as 500% of its gold value instead."},
	"alchemist": {"name": "Alchemist", "base": "Intelligence Node", "effect": "alchemist",
		"effect_text": "Orb drops are rolled twice, keeping the rarest one."},
	"undying": {"name": "Undying", "base": "Dexterity Node", "effect": "second_wind",
		"effect_text": "You have a 50% chance to get half of the time back on death."},
	"warlord": {"name": "Warlord", "base": "Strength Node", "effect": "strength_power",
		"effect_text": "10% increased effect of Strength Nodes."},
	"duelist": {"name": "Duelist", "base": "Dexterity Node", "effect": "dexterity_power",
		"effect_text": "10% increased effect of Dexterity Nodes."},
	"archmage": {"name": "Archmage", "base": "Intelligence Node", "effect": "intelligence_power",
		"effect_text": "10% increased effect of Intelligence Nodes."},
	# The user's, 2026-12-16, taking orb find and drop rate off the Intelligence Nodes' lines.
	"prospector": {"name": "Prospector", "base": "Intelligence Node", "effect": "prospector",
		"effect_text": "+33% to Gold Find, Orb Find and Item Drop Rate."},
}
## What each of the Warlord, the Duelist and the Archmage adds to its base's power, in percent (`Skills.power`).
const CAPSTONE_POWER := 10.0
## What the Prospector adds to each of `PROSPECTOR_STATS`, in points (`Inventory.stats`).
const PROSPECTOR_FIND := 33.0
const PROSPECTOR_STATS := ["gold_find", "orb_find", "drop_rate"]

## The three stones' items, one a base.
const BASES := ["Strength Node", "Dexterity Node", "Intelligence Node"]
## Every line a node of each base can roll, and the item level it first rolls at, whatever the node's tier (the
## user's, 2026-12-08; the tier until then). A stat with all three forms opens on "increased", "to" four levels on
## and "multiplied by" four more. A line is on one base only, but the ranks line (`RANKS_WEIGHTS`) and the
## tree's own (`TREE_STATS`) are on all three. A MORE line counts a rank each, so six ranks of x1.08 are x1.48.
## Never a PERCENT line, all attributes, a book's ranks on a base or a count of enemies: the tree would not
## count them, or ranks would multiply them past sense (DESIGN.md, "The pools are a list, not a gate").
const LINES := {
	"Strength Node": {
		"added_strength": 1, "global_increased_damage": 1, "added_stone_ranks": 1,
		"global_increased_bleed": 3, "added_bleed_faster": 3, "added_linked_damage": 3,
		"added_after_click_increase": 4, "added_click_increase": 4, "added_elite_increase": 4,
		"added_damage": 5,
		"added_node_depth": 6,
		"added_bleed": 7, "added_root_points": 7,
		"added_after_click": 8, "added_click_damage": 8, "added_elite_damage": 8,
		"more_damage": 9,
		"more_bleed": 11,
		"more_after_click": 12, "more_click_damage": 12, "more_elite_damage": 12,
	},
	"Dexterity Node": {
		"added_dexterity": 1, "global_increased_attack_speed": 1, "added_move_speed": 1,
		"global_increased_crit": 1, "added_stone_ranks": 1,
		"global_increased_crit_damage": 2,
		"added_linked_damage": 3,
		"added_swing_increase": 4, "added_first_blow_increase": 4,
		"added_crit": 5,
		"added_crit_damage": 6, "added_node_depth": 6,
		"added_root_points": 7,
		"added_swing_damage": 8, "added_first_blow": 8,
		"more_attack_speed": 9, "more_move_speed": 9, "added_double_strike": 9, "more_crit": 9,
		"more_crit_damage": 10,
		"more_swing_damage": 12, "more_first_blow": 12,
	},
	"Intelligence Node": {
		"added_intelligence": 1, "added_bounty_pay": 1, "added_item_rarity": 1, "added_experience": 1,
		"added_stone_ranks": 1,
		"added_node_chest_chance": 2, "added_gold_find": 2, "added_camp_earnings": 2, "added_salvage_share": 2,
		"added_node_spawn_speed": 2,
		"added_burn": 3, "added_burn_faster": 3, "added_node_elite_chance": 3, "added_rune_kills": 3,
		"added_fight_clock": 3, "added_linked_damage": 3,
		"added_tile_ward": 4,
		"added_node_less_health": 6, "added_node_depth": 6,
		"added_root_points": 7,
	},
}
## Lines taken off a base's pool that a held node of it has drawn again as it loads, each alone (`Item._renumber`):
## the user's, 2026-12-16, orb find and drop rate going to the Prospector.
const RETIRED := {"Intelligence Node": ["added_orb_find", "added_drop_rate"]}
## How often the ranks line is drawn on a stone of each tier, from I to IX, in place of its weight in
## `ModifierTable.NODES`. A dial.
const RANKS_WEIGHTS := [12, 10, 8, 7, 6, 5, 4, 3, 2]
## A common medium body's chance of a stone, on a roll of its own (the user's 0.25%, 2026-12-16; it was half
## gear's, 1.5%): any other body's is gear's chance scaled the same way, drop rate and all.
const STONE_CHANCE := 0.0025
## Of the stones that fall, the share that are capstones. A dial.
const CAPSTONE_SHARE := 0.05
## How often a stone falls with 0, 1, 2 and 3 child slots (the user's, 2026-10-09: 10/50/30/10%).
const CONNECTOR_WEIGHTS := [1, 5, 3, 1]

static var _icons := {}


## How deep a slot is: 1 for the root's children.
static func depth_of(path: String) -> int:
	return 0 if path.is_empty() else path.count(".") + 1


## The slot a slot hangs off: "" for the root.
static func parent_of(path: String) -> String:
	var cut := path.rfind(".")
	return "" if cut < 0 else path.left(cut)


## Which of its parent's connectors a slot hangs off.
static func index_of(path: String) -> int:
	return int(path.substr(path.rfind(".") + 1))


static func child_of(path: String, index: int) -> String:
	return str(index) if path.is_empty() else "%s.%d" % [path, index]


## Which of the root's branches a slot is on: its first step.
static func branch_of(path: String) -> String:
	return path.get_slice(".", 0)


## How many slots hang off `path` among the placed `stones`: the root's `root_slots`, a stone's
## connectors, and none under an empty slot.
static func connectors_of(path: String, stones: Dictionary) -> int:
	if path.is_empty():
		return root_slots
	return (stones[path] as Item).connectors if stones.has(path) else 0


## Whether a slot is there to be filled: well formed, and under a parent with the connector it needs.
static func exists(path: String, stones: Dictionary) -> bool:
	# The root's branch may run past the third (the walls add them); a stone's are 0 to 2.
	if not RegEx.create_from_string("^\\d+(\\.[0-2])*$").search(path):
		return false
	var parent := parent_of(path)
	return (parent.is_empty() or stones.has(parent)) and index_of(path) < connectors_of(parent, stones)


## Whether `stone` may go in `path`: a slot that is there, no deeper than it reaches.
static func can_place(stone: Item, path: String, stones: Dictionary) -> bool:
	return stone != null and stone.is_stone() and exists(path, stones) and depth_of(path) <= reach_of(stone)


## Why `stone` may not go in `path` when the one reason is its tier (`TOO_DEEP`), else "".
static func too_deep(stone: Item, path: String, stones: Dictionary) -> String:
	if stone == null or not stone.is_stone() or not exists(path, stones) or depth_of(path) <= reach_of(stone):
		return ""
	return TOO_DEEP % depth_of(path)


## The deepest a stone may sit: its tier, and what its `DEEPER_STAT` line says past it; a capstone anywhere.
static func reach_of(stone: Item) -> int:
	if not stone.capstone.is_empty():
		return ANY_DEPTH
	return stone.stone_tier + roundi(float(stone.effective_stats().get(DEEPER_STAT, 0.0)))


## Whether the stone at `from` may move, with all that hangs off it, into the empty slot `to`: never into its
## own branch, and none of them deeper than it reaches (the list's drag, the user's, 2026-12-10).
static func can_move(from: String, to: String, stones: Dictionary) -> bool:
	if not stones.has(from) or stones.has(to) or to == from or to.begins_with(from + ".") or not exists(to, stones):
		return false
	var deeper := depth_of(to) - depth_of(from)
	for key: String in stones:
		if (key == from or key.begins_with(from + ".")) and depth_of(key) + deeper > reach_of(stones[key]):
			return false
	return true


## Whether a point can reach `path` at all: the root's children always, anything else once the stone
## above it holds a point.
static func is_open(path: String, ranks: Dictionary) -> bool:
	var parent := parent_of(path)
	return parent.is_empty() or int(ranks.get(parent, 0)) > 0


## Whether every stone between `path` and the root is at its most (the user's, 2026-12-10: a point goes in only
## once the whole tree above it is full; until then a point in the parent did). The root has no most and never
## counts. Only spending asks it: points already in stay, as a book taken off may leave a node above short
## (`is_open` is what a save and `Skills.settle` hold to).
static func filled_above(path: String, stones: Dictionary, ranks: Dictionary, more := {}) -> bool:
	var at := parent_of(path)
	while not at.is_empty():
		if not stones.has(at) or int(ranks.get(at, 0)) < most_ranks(stones[at], more):
			return false
		at = parent_of(at)
	return true


## How many points a stone takes: its `base_ranks`, its "Takes +N skill points" line, and `more`, attribute ->
## points more on every node of that base (a book's line, `Inventory._tree`).
static func most_ranks(stone: Item, more := {}) -> int:
	if not stone.capstone.is_empty():
		return 1
	return base_ranks(stone) + roundi(float(stone.effective_stats().get(RANKS_STAT, 0.0))) \
			+ int(more.get(base_of(stone), 0))


## The points a stone takes before its line: its tier and two (the user's, 2026-10-30; one until then), a
## capstone one. The card writes it apart from the line (the user's, 2026-10-30).
static func base_ranks(stone: Item) -> int:
	return 1 if not stone.capstone.is_empty() else stone.stone_tier + 2


static func can_rank(path: String, stones: Dictionary, ranks: Dictionary, free_points: int, more := {}) -> bool:
	return why_not(path, stones, ranks, free_points, more).is_empty()


## Why a point cannot go into `path`, or "" when it can. The root has no most and is always open, so
## only the points can stop it. `more` is `most_ranks`'.
static func why_not(path: String, stones: Dictionary, ranks: Dictionary, free_points: int, more := {}) -> String:
	if not path.is_empty() and not stones.has(path):
		return "No node here"
	if not path.is_empty() and (stones[path] as Item).inert:
		return INERT
	if not path.is_empty() and int(ranks.get(path, 0)) >= most_ranks(stones[path], more):
		return FULL
	if not filled_above(path, stones, ranks, more):
		return ABOVE
	if free_points <= 0:
		return "No skill points left"
	return ""


## Which attribute a stone is: "strength", "dexterity" or "intelligence".
static func base_of(stone: Item) -> String:
	return LootTable.kind_of(stone.type).trim_suffix("_stone")


## The deepest tier a stone can fall at on ground of item level `tile_level`: one a wall's band of land (the
## user's, 2026-12-16) -- tier I inside the first wall, II past it, III past the second, and on to `MOST_TIER`.
## Until then each tier lasted a level longer than the one before (1, 2-3, 4-6...), IX by level 37.
@warning_ignore("integer_division")
static func deepest(tile_level: int) -> int:
	var per_wall := MapBuilder.WALL_STEP / MapBuilder.LEVEL_TILES
	return clampi(1 + (maxi(tile_level, 1) - 1) / per_wall, 1, MOST_TIER)


## One kill's stone, or null (`Encounter._drop_stone`): gear's chance (`LootTable.chance_for`) scaled to
## `STONE_CHANCE` for a common body, a tier evenly up to what the ground allows, and the rarity and the level
## a piece of gear would roll off this body. One in `CAPSTONE_SHARE` is a capstone, any of them alike.
static func roll(enemy_name: String, rng: RandomNumberGenerator, tile_level := 1, drop_rate := 0.0,
		item_rarity := 0.0) -> Item:
	var share := STONE_CHANCE / float(LootTable.TIER_CHANCE[EnemyRoster.Tier.COMMON])
	if rng.randf() >= LootTable.chance_for(enemy_name, drop_rate) * share:
		return null
	var body := EnemyRoster.tier_of(enemy_name)
	var tier := rng.randi_range(1, deepest(tile_level))
	if rng.randf() < CAPSTONE_SHARE:
		var ids := CAPSTONES.keys()
		return Item.rolled_capstone(ids[rng.randi_range(0, ids.size() - 1)],
				LootTable.drop_level(body, tile_level, ItemRarity.Rarity.UNIQUE, rng))
	var rarity := ItemRarity.roll(body, rng, item_rarity)
	var level := LootTable.drop_level(body, tile_level, rarity, rng)
	return Item.rolled(BASES[rng.randi_range(0, BASES.size() - 1)], rarity, rng, level, tier,
			_connectors(rng))


## The first node a player finds, promised (`Encounter.PROMISED`'s `NODE`; the user's, 2026-10-10): a
## common Strength Node with every connector, so the root's one slot opens `MOST_CONNECTORS` more. Its
## tier and its level are the ground's, as `roll`'s are.
static func first(enemy_name: String, rng: RandomNumberGenerator, tile_level := 1) -> Item:
	var level := LootTable.drop_level(EnemyRoster.tier_of(enemy_name), tile_level, ItemRarity.Rarity.COMMON, rng)
	return Item.rolled(BASES[0], ItemRarity.Rarity.COMMON, rng, level,
			rng.randi_range(1, deepest(tile_level)), MOST_CONNECTORS)


## The lines a node of `item_type` at item `level` may roll: its base's, as far as the level unlocks.
## The item level `id` first rolls at on any base, or 1 for a line no base lists (a capstone's alone).
static func first_level(id: String) -> int:
	var first := 0
	for base: String in LINES:
		if LINES[base].has(id):
			first = int(LINES[base][id]) if first == 0 else mini(first, int(LINES[base][id]))
	return maxi(first, 1)


static func lines_for(item_type: String, level: int) -> PackedStringArray:
	var out := PackedStringArray()
	var lines: Dictionary = LINES[item_type]
	for id: String in lines:
		if int(lines[id]) <= level:
			out.append(id)
	return out


static func ranks_weight(tier: int) -> int:
	return RANKS_WEIGHTS[clampi(tier, 1, MOST_TIER) - 1]


static func _connectors(rng: RandomNumberGenerator) -> int:
	return LootTable.weighted_index(CONNECTOR_WEIGHTS, rng)


## A stone's shape as its card writes it: "Tier 3 · 2 connectors", "Tier 2 · Leaf", a tierless capstone "Leaf".
static func shape_text(stone: Item) -> String:
	if not stone.capstone.is_empty():
		return "Leaf"
	var children := "Leaf" if stone.connectors == 0 else "%d connector%s" % [
			stone.connectors, "" if stone.connectors == 1 else "s"]
	return "Tier %d · %s" % [stone.stone_tier, children]


## A stone as the tree draws it (`SkillTreeView`, the user's, 2026-10-09): its base's small disc, with no
## numeral, or a capstone's badge whole, since at the small disc's 16 px the badges are mush. The bag
## shows the carved disc (`Item.icon`).
static func node_icon(stone: Item) -> Texture2D:
	if not stone.capstone.is_empty():
		return icon(stone.capstone)
	return icon("Stones/%s_small" % base_of(stone).left(3))


## A capstone's badge, the root's grey stone (`"root"`), or a path under `ICON_ROOT` (`node_icon`).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load(ICON_ROOT + id + ".png")
	return _icons[id]


## What resetting `spent` points costs a player at `level`; nothing when nothing is spent.
static func respec_cost(level: int, spent: int) -> float:
	if spent <= 0:
		return 0.0
	return maxf(1.0, roundf(RESPEC_GOLD * spent * pow(RESPEC_GROWTH, maxi(level, 1) - 1)))
