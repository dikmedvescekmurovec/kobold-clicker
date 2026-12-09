class_name WallUnlocks
extends RefCounted
## What breaking each ice wall opens for good (the user's ladder, 2026-10-09). Every unlock is read
## off the deepest wall ever broken, in any world (`Inventory.walls_ever`), so a transcension takes
## none back. Walls 1 and 2 are the orbs', two each (`OrbTable.unlocked`), and are not in `WALL`;
## every wall is also an hour more of camp (`camp_hours`), and every one past the last in `WALL` doubles the
## damage for good (`damage_times`).

const GOLLUX := "gollux"
const RUNES := "runes"
const DISTANT := "distant"
const FILTER := "filter"
const LOADOUTS := "loadouts"
const ABILITIES := "abilities"
const AUTOFILL := "autofill"

## The wall that opens each.
const WALL := {GOLLUX: 3, RUNES: 3, DISTANT: 4, LOADOUTS: 5, FILTER: 6, ABILITIES: 7, AUTOFILL: 7}
## The first wall that adds a branch to the skill tree's root; every wall from it adds one (none short of
## it since 2026-12-09, the user's: the 3rd's and the 5th's went).
const BRANCH_FROM := 8

## How each is written on the wall's panel: its name, its mark (`Scenes/UI/` 14 px marks or a 32 px
## picture, drawn at 16), and the line its tooltip reads.
const SHOWN := {
	GOLLUX: {"name": "Gollux", "icon": "res://Assets/UI/ui_icon_skull.png",
			"tip": "His cave appears in every world"},
	RUNES: {"name": "Runes", "icon": "res://Assets/UI/ui_icon_crystal_brown.png",
			"tip": "Dropped in Gollux's cave, they give a charted tile modifiers"},
	DISTANT: {"name": "Distant charting", "icon": "res://Assets/UI/ui_icon_flag.png",
			"tip": "Chart any tile you can see, fighting for every tile on the way"},
	LOADOUTS: {"name": "Loadouts", "icon": "res://Assets/UI/ui_icon_swap.png",
			"tip": "Three sets of gear for each doll, switched in one press"},
	FILTER: {"name": "Item filter", "icon": "res://Assets/UI/ui_icon_filter_brown.png",
			"tip": "Leave behind the loot you do not want"},
	ABILITIES: {"name": "Abilities", "icon": "res://Assets/UI/ui_icon_star.png",
			"tip": "Skill nodes that put a button in the fight"},
	AUTOFILL: {"name": "Auto-fill", "icon": "res://Assets/UI/ui_icon_tree.png",
			"tip": "Skill points go into the tree's nodes by themselves, nearest the root first"},
}
const BRANCH_ICON := "res://Assets/Skills/root.png"
## The hours a hero can hold a camp with no wall down, and what every wall adds (the user's,
## 2026-10-11): `camp_hours`, which the main scene hands `Camp.make`.
const CAMP_HOURS := 1
const CAMP_HOURS_A_WALL := 1
## A stand-in mark: no tent has been drawn.
const CAMP_ICON := "res://Assets/UI/ui_icon_scroll_brown.png"
## What every wall past the last in `WALL` multiplies the damage by, for good and compounding (the user's,
## 2026-12-09: "after wall rewards run out, just give the player a permanent x2 damage boost").
const PAST_LADDER_TIMES := 2
const DAMAGE_ICON := "res://Assets/UI/ui_icon_sword_brown.png"


static func has(walls: int, id: String) -> bool:
	return walls >= int(WALL[id])


static func camp_hours(walls: int) -> int:
	return CAMP_HOURS + CAMP_HOURS_A_WALL * maxi(0, walls)


## What `walls` broken multiply the damage by (`Inventory.stats()`): `PAST_LADDER_TIMES` a wall past the
## ladder's last.
static func damage_times(walls: int) -> float:
	return pow(PAST_LADDER_TIMES, maxi(0, walls - WALL.values().max()))


## How many branches hang off the skill tree's root with `walls` broken (`SkillTree.root_slots`).
static func root_branches(walls: int) -> int:
	return SkillTree.ROOT_CONNECTORS + maxi(0, walls - BRANCH_FROM + 1)


## What the `wall`th wall opens, in the order its panel lists it: {name, icon, tip} each. None for a
## wall short of the first, which a Ring of Walls' half wall can be.
static func of_wall(wall: int) -> Array:
	if wall < 1:
		return []
	var shown := []
	for orb: String in OrbTable.unlocked(wall).slice(OrbTable.unlocked(wall - 1).size()):
		shown.append({"name": orb, "icon": OrbTable.icon_path(orb), "tip": OrbTable.ORBS[orb]["does"]})
	for id: String in WALL:
		if WALL[id] == wall:
			shown.append(SHOWN[id])
	var more := root_branches(wall) - root_branches(wall - 1)
	if more > 0:
		shown.append({"name": "+%d skill branch%s" % [more, "es" if more > 1 else ""], "icon": BRANCH_ICON,
				"tip": "The skill tree's root takes %d more node%s" % [more, "s" if more > 1 else ""]})
	if damage_times(wall) > damage_times(wall - 1):
		shown.append({"name": "x%d damage" % PAST_LADDER_TIMES, "icon": DAMAGE_ICON,
				"tip": "Your damage is multiplied by %d, for good" % PAST_LADDER_TIMES})
	var hours := camp_hours(wall) - camp_hours(wall - 1)
	if hours > 0:
		shown.append({"name": "+%d camp hour%s" % [hours, "s" if hours > 1 else ""], "icon": CAMP_ICON,
				"tip": "A camp holds %d more hour%s" % [hours, "s" if hours > 1 else ""]})
	return shown
