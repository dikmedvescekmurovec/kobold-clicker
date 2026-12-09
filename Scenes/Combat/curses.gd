class_name Curses
extends RefCounted
## The curses a player may take into a new world: any whose skulls add up to no more than the player's
## `Inventory.skull_allowance` (Gollux's depths won), chosen on the black screen of a transcension
## (`TranscendPage`), each a handicap on the whole world for a bonus on the whole world.
## A table and nothing else -- `Inventory.curses` holds the ids, `Inventory.effects()` hands each to
## the fight as `"curse:<id>"` (`effect`), where it is one `if` like a worn unique's, and
## `Inventory.stats()` multiplies the damage by a row's `wall_times` for every wall down in the world.
##
## **A row's two sentences are written to be understood, not to fit:** the table that shows them
## (`TranscendPage`) wraps and scrolls. Say the whole rule, with the number and what it is against
## ("twice the health", "every 6 rings, not every 12"). A curse takes from one side of the game and pays on another, so none
## nets to nothing. `skulls` is how hard it is, and what it costs of the budget (`fits`).

const IRON_FOES := "iron_foes"
const SHORT_DAYS := "short_days"
const NO_REST := "no_rest"
const HUNGRY_MIMICS := "hungry_mimics"
const LEAN_PICKINGS := "lean_pickings"
const PAUPER := "pauper"
const WILD_TILES := "wild_tiles"
const THICK_FOG := "thick_fog"
const LONG_WINTER := "long_winter"
const HARD_LESSONS := "hard_lessons"
const PACIFIST_HANDS := "pacifist_hands"
const BERSERKERS_WORLD := "berserkers_world"
const GLASS_WORLD := "glass_world"
const RAW_FINDS := "raw_finds"
const HOMELAND := "homeland"
const GUCCI_HOBO := "gucci_hobo"
const RESTLESS := "restless"
const FORGOTTEN := "forgotten"
const RING_OF_WALLS := "ring_of_walls"
const LONE_HEIR := "lone_heir"
const NO_SECOND_CHANCES := "no_second_chances"

## What a fight is told beside `effect(HOMELAND)`: one entry a land that still leaves gear, as
## `"homeland:<env>"` (`Inventory.homeland`, chosen by the main scene as the world begins).
const HOME_PREFIX := "homeland:"

## **Every reward multiplies the finished figure** (the user's, 2026-12-09): never points added to a sum the
## gear already holds, so a curse is worth the same to a player with nothing and one with everything. What
## each multiplies is done where the figure is (`Encounter`, `Inventory`, `Camp`) and named in the row's text.
## `wall_times` is what every wall down in this world (`Inventory.walls_credited`) multiplies the damage by,
## compounding (`wall_times(taken, walls)`).
## **A figure a rule reads is written into its sentence from the rule's own constant** (`Encounter`'s,
## `TileMods`', `Camp`'s, `Inventory`'s, `MapBuilder`'s wall steps), never typed in a second time; the
## rows stay whole sentences, since the pages read `text` and `reward` as they stand.
const WINTER_WALL_TIMES := 1.25
const RING_WALL_TIMES := 1.25
## The Lone Heir's pay: how many pluses the heirloom made at the end of its world is made.
const LONE_HEIR_PLUS := 2
## What Forgotten's finds count for in the collection log, for good.
const FORGOTTEN_TIMES := 3
## A skull the player has and this world's curses did not spend is this much more damage, in percent; the
## skulls add, and the sum is one multiplier on the finished damage (the user's, 2026-12-09).
const SKULL_DAMAGE := 10.0
const CURSES := {
	IRON_FOES: {"name": "Iron Foes", "skulls": 1,
		"text": "Every enemy has %.0f%% more health." % (Encounter.IRON_HP * 100.0),
		"reward": "Enemies drop %.0f times the gold." % Encounter.IRON_GOLD},
	SHORT_DAYS: {"name": "Short Days", "skulls": 1,
		"text": "Every fight has %.0f seconds less on the clock." % Encounter.SHORT_DAYS,
		"reward": "Gear drops %.0f times as often." % Encounter.SHORT_DROPS},
	NO_REST: {"name": "No Rest", "skulls": 1,
		"text": "You cannot set up camp.",
		"reward": "Enemies give %.0f times the experience." % Encounter.REST_XP},
	HUNGRY_MIMICS: {"name": "Hungry Mimics", "skulls": 1,
		"text": "A mimic has three times the health.", "reward": "A beaten chest holds six items, not four."},
	LEAN_PICKINGS: {"name": "Lean Pickings", "skulls": 2,
		"text": "Gear drops half as often.",
		"reward": "One find in %.0f drops +1, one in %.0f +2, and one in %.0f +3."
				% [1.0 / Encounter.LEAN_PLUS[0], 1.0 / Encounter.LEAN_PLUS[1], 1.0 / Encounter.LEAN_PLUS[2]]},
	PAUPER: {"name": "Pauper", "skulls": 2,
		"text": "Enemies drop half as much gold.",
		"reward": "Enemies give %.0f times the experience." % Encounter.PAUPER_XP},
	WILD_TILES: {"name": "Wild Tiles", "skulls": 2,
		"text": "Tile modifiers are %.0f%% stronger." % ((TileMods.WILD_BITE - 1.0) * 100.0),
		"reward": "Every tile modifier pays %.0f times as much." % TileMods.WILD_REWARD},
	THICK_FOG: {"name": "Thick Fog", "skulls": 2,
		"text": "-2 Sight. You begin with a Broken Torch, which gives one back while held.",
		"reward": "Unique items drop %.0f times as often." % Encounter.FOG_UNIQUES},
	# A "less" on the finished experience (`Encounter.LESSONS_XP`); the pay is `Inventory.skill_worth`'s.
	HARD_LESSONS: {"name": "Hard Lessons", "skulls": 2,
		"text": "Enemies give %.0f%% less experience." % ((1.0 - Encounter.LESSONS_XP) * 100.0),
		"reward": "Every skill point is worth %.0f times as much." % Inventory.LESSONS_WORTH},
	# Three uniques' rules made a whole world's. **Each adds to its unique where both are had** (the
	# user's ruling, again 2026-12-09): the curse and the piece are two entries in the same sum.
	PACIFIST_HANDS: {"name": "Pacifist Hands", "skulls": 2, "not_with": [BERSERKERS_WORLD],
		"text": "Your clicks deal no damage, and your swings come %.1f more times a second."
				% Inventory.PACIFIST_SWINGS,
		"reward": "Your weapon's swings deal %.0f times the damage. A Metronome adds to it."
				% (1.0 + Encounter.PACIFIST_MORE)},
	BERSERKERS_WORLD: {"name": "Berserker's World", "skulls": 2, "not_with": [PACIFIST_HANDS],
		"text": "Your weapon never swings on its own, and you cannot set up camp.",
		"reward": "Clicks deal %.0f times the damage. A Berserker's Band adds to it."
				% (1.0 + Encounter.BERSERK_WORLD_MORE)},
	GLASS_WORLD: {"name": "Glass World", "skulls": 2,
		"text": "Every fight clock runs a third faster.",
		"reward": "%.0f times the damage in every fight that has a clock. The Glass Edge adds to it."
				% (1.0 + Encounter.GLASS_MORE)},
	RAW_FINDS: {"name": "Raw Finds", "skulls": 2,
		"text": "Every item drops as a common, with no modifiers. Uniques are untouched.",
		"reward": "Orbs drop %.0f times as often." % Encounter.RAW_ORBS},
	HOMELAND: {"name": "Homeland", "skulls": 2,
		"text": "Only two kinds of land leave gear: the kind you start on, and one other. Chests and the ice wall still pay.",
		"reward": ("On those two, gear drops %.0f times as often, with %.0f times the item rarity, and uniques"
				+ " %.0f times as often.") % [Encounter.HOME_DROPS, Encounter.HOME_RARITY, Encounter.HOME_UNIQUES]},
	# The user's, 2026-12-09, in the Specialist's place.
	GUCCI_HOBO: {"name": "Gucci Hobo", "skulls": 3,
		"text": ("Only unique items may be worn, heirlooms too, and they come off as the world begins. No gear"
				+ " drops but uniques and skill nodes."),
		"reward": "%.0f times the item rarity." % Encounter.GUCCI_RARITY},
	RESTLESS: {"name": "Restless", "skulls": 1,
		"text": "A camp is full %.0f times sooner." % (1.0 / Camp.RESTLESS_SHARE),
		"reward": "A camp pays %.0f times the gold and experience for every hour." % Camp.RESTLESS_PAY},
	FORGOTTEN: {"name": "Forgotten", "skulls": 2,
		"text": "The collection log adds no damage in this world.",
		"reward": "Every unique first found in this world counts %d times in the log, for good." % FORGOTTEN_TIMES},
	LONG_WINTER: {"name": "Long Winter", "skulls": 3,
		"text": "The ice wall has twice the health.",
		"reward": "Every ice wall broken in this world multiplies your damage by %.2f for the rest of it."
				% WINTER_WALL_TIMES,
		"wall_times": WINTER_WALL_TIMES},
	RING_OF_WALLS: {"name": "Ring of Walls", "skulls": 3,
		"text": "An ice wall stands every %d rings, not every %d."
				% [MapBuilder.RING_OF_WALLS_STEP, MapBuilder.WALL_STEP],
		"reward": "Every ice wall broken in this world multiplies your damage by %.2f for the rest of it."
				% RING_WALL_TIMES,
		"wall_times": RING_WALL_TIMES},
	LONE_HEIR: {"name": "Lone Heir", "skulls": 3,
		"text": "Only one heirloom may be worn. The rest come off as the world begins.",
		"reward": "The heirloom you make at the end of this world is made +%d." % LONE_HEIR_PLUS},
	NO_SECOND_CHANCES: {"name": "No Second Chances", "skulls": 3,
		"text": "Losing the fight for a tile ends the world at once, and a world lost that way leaves no heirloom.",
		"reward": ("Gear drops %.0f times as often with %.0f times the item rarity, and enemies give %.0f times"
				+ " the gold and experience.") % [Encounter.CHANCES_TIMES, Encounter.CHANCES_TIMES, Encounter.CHANCES_TIMES]},
}


## Whether `id` may be taken beside what is already `taken`: a row's `not_with` names the ones it
## cannot stand with (clicks that do nothing and a weapon that never swings is a world nobody can play).
static func allowed(id: String, taken: Array) -> bool:
	for other: String in CURSES[id].get("not_with", []):
		if other in taken:
			return false
	return true


## What `walls` walls down multiply the damage by under `taken`: each row's `wall_times` once a wall.
static func wall_times(taken: Array, walls: int) -> float:
	var times := 1.0
	for id: String in taken:
		times *= pow(float(CURSES[id].get("wall_times", 1.0)), walls)
	return times


static func skulls_of(taken: Array) -> int:
	var sum := 0
	for id: String in taken:
		sum += int(CURSES[id]["skulls"])
	return sum


## Whether `id` may be added to `taken` under `budget` skulls: it fits what is left, and stands with
## the rest (`allowed`).
static func fits(id: String, taken: Array, budget: int) -> bool:
	return skulls_of(taken) + int(CURSES[id]["skulls"]) <= budget and allowed(id, taken)


## What the fight is told for one, in `Encounter.effects`.
static func effect(id: String) -> String:
	return "curse:" + id


## The ids of `saved` this build still knows, in the table's order: names go on disk, and a retired
## one is dropped on load rather than guessed at.
static func known(saved: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in CURSES:
		if id in saved:
			out.append(id)
	return out
