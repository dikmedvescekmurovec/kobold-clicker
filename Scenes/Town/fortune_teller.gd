class_name FortuneTeller
extends RefCounted
## What the fortuneteller can be asked, static and node-free. What a spell costs is
## `TownPrices.fortune_price`'s. What a town has sold is written in that town's drawer (`ASKED`); what is
## the player's own -- the chest, the uniques banished -- in `inventory.fortunes`, a plain Dictionary
## this file holds the keys of, because `Inventory` must not name a class that names `Item`'s tables
## back at it.

## The readings, which are also the keys of `TownPrices.FORTUNE_BODIES`.
const ROADS := "roads"
const TREASURE := "treasure"
## A mark on the nearest boss not yet seen, kept on him until he is won for good (`LAIR`).
const HUNT := "hunt"
const APPRAISE := "appraise"
const SCOUR := "scour"
const HOMECOMING := "homecoming"
## Not a reading but the way out of the world (`Inventory.transcended`), offered only once a wall has
## fallen.
const TRANSCEND := "transcend"
## Neither a reading nor a great spell: a unique the player picks is kept out of this world's drops
## (`dropping`), offered only once `BANISH_FROM` uniques are unlocked.
const BANISH := "banish"
## Neither a reading nor a great spell either: an orb the player picks drops no more in this world, as many as are
## paid for, each dearer than the last (`DISSOLVED`, read by `main_scene._hand_drops`; `TownPrices.DISSOLVE_GOLD`;
## the user's, 2026-12-09). Bringing one back is free.
const DISSOLVE := "dissolve"
## The order her buttons stand in.
const READINGS := [ROADS, TREASURE, HUNT, APPRAISE, SCOUR, HOMECOMING, DISSOLVE, TRANSCEND, BANISH]

## Which half a spell is in is the whole of its rule. A reading (`COMMON`) is asked as often as the
## player pays for it, at the town's own price every time; a great spell (`GREAT`) is one a settlement,
## written in that town's drawer under `ASKED` and refused there from then on. Written out, not derived
## from `READINGS`, which is the grid's order; `test_town` holds the three lists together.
const COMMON := [ROADS, TREASURE, HUNT, APPRAISE]
const GREAT := [SCOUR, HOMECOMING]

## What each reading's button says.
const LABELS := {
	ROADS: "Roads",
	TREASURE: "Treasure",
	HUNT: "Hunt",
	APPRAISE: "Appraise",
	SCOUR: "Scour",
	# "Homecoming" is two letters wider than a shelf square, and a name on her grid is clipped rather
	# than allowed to widen the page.
	HOMECOMING: "Return",
	DISSOLVE: "Dissolve",
	TRANSCEND: "Transcend",
	BANISH: "Banish",
}

## The town drawer's key, before a spell's name, for a `GREAT` spell cast there. The roads write it too:
## bought once a town.
const ASKED := "fortune_"
## `inventory.fortunes`' keys: the chest the star is over, the uniques banished from this world's drops,
## and how many banishings have been paid for here -- the price's exponent, which bringing one back never
## lowers; the lair the hunt's mark is on, by the world spot of the stop it was rolled on (a boss who runs
## keeps it, `MapBuilder.lair_stand`), and the orbs dissolved out of this world's drops. All go with the
## world: a transcension carries no `fortunes`.
const CHEST := "chest"
const LAIR := "lair"
const DISSOLVED := "dissolved"
const BANISHED := "banished"
const BANISH_PAID := "banish_paid"

## How many uniques must be unlocked (the starters count) before she offers to banish one, and how many
## she always leaves to drop. Dials, the user's (2026-10-10).
const BANISH_FROM := 24
const BANISH_LEAVES := 10

## How near the hero feels the Gollux cave (`CaveSense`), coldest first, and the most steps from it each
## warmer band holds. Bands and not the distance, so the light at the map's edge says roughly how far
## and never which tile.
const WARMTH := ["Cold", "Cool", "Warm", "Hot", "Burning"]
const WARMTH_STEPS := [16, 10, 5, 2]

## How far round the chosen tile the scour reaches: the tile and two rings, nineteen in all.
const SCOUR_RADIUS := 2
## How far round each settlement the roads show: the town and the six beside it (the user's, 2026-10-02).
const ROADS_RADIUS := 1

## What she says about a piece whose modifiers are its row's and nothing else's.
const WRITTEN := "A unique's lines are already written"


## How warm the cave feels `steps` from it: an index into `WARMTH`, 0 the coldest.
static func warmth(steps: int) -> int:
	var band := 0
	for most: int in WARMTH_STEPS:
		if steps <= most:
			band += 1
	return band


## Why she will not appraise this piece, or "" when she will.
static func why_not_appraise(item: Item) -> String:
	if item == null:
		return "Open an item in your bag"
	return WRITTEN if not item.unique.is_empty() else ""


## Every modifier this piece's kind can roll, commonest first: `{id, line, weight, share}`, `line` the
## modifier written with the band it rolls in at the piece's level and `share` its weight as a
## percentage of the whole pool. The whole pool, not what the piece lacks: a reroll draws from all of it.
static func odds(item: Item) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not why_not_appraise(item).is_empty():
		return rows
	var total := 0.0
	var pool := ModifierTable.pool_for(item.type, item.mod_level())
	for id in pool:
		total += ModifierTable.weight_of(id, item.stone_tier, item.is_stone())
	for id in pool:
		var weight := ModifierTable.weight_of(id, item.stone_tier, item.is_stone())
		rows.append({"id": id, "line": ModifierTable.band_line(id, item.mod_level(), item.is_stone()),
				"weight": weight, "share": 100.0 * weight / total})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["weight"] > b["weight"])
	return rows


static func scour_cells(center: Vector2i, radius := SCOUR_RADIUS) -> Array[Vector2i]:
	return HexMap.near(center, radius)


## The world spot of the chest the star was bought for, `TownWorld.NO_SPOT` for none.
static func chest(fortunes: Dictionary) -> Vector2i:
	return _spot(fortunes, CHEST)


## The world spot of the lair the hunt's mark is on, `TownWorld.NO_SPOT` for none.
static func lair(fortunes: Dictionary) -> Vector2i:
	return _spot(fortunes, LAIR)


## The orbs dissolved out of this world's drops, by name.
static func dissolved(fortunes: Dictionary) -> Array:
	var saved: Variant = fortunes.get(DISSOLVED, null)
	if typeof(saved) != TYPE_ARRAY:
		return []
	return (saved as Array).filter(func(orb: Variant) -> bool: return typeof(orb) == TYPE_STRING)


## `orb` out of this world's drops.
static func dissolve(fortunes: Dictionary, orb: String) -> void:
	if not dissolved(fortunes).has(orb):
		fortunes[DISSOLVED] = dissolved(fortunes) + [orb]


## `orb` back in this world's drops, for nothing.
static func undissolve(fortunes: Dictionary, orb: String) -> void:
	var gone := dissolved(fortunes)
	gone.erase(orb)
	fortunes[DISSOLVED] = gone


## A world spot written under `key`, read through `int()`, because JSON hands whole numbers back as floats.
static func _spot(fortunes: Dictionary, key: String) -> Vector2i:
	var saved: Variant = fortunes.get(key, null)
	if typeof(saved) != TYPE_ARRAY or (saved as Array).size() != 2:
		return TownWorld.NO_SPOT
	return Vector2i(int(saved[0]), int(saved[1]))


## The uniques banished from this world's drops, by id.
static func banished(fortunes: Dictionary) -> Array:
	var saved: Variant = fortunes.get(BANISHED, null)
	if typeof(saved) != TYPE_ARRAY:
		return []
	return (saved as Array).filter(func(id: Variant) -> bool: return typeof(id) == TYPE_STRING)


## How many banishings have been paid for in this world: what the next one's price doubles by.
static func banishes(fortunes: Dictionary) -> int:
	return maxi(0, int(fortunes.get(BANISH_PAID, 0)))


## `unlocked` less what is banished: the uniques a body, a chest or a bounty may hand over. Every source
## of one is handed this in `Achievements.unlocked`'s place.
static func dropping(unlocked: Array, fortunes: Dictionary) -> Array:
	var gone := banished(fortunes)
	return unlocked.filter(func(id: String) -> bool: return not gone.has(id))


## Why she will not banish `id`, or "" when she will. She always leaves `BANISH_LEAVES` to drop -- which
## also keeps the list from ever emptying under `BountyBoard`, which draws straight out of it.
static func why_not_banish(id: String, unlocked: Array, fortunes: Dictionary) -> String:
	if banished(fortunes).has(id):
		return "Already banished"
	if dropping(unlocked, fortunes).size() <= BANISH_LEAVES:
		return "You need at least %d uniques in the drop pool" % BANISH_LEAVES
	return ""


## `id` out of the drops, and one more banishing paid for. Whether she would is `why_not_banish`'s.
static func banish(fortunes: Dictionary, id: String) -> void:
	fortunes[BANISHED] = banished(fortunes) + [id]
	fortunes[BANISH_PAID] = banishes(fortunes) + 1


## `id` back in the drops, for nothing; what was paid stays paid.
static func restore(fortunes: Dictionary, id: String) -> void:
	var gone := banished(fortunes)
	gone.erase(id)
	fortunes[BANISHED] = gone


## Whether `reading` has been paid for in the town whose drawer this is: a great spell spent here, or
## the roads already bought here.
static func asked(drawer: Dictionary, reading: String) -> bool:
	return bool(drawer.get(ASKED + reading, false))
