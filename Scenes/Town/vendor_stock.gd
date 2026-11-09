class_name VendorStock
extends RefCounted
## What a vendor has on its shelf: `SIZE` pieces or orbs, rolled off the drop tables leaning the
## player's way and written into the town's drawer (`TownState.visit`), never worked out from a seed
## again. Static and node-free. It gets more one way only: the player pays for a `reroll`.
##
## A bought square is emptied, not closed up: the shelf is always `SIZE` squares, and the empty one
## says the vendor is out of that thing until a reroll is paid for.

const SIZE := 6

## The drawer's keys.
const ITEMS := "items"
const ORBS := "orbs"
## How many times each shelf has ever been rerolled for gold, as `{ITEMS: n, ORBS: n}`: two counters,
## never reset, so each shelf's price only climbs.
const REROLLS := "rerolls"


## Fills a town's shelves the first time it is walked into, and never again for free. Says whether it
## did, so the caller knows whether to save. `tier` is a `TownWorld.Tier` and `cell` the town's own.
static func restock(drawer: Dictionary, tier: int, cell: Vector2i,
		rng: RandomNumberGenerator, walls := OrbTable.EVERY_WALL) -> bool:
	if drawer.has(ITEMS):
		return false
	_fill(drawer, ITEMS, tier, cell, rng, walls)
	_fill(drawer, ORBS, tier, cell, rng, walls)
	return true


## One fresh shelf (`key` is `ITEMS` or `ORBS`), bought. That shelf's own count goes up, which makes its
## next one dearer (`TownPrices.reroll_price`); the other vendor's shelf and price are untouched. The
## caller takes the gold.
static func reroll(drawer: Dictionary, key: String, tier: int, cell: Vector2i,
		rng: RandomNumberGenerator, walls := OrbTable.EVERY_WALL) -> void:
	_fill(drawer, key, tier, cell, rng, walls)
	var counts: Variant = drawer.get(REROLLS, null)
	if typeof(counts) != TYPE_DICTIONARY:
		counts = {}
		drawer[REROLLS] = counts
	(counts as Dictionary)[key] = rerolls(drawer, key) + 1


## How many times the `key` shelf has been rerolled for gold, ever.
static func rerolls(drawer: Dictionary, key: String) -> int:
	var counts: Variant = drawer.get(REROLLS, null)
	if typeof(counts) != TYPE_DICTIONARY:
		return 0
	var count: Variant = (counts as Dictionary).get(key, 0)
	return maxi(0, int(count)) if typeof(count) in [TYPE_INT, TYPE_FLOAT] else 0


## `SIZE` of one kind. One shelf at a time, in a fixed order on the first stocking, so a seed deals the
## same town twice. The orbs are those `walls` (the deepest ever broken) unlocks.
static func _fill(drawer: Dictionary, key: String, tier: int, cell: Vector2i,
		rng: RandomNumberGenerator, walls: int) -> void:
	var shelf := []
	for i in SIZE:
		shelf.append(roll_item(tier, cell, rng).to_dict() if key == ITEMS
				else OrbTable.roll_favoured(rng, walls))
	drawer[key] = shelf


## One piece for the shelf, off the drop tables and no second set of numbers: the type by `LootTable`'s
## own weights, made of what the town's tile level is, as a drop's is its tile's; the rarity rolled off
## the tier *above* the rabble round the town (a village trades as its elites do, a town and a fortress
## as a boss does); the level the better of two rolls under what that tier could drop here.
static func roll_item(tier: int, cell: Vector2i, rng: RandomNumberGenerator) -> Item:
	var carried := EnemyRoster.Tier.ELITE if tier == TownWorld.Tier.SMALL else EnemyRoster.Tier.BOSS
	var rarity := ItemRarity.roll(carried, rng)
	var level := roll_level(rarity, ceiling(cell, carried), rng)
	return Item.rolled(LootTable.weighted(rng, MapBuilder.item_level_of(cell)), rarity, rng, level)


## The highest level a body of `tier` (an `EnemyRoster.Tier`) could drop a piece at on `cell`: what a
## counter rolls under, the shelf's and the board's alike.
static func ceiling(cell: Vector2i, tier: int) -> int:
	return maxi(1, MapBuilder.item_level_of(cell) + int(LootTable.TIER_LEVEL[tier]))


## A level for a piece off a counter: the better of two rolls under `top`.
static func roll_level(rarity: ItemRarity.Rarity, top: int, rng: RandomNumberGenerator) -> int:
	return maxi(ItemRarity.roll_level(rarity, top, rng), ItemRarity.roll_level(rarity, top, rng))


## The pieces on the shelf, with a `null` where one has been bought. Empty for a town that has not been
## stocked. Fresh `Item`s every time: a change to one is lost unless it is `put` back.
static func items(drawer: Dictionary) -> Array:
	var shelf := []
	for entry: Variant in _shelf(drawer, ITEMS):
		shelf.append(Item.from_dict(entry))
	return shelf


## The orbs, with "" where one has been bought. Two of the same on one shelf is ordinary.
static func orbs(drawer: Dictionary) -> PackedStringArray:
	var shelf := PackedStringArray()
	for entry: Variant in _shelf(drawer, ORBS):
		var orb := OrbTable.current(str(entry))
		shelf.append(orb if OrbTable.ORBS.has(orb) else "")
	return shelf


## Takes what was bought off the shelf; the square stays, empty, until a reroll. One emptying for both
## shelves: "" is not a piece and not an orb this build has, so both readers give back nothing for it.
static func take(drawer: Dictionary, key: String, index: int) -> void:
	var saved: Variant = drawer.get(key, null)
	if typeof(saved) != TYPE_ARRAY or index < 0 or index >= (saved as Array).size():
		return
	(saved as Array)[index] = ""


## Writes a shelf piece back where it stood, after the player has spent an orb of their own on it.
static func put(drawer: Dictionary, index: int, item: Item) -> void:
	var shelf := _shelf(drawer, ITEMS)
	if index >= 0 and index < shelf.size():
		shelf[index] = item.to_dict()


## A saved shelf, or nothing at all when the file does not hold one of the right size -- a town never
## visited, or a save edited by hand. A half-written shelf is not guessed at: the vendor is out of
## stock until a reroll, which is the one state that needs no repair.
static func _shelf(drawer: Dictionary, key: String) -> Array:
	var saved: Variant = drawer.get(key, null)
	if typeof(saved) != TYPE_ARRAY or (saved as Array).size() != SIZE:
		return []
	return saved
