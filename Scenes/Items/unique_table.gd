class_name UniqueTable
extends RefCounted
## The unique items: each one's row, its ranked dials and card text, and the uniques' own drop roll,
## made beside the gear's and never out of `ItemRarity.roll`. A unique is hand-written: every copy
## carries its row's modifiers, and only their values roll. It is meant to lose to a crafted epic on
## numbers and be worn for its `effect`, which `Encounter` and `Inventory` read.

const ROOT := "res://Assets/Gear/Unique/"
## The icons `tools/ui_kit.py` replaced (`UNIQUE_OLD`), shown under `Settings.show_old_icons()`.
const OLD_ROOT := ROOT + "Old/"

## Lifetime kills before any unique can fall. After that it is chance alone, but for the first.
const FIRST_UNIQUE_KILLS := 100
## The first, which a player whose collection log is still empty is promised in the kills after those
## (`Encounter.PROMISED`'s `UNIQUE`; the user's, 2026-10-10).
const FIRST_UNIQUE := "squires_blade"

## How often a body carries one, by its tier, before its size, the drop rate and item rarity
## (`chance_for`).
const TIER_CHANCE := {
	EnemyRoster.Tier.COMMON: 0.0005,
	EnemyRoster.Tier.ELITE: 0.01,
	EnemyRoster.Tier.BOSS: 0.10,
}

## What every unique in the collection log adds to the player's damage, in percent, worn or not
## (`Inventory.collection_bonus`).
const COLLECTION_DAMAGE := 1

## The most modifiers a row may carry, which a test holds: a unique is not an elite with a rule on top.
const MOST_MODS := 3

## id -> its row, in the order the collection log draws them. A save holds the id.
##   name         what it is called.
##   base         the `LootTable.ITEMS` piece it is: its slot, base stats and level scaling.
##   mods         the `ModifierTable.MODS` ids it always carries, in this order, `MOST_MODS` at most. A
##                PERCENT only where the base has the stat; never a PERCENT and a GLOBAL on one stat.
##   effect       what `Encounter` and `Inventory` read, "" for none. "home" comes with `home`, the
##                ground its damage counts on, and reaches the fight as "home:<env>" (`effect_of`).
##   effect_text  the card's sentence, a `ranks` dial written as `{dial}`; or four sentences, one a
##                rank, where rank I reads differently ("a second" against "2 seconds").
##   ranks        dial -> [I, II, III, IV], read through `dial` so a card and its rule are one
##                figure. Only a unique an achievement unlocks has them: a starter's rule is fixed.
##   peak         the line it gains at rank IV (`PEAK`).
##   hint         its card's one line while it is locked: what it does in words, never a number (the
##                user's, 2026-10-07).
##   lair         the boss whose lair alone drops it (`Encounter.for_lair`), every time and nothing else:
##                never in a body's pool, never locked, never ranked (the user's, 2026-10-29).
const UNIQUES := {
	# --- The starters (`Achievements.STARTERS`, with Snowball and the Magpie's Band below): in the pool
	# from the first unique on, one a socket, and unranked.
	"squires_blade": {
		"name": "Squire's Blade", "base": "Wooden Sword",
		"mods": ["increased_damage", "increased_attack_speed"],
		"effect": "squire",
		"effect_text": "Every blow deals 3 more damage.",
	},
	# The one unique with no rule (the user's stat stick).
	"wayfarers_torch": {
		"name": "Stat Stick", "base": "Wooden Torch",
		"mods": ["added_strength", "added_dexterity", "added_intelligence"],
		"effect": "",
		"effect_text": "",
	},
	"novices_cap": {
		"name": "Novice's Primer", "base": "Tattered Book of Magic",
		"mods": ["added_intelligence", "added_experience"],
		"effect": "novice",
		"effect_text": "Double experience while you are under level 20.",
	},
	"couriers_boots": {
		"name": "Courier's Boots", "base": "Leather Boots",
		"mods": ["increased_move_speed", "added_spawn_speed", "added_dodge"],
		"effect": "courier",
		"effect_text": "+30% Spawn Speed.",
	},
	"beginners_luck": {
		"name": "Beginner's Luck", "base": "Jade Ring",
		"mods": ["added_crit_damage", "added_damage"],
		"effect": "beginners_luck",
		"effect_text": "Your crit chance is 25%.",
	},
	"worry_stone": {
		"name": "Worry Stone", "base": "Emerald Amulet",
		"mods": ["added_damage", "added_time_on_hit"],
		"effect": "worry_stone",
		"effect_text": "Once a fight, running out of time gives back 5 seconds.",
	},
	"metronome": {
		"name": "Metronome", "base": "Wooden Sword",
		"hint": "Your weapon's swings hit much harder, but your clicks deal nothing.",
		"mods": ["increased_attack_speed", "increased_damage", "added_damage"],
		"effect": "metronome",
		"effect_text": "Your weapon's own swings deal {times} times damage. Your clicks deal none.",
		"ranks": {"times": [3, 3.5, 4, 5]},
		"peak": "A swing that kills starts the next swing at once.",
	},
	"headsman": {
		"name": "Headsman", "base": "Wooden Sword",
		"hint": "Kills an enemy outright once its health is low.",
		"mods": ["increased_damage", "increased_crit_damage", "added_crit_damage"],
		"effect": "headsman",
		"effect_text": "A blow that leaves an enemy under {share}% health kills it. Adds to Execute.",
		"ranks": {"share": [25, 30, 35, 45]},
		"peak": "An execution's leftover damage carries to the next enemy.",
	},
	"knucklebone_ring": {
		"name": "Knucklebone Ring", "base": "Jade Ring",
		"hint": "Clicking quickly in a row builds up extra click damage.",
		"mods": ["added_damage", "added_crit"],
		"effect": "knucklebone",
		"effect_text": "Each click within a second of the last adds {step}% to your clicks, up to {most}%.",
		"ranks": {"step": [2, 3, 4, 5], "most": [50, 100, 150, 250]},
		"peak": "At the full bonus, your weapon's swings get it too.",
	},
	"the_tithe": {
		"name": "The Tithe", "base": "Gold Ring",
		"hint": "Enemies drop no ordinary gear, but far more gold.",
		"mods": ["added_gold_find", "global_increased_damage"],
		"effect": "tithe",
		"effect_text": "Enemies drop no ordinary gear. They drop {times}x more gold.",
		"ranks": {"times": [3, 5, 8, 15]},
		"peak": "Elites and bosses still drop ordinary gear.",
	},
	"hourglass_amulet": {
		"name": "Hourglass Amulet", "base": "Ruby Amulet",
		"hint": "Kills put time back on the clock.",
		"mods": ["global_increased_attack_speed", "added_crit"],
		"effect": "hourglass",
		"effect_text": ["Each kill but a boss puts a second back on the clock, never past its start.",
				"Each kill but a boss puts {seconds} seconds back on the clock, never past its start.",
				"Each kill but a boss puts {seconds} seconds back on the clock, never past its start.",
				"Each kill but a boss puts {seconds} seconds back on the clock, never past its start."],
		"ranks": {"seconds": [1, 1.5, 2, 3]},
		"peak": "A boss kill puts 5 seconds back, never past the clock's start.",
	},
	# The home pieces: each is found anywhere, and its damage counts on its own ground alone.
	"meadowstriders": {
		"name": "Meadowstriders", "base": "Leather Boots",
		"hint": "Deals more damage in grassland.",
		"mods": ["increased_move_speed", "added_drop_rate"],
		"effect": "home", "home": "grass",
		"effect_text": "Deals {times} times the damage in grassland.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Fights in grassland give double experience.",
	},
	"hunters_lantern": {
		"name": "Hunter's Lantern", "base": "Wooden Torch",
		"hint": "Deals more damage in forest.",
		"mods": ["added_crit_damage", "added_crit"],
		"effect": "home", "home": "forest",
		"effect_text": "Deals {times} times the damage in forest.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Elites in forest always drop an item.",
	},
	"sunscorched_cowl": {
		"name": "Sunscorched Sandals", "base": "Leather Boots",
		"hint": "Deals more damage in desert.",
		"mods": ["added_crit", "increased_dodge"],
		"effect": "home", "home": "desert",
		"effect_text": "Deals {times} times the damage in desert.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Enemies in desert drop twice as much gold.",
	},
	"rimeplate": {
		"name": "Rimetreads", "base": "Iron Greaves",
		"hint": "Deals more damage on ice.",
		"mods": ["added_damage", "increased_armor"],
		"effect": "home", "home": "ice",
		"effect_text": "Deals {times} times the damage on ice.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "The clock on ice runs at half speed.",
	},
	"stonebreaker": {
		"name": "Stonebreaker", "base": "Wooden Sword",
		"hint": "Deals more damage in mountains.",
		"mods": ["added_damage", "increased_crit_damage"],
		"effect": "home", "home": "mountains",
		"effect_text": "Deals {times} times the damage in mountains.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		# Elites, not bosses, since 2026-10-29: a boss now always drops its own lair's unique.
		"peak": "Elites in mountains roll their unique chance twice.",
	},
	"gravediggers_charm": {
		"name": "Gravedigger's Charm", "base": "Ruby Amulet",
		"hint": "Deals more damage in the barrens.",
		"mods": ["global_increased_damage", "added_crit_damage"],
		"effect": "home", "home": "dirt",
		"effect_text": "Deals {times} times the damage in the barrens.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Orbs drop twice as often in the barrens.",
	},
	# --- Trade-offs ---
	"berserkers_band": {
		"name": "Berserker's Band", "base": "Iron Band",
		"hint": "Your clicks hit much harder, but your weapon never swings on its own.",
		"mods": ["added_damage", "added_crit_damage"],
		"effect": "berserk",
		"effect_text": "Your clicks deal {times} times damage. Your weapon never swings on its own.",
		"ranks": {"times": [3, 3.5, 4, 5]},
		"peak": "Every tenth click strikes twice.",
	},
	"glass_edge": {
		"name": "Glass Edge", "base": "Wooden Sword",
		"hint": "Deals more damage, but the clock runs faster.",
		"mods": ["increased_damage", "increased_crit"],
		"effect": "glass_edge",
		"effect_text": "Deals {times} times the damage against the clock, which runs a third faster.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Its damage works in farm runs too.",
	},
	"gamblers_die": {
		"name": "Gambler's Die", "base": "Emerald Amulet",
		"hint": "Every blow deals a random amount, from almost nothing to far more.",
		"mods": ["added_crit", "added_drop_rate"],
		"effect": "gamble",
		"effect_text": "Every blow deals anywhere from almost nothing to {top} times its worth.",
		"ranks": {"top": [3, 3.5, 4, 5]},
		"peak": "Your first blow against every enemy rolls twice and keeps the better.",
	},
	"ascetics_cord": {
		"name": "Ascetic's Cord", "base": "Ruby Amulet",
		"hint": "More damage for every empty gear slot.",
		"mods": ["global_increased_damage"],
		"effect": "ascetic",
		"effect_text": "{more}% more damage for every empty slot.",
		"ranks": {"more": [15, 20, 25, 35]},
		"peak": "Each empty slot also gives 5% dodge.",
	},
	# --- The clock ---
	"last_gasp": {
		"name": "Last Gasp", "base": "Bone Parrier",
		"hint": "Deals much more damage when the clock is nearly out.",
		"mods": ["added_crit", "added_swing_damage"],
		"effect": "last_gasp",
		"effect_text": "Triple damage while {seconds} seconds or fewer remain.",
		"ranks": {"seconds": [5, 6, 8, 10]},
		"peak": "In the last seconds, enemies' blows take nothing from the clock.",
	},
	# --- Crits and the lineup ---
	"duelists_buckler": {
		"name": "Duelist's Buckler", "base": "Wooden Shield",
		"hint": "Your first blow against each enemy is a crit.",
		"mods": ["added_crit_damage", "increased_block"],
		"effect": "opening_strike",
		"effect_text": ["Your first blow against every enemy is a crit.",
				"Your first {blows} blows against every enemy are crits.",
				"Your first {blows} blows against every enemy are crits.",
				"Your first {blows} blows against every enemy are crits."],
		"ranks": {"blows": [1, 2, 3, 4]},
		"peak": "The opening blows against an elite or boss deal double critical damage.",
	},
	"overflowing_chalice": {
		"name": "Overflowing Chalice", "base": "Wooden Torch",
		"hint": "Crit chance past the cap becomes crit damage.",
		"mods": ["added_crit", "added_crit_damage"],
		"effect": "overcrit",
		"effect_text": "Each point of critical chance past the most you can have becomes {times} points of critical damage.",
		"ranks": {"times": [2, 3, 4, 6]},
		"peak": "One crit in ten strikes twice.",
	},
	# One on each doll builds twice as fast (the user's ruling, 2026-09-24).
	"serpents_eye": {
		"name": "Serpent's Eye", "base": "Emerald Amulet",
		"hint": "Each blow that does not crit raises your crit chance until one does.",
		"mods": ["added_crit_damage", "global_increased_attack_speed"],
		"effect": "serpent",
		"effect_text": "Every blow that does not crit adds {step}% to your crit chance until one does.",
		"ranks": {"step": [5, 7, 10, 15]},
		"peak": "A crit keeps half the chance built up instead of losing it all.",
	},
	# The overkill carried on, not a share of the next body's health (the user's, 2026-09-29).
	"dominoes": {
		"name": "Dominoes", "base": "Leather Boots",
		"hint": "Damage left over from a one-blow kill carries into the next enemy.",
		"mods": ["added_damage", "increased_move_speed"],
		"effect": "domino",
		"effect_text": "An enemy felled in one blow carries {share}% of the damage left over into the next, "
				+ "and on through any it fells. Never into an elite or a boss.",
		"ranks": {"share": [20, 30, 40, 50]},
		"peak": "The carry-over reaches elites and bosses too, at half.",
	},
	"snowball": {
		"name": "Snowball", "base": "Bone Parrier",
		"mods": ["added_swing_damage", "added_damage"],
		"effect": "momentum",
		"effect_text": "2% more damage for every kill this fight, up to double.",
	},
	"packmule": {
		"name": "Packmule's Harness", "base": "Belt Pouch",
		"hint": "More damage for every item in your bag.",
		"mods": ["increased_bag_slots", "added_drop_rate"],
		"effect": "packmule",
		"effect_text": "{more}% more damage for every item in your bag.",
		"ranks": {"more": [1, 1.5, 2, 3]},
		"peak": "Your bag holds 20 more items.",
	},
	# --- Defence given a second job, on top of keeping blows off the clock ---
	"bulwark": {
		"name": "Bulwark", "base": "Wooden Shield",
		"hint": "A blow you block entirely is answered with a swing of your own.",
		"mods": ["increased_block", "added_block"],
		"effect": "riposte",
		"effect_text": "A blow your block stops entirely is answered at once with a swing of your own, at {share}% damage.",
		"ranks": {"share": [100, 150, 200, 300]},
		"peak": "The answering swing is always a crit.",
	},
	"heartwood_plate": {
		"name": "Heartwood Shield", "base": "Wooden Shield",
		"hint": "Your armour adds time to the clock.",
		"mods": ["increased_armor", "added_armor"],
		"effect": "heartwood",
		"effect_text": "Every fifty armour you have is a second more on the clock, up to {most}.",
		"ranks": {"most": [10, 15, 20, 25]},
		"peak": "The first blow of every enemy is blocked entirely.",
	},
	"spiked_helm": {
		"name": "Spiked Shield", "base": "Wooden Shield",
		"hint": "Part of your armour is added to your damage.",
		"mods": ["increased_armor", "added_armor"],
		"effect": "spikes",
		"effect_text": "{share}% of your armour is added to your damage.",
		"ranks": {"share": [1, 2, 4, 10]},
		"peak": "A blow you dodge or block sends a tenth of your armour back as damage.",
	},
	# --- Loot ---
	"magpies_band": {
		"name": "Magpie's Band", "base": "Opal Ring",
		"mods": ["added_drop_rate", "added_gold_find"],
		"effect": "magpie",
		"effect_text": "One gold drop in twenty is an item instead.",
	},
	"lucky_wound": {
		"name": "Lucky Wound", "base": "Wooden Torch",
		"hint": "An enemy killed by a crit rolls its drop more than once.",
		"mods": ["added_crit", "added_drop_rate"],
		"effect": "lucky_wound",
		"effect_text": "An enemy killed by a crit rolls its drop {rolls} times and keeps the best.",
		"ranks": {"rolls": [2, 3, 4, 5]},
		"peak": "A crit kill rolls its unique chance twice as well.",
	},
	"rag_and_bone_sack": {
		"name": "Rag and Bone Sack", "base": "Belt Pouch",
		"hint": "Gear you discard pays some gold.",
		"mods": ["added_gold_find", "increased_bag_slots"],
		"effect": "salvage",
		"effect_text": "Gear you discard pays {share}% of what a trader would give.",
		"ranks": {"share": [20, 30, 40, 50]},
		"peak": "One item in twenty discarded leaves an orb.",
	},
	# --- The attributes, made worth building for: every point is counted over both dolls
	# (`Inventory.attributes`), and the Pendant, the Brand and the Echo change what every other one reads.
	"ogres_knuckle": {
		"name": "Ogre's Knuckle", "base": "Iron Band",
		"hint": "Part of your strength is added to your damage.",
		"mods": ["added_strength", "added_damage"],
		"effect": "ogre",
		"effect_text": "{share}% of your strength is added to your damage.",
		"ranks": {"share": [10, 20, 33, 50]},
		"peak": "Every hundred strength is 1% Execute, up to 25%.",
	},
	"fencers_signet": {
		"name": "Fencer's Signet", "base": "Jade Ring",
		"hint": "Dexterity gives Time on Hit.",
		"mods": ["added_dexterity", "added_time_on_hit"],
		"effect": "fencer",
		"effect_text": "Every {dexterity} dexterity is a tenth of a second of Time on Hit.",
		"ranks": {"dexterity": [10, 6, 4, 2]},
		"peak": "Your dexterity is added to your dodge.",
	},
	"scholars_circlet": {
		"name": "Scholar's Grimoire", "base": "Tattered Book of Magic",
		"hint": "Intelligence gives damage instead of experience.",
		"mods": ["added_intelligence", "increased_intelligence"],
		"effect": "scholar",
		"effect_text": "Your intelligence gives damage instead of experience, at {times} times the rate.",
		"ranks": {"times": [5, 6, 8, 10]},
		"peak": "Every ten intelligence is 1% critical damage.",
	},
	"sages_abacus": {
		"name": "Sage's Abacus", "base": "Gold Amulet",
		"hint": "Intelligence makes your skills stronger.",
		"mods": ["added_intelligence", "added_crit"],
		"effect": "abacus",
		"effect_text": "Your skills are 1% stronger for every {intelligence} intelligence.",
		"ranks": {"intelligence": [5, 4, 3, 2]},
		"peak": "Every node holding a point counts one rank higher.",
	},
	"crown_of_accord": {
		"name": "Pendant of Accord", "base": "Gold Amulet",
		"hint": "While your three attributes are nearly even, each counts many times over.",
		"mods": ["added_strength", "added_dexterity", "added_intelligence"],
		"effect": "accord",
		"effect_text": "While your three attributes are within a tenth of each other, each counts {times} times over.",
		"ranks": {"times": [5, 6, 8, 10]},
		"peak": "Your attributes may differ by a fifth instead of a tenth.",
	},
	# The lower two brought up to the highest, and past it with rank (the user's, 2026-09-29).
	"zealots_brand": {
		"name": "Zealot's Brand", "base": "Ruby Amulet",
		"hint": "Your two lower attributes count as much as your highest.",
		"mods": ["global_increased_damage", "added_crit_damage"],
		"effect": "zealot",
		"effect_text": ["Your two lower attributes count as much as your highest.",
				"Your two lower attributes count {times} times your highest.",
				"Your two lower attributes count {times} times your highest.",
				"Your two lower attributes count {times} times your highest."],
		"ranks": {"times": [1, 2, 3, 4]},
		"peak": "What each attribute gives counts a quarter more.",
	},
	"patchwork_coat": {
		"name": "Patchwork Satchel", "base": "Belt Pouch",
		"hint": "More damage for every attribute modifier you wear.",
		"mods": ["added_strength", "added_dexterity", "added_intelligence"],
		"effect": "patchwork",
		"effect_text": "{more}% more damage for every attribute modifier you wear.",
		"ranks": {"more": [2, 4, 6, 8]},
		"peak": "You may wear any item, whatever attribute it needs.",
	},
	"purists_seal": {
		"name": "Purist's Seal", "base": "Pearl Ring",
		"hint": "More damage for every item you wear without an attribute modifier.",
		"mods": ["added_damage", "global_increased_damage"],
		"effect": "purist",
		"effect_text": "{more}% more damage for every item you wear without an attribute modifier.",
		"ranks": {"more": [10, 15, 20, 30]},
		"peak": "The modifiers on items without an attribute modifier count a quarter higher.",
	},
	"brawlers_wraps": {
		"name": "Brawler's Wraps", "base": "Opal Ring",
		"hint": "Strength adds to your clicks, and dexterity to your weapon's swings.",
		"mods": ["added_strength", "added_dexterity"],
		"effect": "brawler",
		"effect_text": "{more}% more damage for every point of strength on your clicks, "
				+ "and of dexterity on your weapon's swings.",
		"ranks": {"more": [1, 1.5, 2, 3]},
		"peak": "Strength and dexterity each count on both clicks and swings.",
	},
	"butchers_cleaver": {
		"name": "Butcher's Cleaver", "base": "Wooden Sword",
		"hint": "Strength gives Bleed.",
		"mods": ["added_strength", "increased_damage"],
		"effect": "butcher",
		"effect_text": "Every {strength} strength is 1% Bleed.",
		"ranks": {"strength": [20, 15, 12, 10]},
		"peak": "An enemy that dies bleeding passes its wound to the next.",
	},
	"quickdraw_boots": {
		"name": "Quickdraw Boots", "base": "Leather Boots",
		"hint": "Dexterity gives Spawn Speed.",
		"mods": ["added_dexterity", "increased_move_speed"],
		"effect": "quickdraw",
		"effect_text": "Every point of dexterity is {times} Spawn Speed.",
		"ranks": {"times": [1, 1.5, 2, 2]},
		"peak": "Spawn Speed past 100% becomes attack speed.",
	},
	"heirlooms_echo": {
		"name": "Heirloom's Echo", "base": "Emerald Amulet",
		"hint": "The attributes on your heirlooms count for more.",
		"mods": ["added_intelligence", "added_crit"],
		"effect": "echo",
		"effect_text": "The attributes on your heirlooms' doll count {times} times.",
		"ranks": {"times": [2, 2.5, 3, 4]},
		"peak": "Every heirloom counts as one plus higher.",
	},
	# The two that hurry a veteran through land already known (2026-09-29, the user's). No rank IV
	# line yet: the user named the four numbers and nothing past them.
	"nightwalkers": {
		"name": "Nightwalkers", "base": "Leather Boots",
		"hint": "Chart tiles deep into the dark, fighting for each one on the way.",
		"mods": ["increased_move_speed", "added_dodge"],
		"effect": "nightwalker",
		"effect_text": "You can chart a tile up to {tiles} steps into the dark, "
				+ "fighting for every tile on the way, one after another.",
		"ranks": {"tiles": [5, 10, 20, 40]},
	},
	"dreadmask": {
		"name": "Book of Dread", "base": "Tattered Book of Magic",
		"hint": "Fights have fewer common enemies, and fewer still past each ice wall.",
		"mods": ["added_intelligence", "added_strength"],
		"effect": "dread",
		"effect_text": "Fights on the land have {fewer} fewer common enemies, one fewer for every ice wall inside the tile.",
		"ranks": {"fewer": [2, 4, 6, 10]},
	},
	# --- The lairs' (the user's picks, 2026-10-29): one a boss, its only drop, each a rule nothing else has.
	"banner_of_challenge": {
		"name": "Banner of Challenge", "base": "Wooden Shield", "lair": "Huge Knight",
		"mods": ["increased_block", "added_strength"],
		"effect": "challenge",
		"effect_text": "Every common enemy comes on as an elite, and drops as one.",
	},
	"three_headed_torc": {
		"name": "Three-Headed Torc", "base": "Gold Amulet", "lair": "Cerberus",
		"mods": ["added_time_on_hit", "added_damage"],
		"effect": "torc",
		"effect_text": "Every blow is three bites, each a third of its damage. "
				+ "Each bite triggers on-attack effects as if it were full damage.",
	},
	# A club's base and not a two-hander: bleed is the mace's, and there is no axe to build one on.
	"labrys": {
		"name": "Labrys", "base": "Wooden Club", "lair": "Minotaur",
		"mods": ["increased_bleed", "added_bleed", "increased_attack_speed"],
		"effect": "labrys",
		"effect_text": "Every wound bleeds, and the wounds add up.",
	},
	"giants_leafwrap": {
		"name": "Giant's Leafwrap", "base": "Belt Pouch", "lair": "Cyclops",
		"mods": ["added_strength", "added_dexterity"],
		"effect": "leafwrap",
		"effect_text": "You meet every attribute requirement.",
	},
	"hoardheart": {
		"name": "Hoardheart", "base": "Gold Ring", "lair": "Dragon",
		"mods": ["added_gold_find", "added_damage"],
		"effect": "hoard",
		"effect_text": "+10% damage for every digit of the gold you hold.",
	},
	"masons_chisel": {
		"name": "Mason's Chisel", "base": "Wooden Torch", "lair": "Frozen Golem",
		"mods": ["added_crit_damage", "added_intelligence"],
		"effect": "chisel",
		"effect_text": "Triple damage against the ice wall.",
	},
}

## The rank at which a unique is all it will be.
const PEAK := 4

## id -> the player's rank of it (1..PEAK), which the cards write their numbers at. The main scene
## sets it as the save loads and whenever an achievement climbs. Empty writes rank I: every test and
## screenshot that does not set it, and one that does puts it back.
static var ranks := {}

static var _icons := {}


static func ids() -> Array:
	return UNIQUES.keys()


## What the fight is told a worn unique does: its effect id, with a home piece's ground on the end.
static func effect_of(id: String) -> String:
	var row: Dictionary = UNIQUES.get(id, {})
	var effect := str(row.get("effect", ""))
	return "home:%s" % row["home"] if effect == "home" else effect


## The home piece whose damage counts on `env`, or "".
static func home_piece(env: String) -> String:
	for id: String in UNIQUES:
		if str(UNIQUES[id].get("home", "")) == env:
			return id
	return ""


## Whether `id` is a lair's, dropped by its boss alone.
static func is_lair(id: String) -> bool:
	return UNIQUES.get(id, {}).has("lair")


## The unique `boss`'s lair drops, or "".
static func lair_unique(boss: String) -> String:
	for id: String in UNIQUES:
		if str(UNIQUES[id].get("lair", "")) == boss:
			return id
	return ""


## Whether `id` grows with its achievement's rank.
static func is_ranked(id: String) -> bool:
	return UNIQUES.get(id, {}).has("ranks")


## One of a ranked unique's numbers at `rank` (clamped to I..PEAK), as its row writes it -- a percent
## is 25, not 0.25, so the card and the rule read the one figure and the rule does the dividing.
static func dial(id: String, key: String, rank := 1) -> float:
	var ladder: Array = UNIQUES[id]["ranks"][key]
	return float(ladder[clampi(rank, 1, ladder.size()) - 1])


## The rank a card writes `id` at: the player's (`ranks`), else I.
static func shown_rank(id: String) -> int:
	return int(ranks.get(id, 1))


## What a locked unique's card says of it (`CollectionPage.write_hint`); "" for a starter.
static func hint(id: String) -> String:
	return str(UNIQUES[id].get("hint", ""))


## The line it gains at rank IV, whatever rank it is asked at; "" for an unranked one. Hiding it until
## it is reached is the card's (`Item.peak_text`).
static func peak_text(id: String) -> String:
	return str(UNIQUES[id].get("peak", ""))


## What a card says the piece does, with its numbers at `rank` -- or, at 0, every rank's at once,
## "5/4/3/2" (the collection log under detailed descriptions). Four sentences are read at IV then,
## since rank I's may be worded for its one ("a second").
static func effect_text(id: String, rank := 1) -> String:
	var row: Dictionary = UNIQUES[id]
	var said: Variant = row["effect_text"]
	var text := str(said[clampi(rank if rank > 0 else PEAK, 1, PEAK) - 1]) if said is Array else str(said)
	var numbers := {}
	for key: String in row.get("ranks", {}):
		numbers[key] = _written(dial(id, key, rank)) if rank > 0 else "/".join(
				range(1, PEAK + 1).map(func(at: int) -> String: return _written(dial(id, key, at))))
	return text.format(numbers)


## A dial as a card writes it: a whole number without a point ("3", not "3.0"), else as it is ("2.5").
static func _written(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else String.num(value)


## Its own picture (`tools/ui_kit.py`'s `UNIQUE_GEAR`), or its base piece's until one has been cut, so
## a row can be written before its art; under `Settings.show_old_icons()` the one it had before.
static func icon(id: String) -> Texture2D:
	var path := ROOT + id + ".png"
	if Settings.show_old_icons() and ResourceLoader.exists(OLD_ROOT + id + ".png"):
		path = OLD_ROOT + id + ".png"
	if not _icons.has(path):
		_icons[path] = load(path) if ResourceLoader.exists(path) else LootTable.icon(UNIQUES[id]["base"])
	return _icons[path]


## The uniques a body can be carrying: every one of `unlocked` (`Achievements.unlocked`) this build
## has, on any ground, but a lair's.
static func pool_for(unlocked: Array) -> Array:
	return unlocked.filter(func(id: String) -> bool: return UNIQUES.has(id) and not is_lair(id))


## How often this enemy is carrying one: `LootTable.chance_for`'s shape on this file's own tier line,
## lifted by the drop rate and then by item rarity at unique's `ItemRarity.RARITY_STEP`.
static func chance_for(enemy_name: String, drop_rate := 0.0, item_rarity := 0.0) -> float:
	var tier: float = TIER_CHANCE[EnemyRoster.tier_of(enemy_name)]
	var size: float = LootTable.SIZE_CHANCE[EnemyRoster.size_of(enemy_name)]
	var rarity := 1.0 + maxf(item_rarity, 0.0) / 100.0 \
			* int(ItemRarity.RARITY_STEP[ItemRarity.Rarity.UNIQUE])
	return minf(tier * size * (1.0 + maxf(drop_rate, 0.0) / 100.0) * rarity, 1.0)


## One kill's unique, or null. The chance is drawn first and alone, then one of the pool evenly, at a
## level rolled under the ceiling any drop's is (`LootTable.drop_level`). `guaranteed` skips the
## chance: the chest's half that holds a unique (`Encounter.MIMIC_UNIQUE`) and nothing else.
static func roll(enemy_name: String, unlocked: Array, rng: RandomNumberGenerator, tile_level := 1,
		drop_rate := 0.0, guaranteed := false, item_rarity := 0.0) -> Item:
	if not guaranteed and rng.randf() >= chance_for(enemy_name, drop_rate, item_rarity):
		return null
	var pool := pool_for(unlocked)
	if pool.is_empty():
		return null
	var id: String = pool[rng.randi_range(0, pool.size() - 1)]
	return Item.rolled_unique(id, rng, LootTable.drop_level(EnemyRoster.tier_of(enemy_name), tile_level,
			ItemRarity.Rarity.UNIQUE, rng))
