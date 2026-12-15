class_name TileMods
extends RefCounted
## What the land past the second ice wall does to the fight on it, and what it pays for that. Rules
## only, no nodes: `for_cell` says which modifiers a tile carries and `Encounter` reads their numbers
## off `MODS`. **Nothing is saved:** a tile's modifiers are a pure function of the map's seed and the
## cell, as its chest and its variant are.
##
## A row's numbers are the dials, and `Encounter` knows each key by name:
## `enemies` / `seconds` (added to the profile's), `elite_every` (put in its place, `value`) and
## `elite_last` (the elite moves to the end of however many there now are), `hp` (a share **added** to
## every other lift of health, never compounded), `swing` and `walk_in` (factors),
## and the four it pays in -- `drop_rate`, `item_rarity`, `gold_find`, `xp`, all in percent. Barren and
## Gilded are asked for by id. `farm` is whether it can bite where there is no clock: a farm run and a camp
## carry those and no others, reward and all.

## How many walls have to stand between a tile and the middle of the map before it carries any.
const FROM_WALLS := 2
## Wild Tiles (the user's, 2026-12-09): every modifier's bite half again (`WILD_BITE`, read through `_bite`
## by `value`, `total` and `factor`), and every pay multiplied by `WILD_REWARD` (`paid`).
const WILD_BITE := 1.5
const WILD_REWARD := 2.0

## A row's `text` names its dials in braces, and `describe` writes in what they come to at the tile's
## tier; what it pays is written from the pay keys. `once` is a row that never climbs a tier: a boon
## (Sparse) and the two trades, whose "no gold" has no second step.
const MODS := {
	"thick_skinned": {"name": "Thick-skinned", "text": "Enemies have {hp}% more health.",
		"weight": 10, "farm": true, "hp": 0.5, "gold_find": 20.0},
	# A tier makes elites come sooner (`value`), never later than every second body.
	"elite_ground": {"name": "Elite Ground", "text": "One enemy in {elite_every} is an elite.",
		"weight": 10, "farm": true, "elite_every": 5, "item_rarity": 25.0,
		"not_with": ["horde", "sparse"]},
	# More of the rabble: the elite moves to the end with them (`elite_last`), so the fight still ends on it.
	"horde": {"name": "Horde", "text": "{enemies} more enemies on the same clock.",
		"weight": 10, "enemies": 5, "elite_last": true, "drop_rate": 15.0,
		"not_with": ["sparse", "elite_ground"]},
	# A boon: it takes one of the tile's places and pays nothing, four fewer bodies being its price.
	"sparse": {"name": "Sparse", "text": "{enemies} fewer enemies on the same clock.",
		"weight": 6, "once": true, "enemies": -4, "elite_last": true,
		"not_with": ["horde", "elite_ground"]},
	"short_day": {"name": "Dusk", "text": "{seconds} seconds less on the clock.",
		"weight": 10, "seconds": -8.0, "xp": 25.0},
	"mire": {"name": "Mire", "text": "Enemies spawn {walk_in} times slower.",
		"weight": 10, "walk_in": 2.0, "xp": 15.0},
	"stillness": {"name": "Stillness", "text": "Your weapon swings {swing}% slower on its own.",
		"weight": 10, "swing": 0.7, "drop_rate": 25.0},
	# The two trades, rare and never on one tile.
	"barren": {"name": "Barren", "text": "Enemies carry no gold.",
		"weight": 2, "once": true, "farm": true, "item_rarity": 60.0,
		"not_with": ["gilded"]},
	"gilded": {"name": "Gilded", "text": "Enemies drop no gear.",
		"weight": 2, "once": true, "farm": true, "gold_find": 150.0,
		"not_with": ["barren"]},
}
## The keys that multiply, so a tier raises them to its power rather than adding them again.
const FACTORS := ["swing", "walk_in"]
## What each pay key is called on the tile panel, in the order it is written.
const PAYS := {"drop_rate": "item drop rate", "item_rarity": "item rarity", "gold_find": "gold", "xp": "experience"}
const NUMERALS := ["", "", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X"]


## The modifiers on `cell`, standing in `ring` (`MapBuilder.ring_of`: the land between the ring-th
## wall and the next, so it follows the Ring of Walls' closer walls): none short of `FROM_WALLS`, then
## one draw in the first ring past it and one more in every ring after. Draws are put back, and **a
## modifier drawn again is listed again: its tier** (`describe`), which every dial reads by adding or
## multiplying once per listing.
static func for_cell(map_seed: int, cell: Vector2i, ring: int) -> Array[String]:
	var out: Array[String] = []
	var band := ring - FROM_WALLS
	if band < 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, "mods", cell])
	var count := band + 1
	var pool: Array = MODS.keys()
	while out.size() < count and not pool.is_empty():
		var weights := pool.map(func(mod: String) -> int: return int(MODS[mod]["weight"]))
		var id: String = pool[LootTable.weighted_index(weights, rng)]
		out.append(id)
		if MODS[id].get("once", false):
			pool.erase(id)
		for other: String in MODS[id].get("not_with", []):
			pool.erase(other)
	return out


## What `key` of modifier `id` comes to at `tier`: added once a tier, a factor raised to it, and
## Elite Ground's spacing divided by it. `wild`: under Wild Tiles (`_bite`).
static func value(id: String, key: String, tier: int, wild := false) -> float:
	var base := _bite(id, key, wild)
	if key in FACTORS:
		return pow(base, tier)
	if key == "elite_every":
		return maxi(2, ceili(base / tier))
	return base * tier


## One listing's `key` of `id`, half again under Wild Tiles (`wild`) where it bites: a factor raised to
## `WILD_BITE` (so a slower swing never turns into none), Elite Ground's spacing divided by it, a count
## rounded to whole bodies. A pay key never bites; `paid` lifts it.
static func _bite(id: String, key: String, wild: bool) -> float:
	var base := float(MODS[id][key])
	if not wild or key in PAYS:
		return base
	if key in FACTORS:
		return pow(base, WILD_BITE)
	if key == "elite_every":
		return base / WILD_BITE
	if key == "enemies":
		return roundf(base * WILD_BITE)
	return base * WILD_BITE


## What a tile's pay of `percent` comes to in this world, lifted under Wild Tiles (`wild`): the one
## figure `Encounter.arm` adds to the finders and `describe` writes on the tile panel.
static func paid(percent: float, wild: bool) -> float:
	return percent * (WILD_REWARD if wild else 1.0)


## One modifier as the tile panel writes it, at `tier`: its name (with the tier past the first), what
## it does and what it pays in a world under Wild Tiles or not (`wild`), the last "" for one that pays
## nothing. A pay that is no whole percent keeps its tenth, so the panel says what the fight adds.
static func describe(id: String, tier: int, wild := false) -> PackedStringArray:
	var mod: Dictionary = MODS[id]
	var text := str(mod["text"])
	for key: String in mod:
		if not text.contains("{%s}" % key):
			continue
		var number := value(id, key, tier, wild)
		if key == "hp":
			number *= 100.0
		elif key == "swing":
			number = (1.0 - number) * 100.0
		text = text.replace("{%s}" % key, str(roundi(absf(number))))
	var pays := PackedStringArray()
	for key: String in PAYS:
		if mod.has(key):
			pays.append("+%s%% %s" % [("%.1f" % paid(value(id, key, tier), wild)).trim_suffix(".0"), PAYS[key]])
	var numeral: String = NUMERALS[tier] if tier < NUMERALS.size() else " %d" % tier
	return PackedStringArray([str(mod["name"]) + numeral, text, ", ".join(pays)])


## The ones a farm run and a camp carry: those that change the bodies and not the clock.
static func farmable(mods: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in mods:
		if bool(MODS[id].get("farm", false)):
			out.append(id)
	return out


## What a tile's modifiers add up to on one dial, for the keys that add, under Wild Tiles or not.
static func total(mods: Array, key: String, wild := false) -> float:
	var sum := 0.0
	for id: String in mods:
		if MODS[id].has(key):
			sum += _bite(id, key, wild)
	return sum


## What they multiply one of the player's numbers by, for the keys that are factors.
static func factor(mods: Array, key: String, wild := false) -> float:
	var product := 1.0
	for id: String in mods:
		if MODS[id].has(key):
			product *= _bite(id, key, wild)
	return product

