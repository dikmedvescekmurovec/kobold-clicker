class_name Encounter
extends RefCounted
## The rules of one fight, no nodes: enemies come out one at a time (run in, stand to be hit, die)
## against one clock. `CombatScene` draws it; a test plays one with `hit()` and `advance(delta)`.
## The rules that span functions are the folder's CLAUDE.md; a comment here marks where one bites.

## Running in, not yet in reach. `start()` announces the first.
signal enemy_coming(index: int, enemy_name: String, hp: float)
## Arrived, and can be hit.
signal enemy_spawned(index: int, enemy_name: String, hp: float)
signal enemy_hit(hp_left: float)
## What the player's blow did (`automatic`: the weapon swung it); `enemy_hit` is what the enemy has left.
signal hit_landed(amount: float, crit: bool, automatic: bool)
## Before the body's loot is rolled; `kill_paid` after all of it has gone out.
signal enemy_died(index: int)
signal kill_paid(index: int)
signal loot_dropped(index: int, item: Item)
signal gold_dropped(index: int, amount: float)
signal orb_dropped(index: int, orb: String)
signal rune_dropped(index: int, rune: String)
signal xp_dropped(index: int, amount: int)
signal won()
signal lost()

const ENEMIES := 10
const ELITE_EVERY := 10
const SECONDS := 30.0

## A fight's shape, by what the world put on the tile (`PROFILES`, keyed by `MapBuilder.area_variant`).
const ORDINARY := {"enemies": ENEMIES, "seconds": SECONDS, "elite_every": ELITE_EVERY, "boss_last": false}
## No boss since 2026-10-29: the bosses left the towns for their lairs (the user's). Ten bodies, an elite at
## the fifth and an Enraged one last (`enraged`; the user's, 2026-12-11).
const SETTLEMENT := {"enemies": 10, "seconds": 60.0, "elite_every": 5, "boss_last": false, "enraged_last": true}
## An Enraged elite's loot over an elite's: purse and experience times it, every gear, unique, orb and node roll
## made that many times (the user's, 2026-12-11).
const ENRAGED := 2.0
## An Enraged elite's health over an elite's: this much more a wall inside its tile, so none inside the first wall,
## +20% past it, +40% past the second... (the user's, 2026-12-11).
const ENRAGED_HP := 0.2
## A chest's tile (`MapBuilder.has_chest`): the mimic alone.
const CHEST := {"enemies": 1, "seconds": SECONDS, "elite_every": 1, "boss_last": true}
const MIMIC := "Mimic"
## A boss's lair (`MapBuilder.boss_at`): the land's boss alone, whose own unique is all it leaves (`_pay_lair`).
const LAIR := {"enemies": 1, "seconds": 60.0, "elite_every": 1, "boss_last": true}
## A chest holds one unique and nothing else MIMIC_UNIQUE of the time, otherwise MIMIC_ROLLS certain pieces.
const MIMIC_UNIQUE := 0.5
const MIMIC_ROLLS := 4
## The most pieces one body leaves off its own chance. Without it a chance at
## `LootTable.chance_for`'s ceiling, which a boss reaches, would roll for ever.
const MOST_DROPS := 4
const WALL := {"enemies": 1, "seconds": 60.0, "elite_every": 1, "boss_last": true}
const WALL_NAME := "The Ice Wall"
## A lair's boss has this share of the next wall's health a life on average, the whole picked once a lair
## (the user's "approx 1/4 of the wall, with some random variation", 2026-11-08) and split by LAIR_SPLIT.
const LAIR_SHARE := Vector2(0.20, 0.30)
## Each life's share of the boss's whole health, first to last (the user's, 2026-12-08); sums to 1.
const LAIR_SPLIT := [0.2, 0.3, 0.5]
## The user's equations (2026-12-08; DESIGN.md, "Health off the walls"): wall k is wall k - 1 times its
## step, the first step WALL_GROWTH and each after it WALL_GROWTH_STEP more (16, 20, 24, 28...: the user's,
## 2026-12-09), and the first ring past it starts at that wall over WALL_BODIES.
const FIRST_WALL_HP := 34272.0
const WALL_GROWTH := 16.0
const WALL_GROWTH_STEP := 4.0
const WALL_BODIES := 28.0
## The dungeon: a block of fifteen floors that repeats for ever, Gollux on the last. Its clock is a depth's: whole
## again as each Gollux falls (`_kill`; the user's 30 s, 2026-12-16, one 60 s clock a descent until then).
const DUNGEON := {"enemies": 15, "seconds": 30.0, "elite_every": 5, "boss_last": true}
## Where its creatures live (`EnemyRoster`) and what is drawn behind them: no land on the map.
const DUNGEON_ENV := "cave"
## A floor's health over the one above it: nine times a depth, slower than the walls' sixteen (the
## user's, 2026-10-03).
const DUNGEON_GROWTH := 1.1578
## What the first Gollux's health is rounded to (`gollux_hp`).
const GOLLUX_ROUND := 500000.0
## The ice wall the first Gollux is, and whose first ring the cave's first floor is (`dungeon_base_hp`).
const GOLLUX_WALL := 2
## A floor's health by its tier, and nothing of the roster's sizes. Gollux is his depth's wall (`gollux_hp`).
const DUNGEON_TIER_HP := {
	EnemyRoster.Tier.COMMON: 1.0,
	EnemyRoster.Tier.ELITE: 2.0,
}
const PROFILES := {
	"plain": ORDINARY,
	"road": ORDINARY,
	"village": SETTLEMENT,
	"town": SETTLEMENT,
	"fortress": SETTLEMENT,
}
## An ordinary body's health beside the start: ten are a minute of steady clicking with nothing on.
const BASE_HP := 7
## What one column of depth multiplies it by from wall 1 up to wall 2; past that `column_growth`.
const HP_GROWTH := 1.18
## The same inside wall 1: column 11, the last before the wall, about 120 (the user's, 2026-12-11; 500 too hard).
const HOME_GROWTH := 1.295

## A purse is `(BASE_GOLD + GOLD_PER_STEP * steps) * GOLD_GROWTH ^ steps` (`gold_at_steps`). GOLD_GROWTH
## is set near `LootTable.LEVEL_GROWTH`, not HP_GROWTH: a purse keeps pace with the gear that kills for
## it. Every price in town is quoted off this curve (`TownPrices`), so moving it moves them all.
const BASE_GOLD := 1.0
const GOLD_PER_STEP := 1.0
const GOLD_GROWTH := 1.12

## Experience of an ordinary body per level of its tile. Linear in the banded `MapBuilder.item_level_of` on
## purpose: the bands widen, so an exponent per hex step would compound with the square of the level
## and soon pay a whole level a body. `PlayerLevel.xp_to_next` paces it.
const XP_PER_LEVEL := 1.0

## What a click does with nothing equipped: the floor under `damage`.
const BARE_DAMAGE := 1
## Seconds an enemy spends running in, before it can be hit.
const WALK_IN := 0.6

## Tile Weakness (`tile_ward`) and Monster Weakness (`less_health`) are points on an armour curve (the user's,
## 2026-12-15, "like armor in Warcraft"): `weakened`, so they never reach the whole and need no cap. A body's health
## is divided by 1 + points * K, so each point of Monster Weakness is K more damage, however many there are.
const WEAKNESS_K := 0.01
## Seconds a burn takes to burn out, written in its line's text (`ModifierTable.MODS`): change both together.
const BURN_SECONDS := 3.0
## Seconds a wound bleeds after the last blow that opened or kept it (the user's, 2026-12-10).
const BLEED_SECONDS := 1.0
## Seconds a death plays out, before the next enemy comes on.
const DEATH := 0.5

## The uniques' and capstones' numbers that no rank moves. A ranked one is the unique's own row
## (`UniqueTable`, read through `_dial`), so a card's sentence and the fight agree.
const GLASS_MORE := 2.0          ## the Glass World's; the Glass Edge's is its rank's
const GLASS_CLOCK := 4.0 / 3.0   ## how fast the Glass Edge spends the clock
const GAMBLE_LEAST := 0.01       ## the Gambler's Die's worst blow; its best is its rank's
const LAST_GASP_MORE := 2.0
const MOMENTUM_MORE := 0.02      ## per kill
const MOMENTUM_MOST := 1.0
const SECOND_WIND_SECONDS := 5.0 ## the Worry Stone's, given back once a fight as the clock runs out
const EXECUTE_SHARE := 0.2       ## of its health a blow must leave a body under, Execute; the Headsman's adds
const GIANT_SLAYER_TIMES := 2.0  ## a blow at an elite or a boss, Giant Slayer
## The capstones' numbers as the user set them (2026-12-15): Midas turns a gear find into MIDAS_TIMES its sale
## price one time in five; Undying gives back half the clock, then a quarter, and on, each time a coin toss.
const MIDAS_CHANCE := 0.2
const MIDAS_TIMES := 5.0
const UNDYING_CHANCE := 0.5
const UNDYING_SHARE := 0.5
## How many times as likely the Collector makes a unique the player has never found. A dial, my guess.
const COLLECTOR_FAVOUR := 3
const MAGPIE_CHANCE := 0.05
## The lines a unique gains at rank IV (`UniqueTable`'s `peak` says each in words).
const SERPENT_KEPT := 0.5        ## of the built chance a crit leaves, Serpent's Eye
const OGRE_EXECUTE_STRENGTH := 100.0  ## strength a percent of Execute, Ogre's Knuckle
const OGRE_EXECUTE_MOST := 25.0  ## and the most percent it comes to
const HOME_XP := 100.0           ## more experience on grass, Meadowstriders
const HOME_PURSE := 2.0          ## what a desert purse is multiplied by, Sunscorched Sandals
const HOME_CLOCK := 0.5          ## how fast the clock runs on ice, Rimetreads
const HOME_ORBS := 2.0           ## what the orb chance on dirt is multiplied by, Gravedigger's Charm
const DOMINO_BIG := 0.5          ## of the carry an elite or a boss takes, Dominoes
const HOURGLASS_BOSS := 5.0      ## seconds a boss kill puts back, Hourglass Amulet
const BERSERK_EVERY := 10        ## clicks that land, one of which strikes twice, Berserker's Band
const CHALICE_TWICE := 0.1       ## of crits that strike twice, Overflowing Chalice
## The lairs' uniques (2026-10-29), unranked.
const TORC_BITES := 3            ## bites a blow is, Three-Headed Torc
const CHISEL_TIMES := 3.0        ## damage against the ice wall, Mason's Chisel
## The world's curses. `Curses` writes its sentences' figures from these: never type one in twice. Every
## pay multiplies the finished figure (the user's, 2026-12-09), and two curses on one figure multiply too.
const IRON_HP := 0.6             ## more health, added to a tile's own `hp`
const IRON_GOLD := 3.0           ## what every purse is multiplied by
const SHORT_DAYS := 8.0          ## seconds off every clock
const SHORT_DROPS := 2.0         ## what the finished chance of gear is multiplied by
const REST_XP := 2.0             ## No Rest: what every body's experience is multiplied by
const HUNGRY_HP := 2.0           ## more health on a mimic: three times over
const HUNGRY_ROLLS := 6          ## in MIMIC_ROLLS' place
const LONG_WINTER_HP := 2.0      ## what the ice wall's health is multiplied by
const LEAN_LESS := 0.5           ## what is left of the chance of gear
const LEAN_PLUS := [1.0 / 3.0, 1.0 / 20.0, 1.0 / 100.0]  ## a find that is +1, +2 and +3, under the curse
const ASCENT_PLUS := [0.10, 0.01]  ## and +1 and +2 on a tile under the Ascent rune
const PAUPER_PURSE := 0.5
const PAUPER_XP := 2.0
const LESSONS_XP := 0.25         ## what is left of every body's experience
const PACIFIST_MORE := 1.0       ## a swing, under Pacifist Hands: beside the Metronome's in one sum
const BERSERK_WORLD_MORE := 3.0  ## a click, under Berserker's World: beside the Band's in one sum
const RAW_ORBS := 5.0            ## what the chance of an orb is multiplied by under Raw Finds
## The Homeland's pay on its own two lands, each a factor on the finished figure.
const HOME_DROPS := 3.0          ## the chance of gear
const HOME_RARITY := 2.0         ## item rarity
const HOME_UNIQUES := 5.0        ## the chance of a unique
const FOG_UNIQUES := 4.0         ## what the chance of a unique is multiplied by
## No Second Chances: the chance of gear, item rarity, every purse and every body's experience.
const CHANCES_TIMES := 2.0
const GUCCI_RARITY := 10.0       ## the Gucci Hobo's item rarity

## What the current enemy is doing. Hits only land while it is WAITING.
enum Phase { WALKING_IN, WAITING, DYING, OVER }

## The fight's shape (`_take_profile`). `enemies` and `seconds` mean nothing while `endless`.
var enemies := ENEMIES
var seconds := SECONDS
var elite_every := ELITE_EVERY
var boss_last := false
var enraged_last := false  ## the last body is an Enraged elite (`enraged`): a settlement's
## The enemies in the order they come out, and the health each starts with (always as long). Whole
## numbers in doubles, as `hp` and `gold` are: exponential in the walk, they passed int64 a few hundred
## hexes out.
var lineup: PackedStringArray = []
var health: PackedFloat64Array = []
var cell := Vector2i.ZERO
var env := ""             ## the terrain: it picks the enemies and the backdrop
var endless := false      ## a farm run: no count and no clock. False in the dungeon
var dungeon := false
var first_floor := 0      ## the floor the dungeon's first body stands on, from 0; nought in any other fight
var lair := false         ## a boss's lair: three lives, a boss's loot for the first two, his unique last
## How many of a lair's `MapBuilder.LAIR_LIVES` were taken before this fight, and the share of the next wall's
## health this life has (`for_lair`).
var lair_lives := 0
var _lair_share := 0.0

var index := 0            ## which enemy is out, from 0: how many are slain
var hp := 0.0             ## the current enemy's
var phase := Phase.WALKING_IN
var phase_left := WALK_IN ## seconds left of the walking-in or dying under way
var time_left := SECONDS  ## seconds on the clock; untouched while `endless`
var finished := false     ## for a loss as well as a win
var elapsed := 0.0        ## seconds of it played, run or not: the balancing counts' (`main_scene._count_fight`)
var victory := false

## What this fight has earned: sums, and orb name -> how many.
var gold := 0.0
var xp := 0
var orbs := {}

## Unseeded on purpose (a RandomNumberGenerator seeds itself): these belong to the attempt, not to the
## tile. Tests seed them. One a roll, so a rate tuned apart from another cannot shift it by drawing
## more or fewer numbers off a shared stream.
var loot_rng := RandomNumberGenerator.new()
var orb_rng := RandomNumberGenerator.new()
var unique_rng := RandomNumberGenerator.new()
var stone_rng := RandomNumberGenerator.new()
var roster_rng := RandomNumberGenerator.new()
var elite_rng := RandomNumberGenerator.new()
var crit_rng := RandomNumberGenerator.new()
var undying_rng := RandomNumberGenerator.new()
var gamble_rng := RandomNumberGenerator.new()
var round_rng := RandomNumberGenerator.new()


## A fraction as that chance of one more (the user's, 2026-12-11): 2.2 damage is 3 one blow in five, 2
## otherwise, so a 10% increase on 2 is worth its 10% -- every blow, purse and body's experience. Drawn only
## where there is a fraction, so a whole number moves no stream.
func _dither(value: float) -> float:
	var whole := floorf(value)
	return whole + 1.0 if value > whole and round_rng.randf() < value - whole else whole

## What the player is worth (`Inventory.stats()`, gear and skills together), read by `arm`. Percents
## unless said.
var damage: float = BARE_DAMAGE  ## what a blow takes off a body, before everything that multiplies it
const CRIT_CAP := 100.0
const DUELIST_PEAK_TIMES := 2.0  ## what the Duelist's Buckler's opening blows deal at IV, on every enemy
const BEGINNERS_LUCK := 33.0  ## the crit chance Beginner's Luck sets, whatever the gear says
var crit_chance := 0.0
var crit_damage := 0.0    ## what a crit adds, not what it multiplies to: 50 is half again
## The most swings a second, after everything that multiplies them (the user's dial, 2026-10-03).
const SWING_CAP := 10.0
var attack_speed := 0.0   ## swings a second the weapon takes on its own
var bleed := 0.0          ## a mace's: of a blow, lost again every second for BLEED_SECONDS (`_bleed`)
## The broad finder; **added** to `gold_find` and `orb_find` where it meets them.
var drop_rate := 0.0
var item_rarity := 0.0
var gold_find := 0.0
var orb_find := 0.0
## The weapon's lines (`gear_more`).
var click_damage := 0.0
var swing_damage := 0.0
var elite_damage := 0.0
var first_blow := 0.0
var double_strike := 0.0  ## the chance a blow lands twice; each whole 100 past that is one blow more for sure
var after_click := 0.0    ## more on every blow for `AFTER_CLICK` seconds after a click
## The nodes' other forms of those five (`tree_more`): increases within `tree_increase`, the tree's increased
## damage, and multipliers in hundredths over 1.
var click_increase := 0.0
var swing_increase := 0.0
var elite_increase := 0.0
var first_blow_increase := 0.0
var after_click_increase := 0.0
var tree_increase := 0.0
var click_times := 0.0
var swing_times := 0.0
var elite_times := 0.0
var first_blow_times := 0.0
var after_click_times := 0.0
var elite_chance := 0.0   ## how often a common comes on as an elite instead (`_promote`)
## The base lines and the offhands'.
var tile_ward := 0.0      ## Tile Weakness points: less of a tile modifier's bite (`weakened`)
var less_health := 0.0    ## Monster Weakness points: less health on every body (`weakened`)
var camp_more := 0.0      ## what a camp pays more (`Camp.make`)
var extra_enemies := 0    ## a count: bodies more or fewer in a tile fight
var burn := 0.0           ## of each blow, burning on over BURN_SECONDS, every blow its own (`_burns`)
## Percent faster a wound and a burn are through: the same damage in less time.
var bleed_faster := 0.0
var burn_faster := 0.0
var xp_more := 0.0        ## the gear's, the tile's and the world's, added
var spawn_speed := 0.0    ## the share of the walk-in the gear takes off, 0-100
var walk_in := WALK_IN    ## seconds an enemy of this fight spends running in
## What only a unique asks about, and the fight cannot see for itself (`Inventory.stats()` puts them in).
var _bare_sockets := 0
var _bag_pieces := 0
var _strength := 0.0
var _dexterity := 0.0
var _attribute_lines := 0
var _pure_pieces := 0     ## pieces worn with no attribute line

## What the main scene tells a fight as it opens it. Every default is the fight as it was before the
## thing existed, so one built by hand (the tests, the screenshot scripts) plays and drops as it did.

## What changes how the fight plays rather than a number, by effect id (`Inventory.effects()`): learned
## capstones, worn uniques (one entry a piece, so two of one ring are two) and the world's curses. Only ever
## assigned, never appended to: the setter counts it into `_worn`, which every rule asks.
var effects: Array = []:
	set(worn):
		effects = worn
		_worn = {}
		for id: Variant in worn:
			_worn[id] = int(_worn.get(id, 0)) + 1
## `effects` as id -> how many: a blow asks some twenty of them, and a camp plays thousands of bodies, where a
## scan of the Array each time was much of a body's cost.
var _worn := {}
## Unique id -> the player's rank of it, 1..`UniqueTable.PEAK`; one not named is at rank I.
var ranks := {}
## The finds a new player is scripted to be dealt (the user's, 2026-10-10) -> the lifetime kills each falls between:
## after the first and by the second, the last one certain (`_due`). The first three are dealt by node instead
## (`ON_NODE`), and their second number is only the kills by which a save is owed them no longer.
const SWORD := "sword"
const TRANSMUTE := "transmute"
const AUGMENT := "augment"
const UNIQUE := "unique"
const NODE := "node"
const PROMISED := {SWORD: [0, 100], TRANSMUTE: [0, 100], AUGMENT: [0, 100], UNIQUE: [100, 120], NODE: [150, 170]}
## The first three nodes' finds (the user's, 2026-12-11): each dealt by a fight on that node's level or deeper, on
## one of its bodies, the last for certain (`_dealt`); while any of them is owed a fight drops nothing else but gold
## (`_scripted`). The second node deals TRANSMUTES at once: the first rolls the sword badly, the second its damage
## (`OrbTable._reroll_at`).
const ON_NODE := {SWORD: 1, TRANSMUTE: 2, AUGMENT: 3}
const TRANSMUTES := 2
## The node whose won fight ends on level 2 for a new player (the user's, 2026-12-11): `lift_to`.
const LEVEL_UP_NODE := 4
## The orb that spends each orb promise.
const ORB_PROMISES := {OrbTable.FIRST_ORB: TRANSMUTE, OrbTable.SECOND_ORB: AUGMENT}
## The promises still owed (`Inventory.promised`), and the player's lifetime kills as the fight opened.
var promised: Array = []
var kills_before := 0
## The experience this fight's last body brings the fight's total up to, at least: what a new player lacks of level
## 2 on `LEVEL_UP_NODE` (the main scene's `_open_fight`), else 0.
var lift_to := 0
## Whether this fight has dealt a first node's find: it stays `_scripted` to its end.
var _dealt_one := false
var orbs_after := 0       ## kills this fight makes before an orb can drop
## The orbs a fortuneteller dissolved (`FortuneTeller.dissolved`): out of the chance's draw, the rest taking their share.
var orbs_kept_back: Array = []
## The deepest wall ever broken: which orbs can drop (`OrbTable.unlocked`).
var walls_down := OrbTable.EVERY_WALL
const NO_UNIQUES := -1
var uniques_after := NO_UNIQUES  ## kills this fight makes before a unique can fall; NO_UNIQUES: never
var unlocked: Array = []  ## the only uniques a body can carry (`Achievements.unlocked`)
var collected: Array = []  ## the uniques ever found (`Inventory.uniques_found`), which the Collector favours less
## Whether a body can leave a skill node. On once the first sword has dropped: a stone before it would
## spend that promise (`FightLedger.add_loot`).
var stone_drops := false
var runes_drop := false   ## whether a body in the dungeon may carry a rune
## Dev (`Settings.even_loot`): one find off every body but a chest at this chance, every rarity alike.
const EVEN_LOOT_CHANCE := 1.0 / 3.0
var even_loot := false
## `TileMods` ids, one listed twice being its second tier; a run's runes' modifiers ride with the tile's.
var mods: Array = []
## The Wild Tiles curse: every modifier's bite half again and its pay doubled (`TileMods.WILD_BITE`,
## `WILD_REWARD`). Told as the fight is built (`for_tile`, `farm`), never read off `effects`: its bite
## shapes the lineup, which is rolled before `wear` names the curses.
var wild := false
## A farm run's Depth runes still working: each a level on what drops and on a body's experience
## (`_level`), and `MapBuilder.LEVEL_TILES` rings further out for its health and purse.
var deeper := 0
var ascended := false     ## the Ascent rune: a find may fall ascended, as Lean Pickings' do (`_lean`)

## Set by nothing in the game: for the tests and the screenshot scripts. Every body leaves a piece
## (LootTable's `guaranteed`, so what falls is rolled the ordinary way), an orb, an elite a certain piece.
var always_drop := false
var always_orb := false
var guarantee_elite := false

## What this fight did, for the achievements: counts (`_count`) and the best of each streak (`_best`).
var tally := {}
var _one_blow := 0        ## kills in a row by a first blow or by Dominoes' carry

## The Knucklebone Ring's streak: clicks made within KNUCKLE_WINDOW of the one before. A click counts
## whether or not it lands, or every walk-in would break it.
const KNUCKLE_WINDOW := 1.0
var _click_streak := 0
## Never 0 before the first click: the first seconds of a fight would pay `after_click` for nothing.
var _since_click := INF
const AFTER_CLICK := 3.0
## The hand's allowance (`click`; the user's dials, 2026-10-03): it fills at CLICK_CAP a second on the
## fight's own time and holds CLICK_BURST. Not a least gap between clicks, which would halve a steady
## sixteen a second to eight.
const CLICK_CAP := 15.0
const CLICK_BURST := 3.0
var _clicks_left := CLICK_BURST

## Done once each, however often `wear` and `arm` run: `_take_curses`, `_take_dread`, `_shape`.
var _cursed := false
var _dreaded := false
var _promoted := false
var _base_elite_every := 0  ## the elite pace before any modifier set it, which `forget_mod` goes back to
## What the tile and the world add to every body's health, as a share: **one sum**, so a Thick-skinned
## tile under Iron Foes is +110% and not +140%.
var _hp_more := 0.0
var _clock_more := 0.0    ## the seconds `arm` last added to the clock for the gear
var _saves_used := 0      ## Worry Stones spent
var _undying := 0         ## times Undying has given time back this fight
var _swing := 0.0         ## how much of the next automatic swing has been earned
var _serpent := 0.0       ## the Serpent's Eye's built crit chance; kept across bodies
var _hand_blows := 0      ## clicks that have landed, for the Berserker's Band at IV

## About the body that is out; cleared as the next comes on (`_advance_phase`).
var _blows := 0           ## how many blows it has taken
var _crit_kill := false   ## whether the last blow was a crit: once it is down, whether a crit felled it
var _bled_out := false    ## it died of its wound (Butcher's Cleaver at IV)
var _bleed := 0.0         ## damage a second from the deepest wound it has taken, never a sum of them
var _bleed_left := 0.0    ## seconds it bleeds on, `_bleed_seconds` again at every blow it survives
## A burn a blow, each its own damage a second for BURN_SECONDS, less `burn_faster` (the user's, 2026-12-10). One lit
## after the gear changed may last less than one before it, so it can stand here spent until that one is out.
var _burns := PackedFloat64Array()
var _burns_left := PackedFloat64Array()
## What its death hands the next body (`_kill`).
var _domino := false      ## it fell to its first blow
var _carried := 0.0       ## Dominoes' share of what that blow had left over
var _spilled := 0.0       ## Whirlwind's: all the killing blow had left over, which the next takes as it stands
var _overkill := 0.0      ## what the rank IV Headsman carries off the next body before it is out
var _executed := 0.0      ## the health a rank IV Headsman's execution took


static func profile_for(variant: String) -> Dictionary:
	return PROFILES.get(variant, ORDINARY)


## The fight waiting on `cell`, seeded from it. A chest's is the mimic alone, and carries no modifiers.
static func for_tile(cell: Vector2i, env: String, variant := "", chest := false,
		mods: Array = [], wild := false) -> Encounter:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["combat", cell])
	var fight := Encounter.new()
	fight.env = env
	fight.cell = cell
	fight.wild = wild
	if chest:
		fight._take_profile(CHEST)
		fight.lineup.append(MIMIC)
		fight.health.append(hp_of(MIMIC, cell))
	else:
		fight._take_profile(profile_for(variant))
		fight._take_mods(mods)
		for i in fight.enemies:
			fight._append_enemy(rng)
	fight.hp = fight.health[0]
	return fight


## The boss of a lair alone (`MapBuilder.boss_at`), with no tile modifiers.
## A lair's boss, `lives` of his `MapBuilder.LAIR_LIVES` already taken: his whole health is the next wall's
## (`next_wall_hp`) at `LAIR_LIVES` times a share of `LAIR_SHARE` picked by `roll` in [0, 1), one roll a lair,
## and this life is its `LAIR_SPLIT` part (the user's, 2026-11-08, 2026-12-08).
static func for_lair(cell: Vector2i, env: String, boss: String, lives := 0, roll := 0.5) -> Encounter:
	var fight := Encounter.new()
	fight.env = env
	fight.cell = cell
	fight.lair = true
	fight.lair_lives = lives
	fight._lair_share = lerpf(LAIR_SHARE.x, LAIR_SHARE.y, roll) * MapBuilder.LAIR_LIVES \
			* float(LAIR_SPLIT[clampi(lives, 0, LAIR_SPLIT.size() - 1)])
	fight._take_profile(LAIR)
	fight.lineup.append(boss)
	fight.health.append(fight._health_of(boss))
	fight.hp = fight.health[0]
	return fight


## The health of the wall that closes `cell`'s circle as its fight would begin under no curse: what a lair's
## boss is measured against.
static func next_wall_hp(cell: Vector2i) -> float:
	return ice_wall_hp(walls_inside(cell) + 1)


## The health of the `number`th ice wall out (from 1), under no curse.
static func ice_wall_hp(number: int) -> float:
	var hp := FIRST_WALL_HP
	for step in number - 1:
		hp *= WALL_GROWTH + WALL_GROWTH_STEP * step
	return roundf(hp)


## The ice wall alone, fought on the ice whatever land lies under it.
static func for_wall(cell: Vector2i) -> Encounter:
	var fight := Encounter.new()
	fight.env = "ice"
	fight.cell = cell
	fight._take_profile(WALL)
	fight.lineup.append(WALL_NAME)
	fight.health.append(fight._health_of(WALL_NAME))
	fight.hp = fight.health[0]
	return fight


## The dungeon, begun at the top of the depth under the `won` the player already has, with a whole
## clock. The descent goes on past its Gollux into the depth after, on what is left of it.
static func for_dungeon(won := 0) -> Encounter:
	var fight := Encounter.new()
	fight.env = DUNGEON_ENV
	fight.dungeon = true
	fight._take_profile(DUNGEON)
	fight.first_floor = maxi(0, won) * fight.enemies
	fight._append_enemy(fight.roster_rng)
	fight.hp = fight.health[0]
	return fight


## The first Gollux's health: the second ice wall's, whatever the wall is tuned to, rounded to the
## nearest GOLLUX_ROUND and never under it (the user's, 2026-10-03).
static func gollux_hp() -> float:
	return maxf(GOLLUX_ROUND, snappedf(ice_wall_hp(GOLLUX_WALL), GOLLUX_ROUND))


## The cave's first common: an ordinary body on the first ring past the wall Gollux is (the user's, 2026-12-08).
static func dungeon_base_hp() -> float:
	return circle_base_hp(GOLLUX_WALL)


## The depth the player is in, from 1. It moves only as a Gollux, the last floor of his depth, goes down.
func depth() -> int:
	return (first_floor + index) / enemies + 1


## How many depths this descent has won.
func cleared() -> int:
	return depth() - 1 - first_floor / enemies


## A farm run: the tile's elite rhythm and never its boss. `deeper` is the Depth runes on the tile.
static func farm(cell: Vector2i, env: String, variant := "", mods: Array = [], deeper := 0,
		wild := false) -> Encounter:
	var fight := Encounter.new()
	fight.env = env
	fight.cell = cell
	fight.endless = true
	fight.wild = wild
	# Before the first body, whose health it lifts.
	fight.deeper = deeper
	fight.elite_every = int(profile_for(variant)["elite_every"])
	fight._take_mods(TileMods.farmable(mods))
	fight._append_enemy(fight.roster_rng)
	fight.hp = fight.health[0]
	return fight


func _take_profile(profile: Dictionary) -> void:
	enemies = int(profile["enemies"])
	seconds = float(profile["seconds"])
	elite_every = int(profile["elite_every"])
	boss_last = bool(profile["boss_last"])
	enraged_last = bool(profile.get("enraged_last", false))
	time_left = seconds


## The tile's say over the shape of its fight: after the profile, before the lineup is rolled. Its say
## over the player's numbers, and its pay, wait for `arm`.
func _take_mods(carried: Array) -> void:
	mods = carried
	_base_elite_every = elite_every
	var last := false
	for id: String in mods:
		var mod: Dictionary = TileMods.MODS[id]
		if mod.has("elite_every"):
			elite_every = int(TileMods.value(id, "elite_every", mods.count(id), wild))
		last = last or bool(mod.get("elite_last", false))
	# Never fewer than one body: a Sparse made wild, or one drawn beside a rune's, could take them all.
	enemies = maxi(1, enemies + int(TileMods.total(mods, "enemies", wild)))
	if last:
		elite_every = enemies
	seconds = maxf(1.0, seconds + TileMods.total(mods, "seconds", wild))
	time_left = seconds
	_hp_more += TileMods.total(mods, "hp", wild)
	walk_in = WALK_IN * TileMods.factor(mods, "walk_in", wild)
	phase_left = walk_in


## The health `enemy` starts this fight with: `_raw_health_of` less a base line's `less_health`, which
## is on every body, the wall's and the dungeon's too. `position` is its place in the lineup; with
## none, as a body joins, it is the end.
func _health_of(enemy: String, position := -1) -> float:
	return maxf(1.0, roundf(_raw_health_of(enemy, position) * (1.0 - weakened(less_health))))


## The share (0 to 1) `points` of a weakness take off: points * K / (1 + points * K), 1/K points for half.
static func weakened(points: float) -> float:
	return points * WEAKNESS_K / (1.0 + points * WEAKNESS_K)


## Before the gear has a say: `hp_of`, more for whatever the tile and the world add. The dungeon
## answers to its floor and tier alone, and the ice wall to its number and the Long Winter alone.
func _raw_health_of(enemy: String, position := -1) -> float:
	if dungeon:
		var floor_at := first_floor + (health.size() if position < 0 else position)
		if EnemyRoster.tier_of(enemy) == EnemyRoster.Tier.BOSS:
			# Gollux: the first is `gollux_hp`, and each after it a depth's growth on.
			return roundf(gollux_hp() * pow(DUNGEON_GROWTH, floor_at - (enemies - 1)))
		return maxf(1.0, roundf(dungeon_base_hp() * pow(DUNGEON_GROWTH, floor_at)
				* float(DUNGEON_TIER_HP[EnemyRoster.tier_of(enemy)])))
	if lair:
		# A lair's boss is a share of the wall ahead, as the wall is, with nothing of the land's (the user's,
		# 2026-11-08: a boss's own health made him far too easy).
		return maxf(1.0, roundf(next_wall_hp(cell) * _lair_share))
	if enemy == WALL_NAME:
		return roundf(ice_wall_hp(walls_inside(cell) + 1) * (LONG_WINTER_HP if _cursed_with(Curses.LONG_WINTER) else 1.0))
	var more := 1.0 + _hp_more - _softened("hp")
	if enemy == MIMIC and _cursed_with(Curses.HUNGRY_MIMICS):
		more += HUNGRY_HP
	return maxf(1.0, roundf(hp_of(enemy, cell) * more * _rage_hp(health.size() if position < 0 else position)
			* pow(column_growth(walls_inside(cell)), MapBuilder.LEVEL_TILES * deeper)))


## Sizes the bodies from `from` on again, the one standing there with them. Call it only where
## something moved health, so a fight built by hand keeps the health it was given.
func _size_again(from: int) -> void:
	for at in range(from, lineup.size()):
		health[at] = _health_of(lineup[at], at)
	if from < lineup.size():
		hp = health[from]


## The level of what drops here and what a body's experience is counted at.
func _level() -> int:
	return MapBuilder.item_level_of(cell) + deeper


## `_level`, for the item filter, whose least level is counted down from it (`Inventory.leaves_behind`).
func item_level() -> int:
	return _level()


## A rune's modifier has worn off mid-run (`RuneTable.count_kill`): one listing of `id` -- a tier --
## leaves, and what it shaped is shaped again from the next body on. What it paid goes at the next
## `arm`, which the main scene calls.
func forget_mod(id: String) -> void:
	var at := mods.find(id)
	if at < 0:
		return
	mods.remove_at(at)
	var row: Dictionary = TileMods.MODS[id]
	_hp_more -= TileMods.total([id], "hp", wild)
	if row.has("elite_every"):
		elite_every = int(TileMods.value(id, "elite_every", mods.count(id), wild)) if id in mods \
				else _base_elite_every


## What the world's curses do to the shape of the fight, once: `wear` hands them over after the lineup
## was rolled, so under one that moves health the bodies are sized again.
func _take_curses() -> void:
	if _cursed:
		return
	_cursed = true
	if _cursed_with(Curses.IRON_FOES):
		_hp_more += IRON_HP
	if _cursed_with(Curses.SHORT_DAYS) and not endless:
		seconds = maxf(1.0, seconds - SHORT_DAYS)
		time_left = seconds
	if [Curses.IRON_FOES, Curses.HUNGRY_MIMICS, Curses.LONG_WINTER].any(_cursed_with):
		_size_again(0)


## The tier that belongs at `position`, which a run may not have filled yet (the HUD's pips). The
## dungeon counts in floors and its block comes round for ever: Gollux on the last of every depth.
func tier_for(position: int) -> EnemyRoster.Tier:
	var at := (first_floor + position) if dungeon else position
	var last := (at % enemies == enemies - 1) if dungeon else (boss_last and position == enemies - 1)
	if last:
		return EnemyRoster.Tier.BOSS
	# The Enraged elite is last whatever a tile's modifiers did to the elites' pace.
	if enraged_last and position == enemies - 1:
		return EnemyRoster.Tier.ELITE
	return EnemyRoster.Tier.ELITE if at % elite_every == elite_every - 1 else EnemyRoster.Tier.COMMON


## What the player is wearing and has learned, and the rank of each unique: before `arm`, which reads
## some of it. Setting `effects` by hand does everything but take the curses on.
func wear(worn: Array, unique_ranks := {}) -> void:
	effects = worn
	ranks = unique_ranks
	_take_dread()
	_take_challenge()
	_take_curses()


## The Book of Dread, once: its rank's number of commons fewer, less one for every ice wall inside the tile.
func _take_dread() -> void:
	if _dreaded or endless or dungeon or not "dread" in _worn:
		return
	_dreaded = true
	_thin(int(_dial("dreadmask", "fewer")) - walls_inside(cell), 0)


## The Banner of Challenge, once: every common already in the lineup comes on as an elite (`_promote`
## takes the rest of a run's as they join).
func _take_challenge() -> void:
	if dungeon or not "challenge" in _worn or lineup.is_empty():
		return
	for at in lineup.size():
		_promote(at)
	hp = health[index]


## Takes up to `fewer` commons off the lineup from `from` on, and never the last body left there.
func _thin(fewer: int, from: int) -> void:
	var at := from
	while fewer > 0 and at < lineup.size() and lineup.size() - from > 1:
		if EnemyRoster.tier_of(lineup[at]) == EnemyRoster.Tier.COMMON:
			lineup.remove_at(at)
			health.remove_at(at)
			fewer -= 1
		else:
			at += 1
	enemies = lineup.size()
	hp = health[from]


## One of a worn unique's numbers at the rank this fight was told.
func _dial(id: String, key: String) -> float:
	return UniqueTable.dial(id, key, int(ranks.get(id, 1)))


## Whether the player has `id` at rank IV, where it gains its last line (`UniqueTable.peak_text`).
## Asked beside whether it is worn, never instead of it.
func _peak(id: String) -> bool:
	return int(ranks.get(id, 1)) >= UniqueTable.PEAK


## Whether this fight is on a home piece's own ground with that piece worn at rank IV.
func _home_peak() -> bool:
	return ("home:" + env) in _worn and _peak(UniqueTable.home_piece(env))


## The tier of whatever stands at `at`: the roster's where that enemy has been rolled, the position's
## for the far end of a run's lineup.
static func tier_in(fight: Encounter, at: int) -> EnemyRoster.Tier:
	if at < fight.lineup.size():
		return EnemyRoster.tier_of(fight.lineup[at])
	return fight.tier_for(at)


func _append_enemy(rng: RandomNumberGenerator) -> void:
	var tier := tier_for(lineup.size())
	var picked := EnemyRoster.pick(env, tier, rng)
	if picked.is_empty():
		# Only on terrain that is not real: test_enemies holds one of every tier for every environment.
		push_error("No tier %d enemy lives on %s" % [tier, env])
		picked = EnemyRoster.names()[0]
	lineup.append(picked)
	health.append(_health_of(picked))
	_promote(lineup.size() - 1)


## Elite Chance: the common at `at` comes on as an elite of its ground instead, sized as one -- always
## under the Banner of Challenge. Never in the dungeon, whose floors are counted, and with no chance and
## no banner nothing is drawn. Returns whether it did.
func _promote(at: int) -> bool:
	if dungeon or EnemyRoster.tier_of(lineup[at]) != EnemyRoster.Tier.COMMON:
		return false
	if not "challenge" in _worn and (elite_chance <= 0.0 or elite_rng.randf() * 100.0 >= elite_chance):
		return false
	var picked := EnemyRoster.pick(env, EnemyRoster.Tier.ELITE, elite_rng)
	if picked.is_empty():
		return false
	lineup[at] = picked
	health[at] = _health_of(picked, at)
	return true


## Announces the first enemy, so whoever is drawing the fight can put it on the field.
func start() -> void:
	enemy_coming.emit(index, lineup[index], hp)


## What one enemy is worth on this tile: `base_hp` times its own size and tier
## (`EnemyRoster.hp_modifier`) and its circle's tuning. Never the ice wall's (`ice_wall_hp`).
static func hp_of(enemy_name: String, cell: Vector2i) -> float:
	return maxf(1.0, roundf(base_hp(cell) * EnemyRoster.hp_modifier(enemy_name) * hp_tuning(walls_inside(cell))))


## What this circle's bodies are multiplied by: the dev balancing page's base health over the formula's
## (`circle_base_hp`), 1 with none set.
static func hp_tuning(walls: int) -> float:
	var wanted := Settings.hp_base(walls)
	return wanted / circle_base_hp(walls) if wanted > 0.0 else 1.0


## An ordinary body's health on the first ring of the circle with `walls` walls inside it: BASE_HP in the
## middle, else the wall just behind it over WALL_BODIES.
static func circle_base_hp(walls: int) -> float:
	return float(BASE_HP) if walls == 0 else ice_wall_hp(walls) / WALL_BODIES


## The depth of that first ring: the middle, else the ring past the wall's own.
static func circle_first_ring(walls: int) -> int:
	return 0 if walls == 0 else MapBuilder.START_LAND_RADIUS + 2 + (walls - 1) * MapBuilder.WALL_STEP


## What a column multiplies a body by in the circle with `walls` walls inside it: HP_GROWTH, times what the
## wall ahead's step has grown over WALL_GROWTH spread over the circle's columns (first ring to the one
## before the wall), so every wall is the same multiple of the last body before it (the user's, 2026-12-09).
static func column_growth(walls: int) -> float:
	if walls < 1:
		return HOME_GROWTH
	var step := WALL_GROWTH + WALL_GROWTH_STEP * (walls - 1)
	return HP_GROWTH * pow(step / WALL_GROWTH, 1.0 / (MapBuilder.WALL_STEP - 2))


## The health of an ordinary common body on this tile: its circle's first ring, and `column_growth` a column
## out from there.
static func base_hp(cell: Vector2i) -> float:
	var walls := walls_inside(cell)
	return maxf(1.0, roundf(circle_base_hp(walls)
			* pow(column_growth(walls), MapBuilder.steps_of(cell) - circle_first_ring(walls))))


## How many walls stand between the middle of the map and `cell`. A wall's own ring counts none of
## itself: ceiling rather than floor, which agrees with the floor on a wall ring (12 -> 0, 24 -> 1,
## 36 -> 2) and steps up on the first ring past one.
static func walls_inside(cell: Vector2i) -> int:
	return maxi(0, ceili(float(MapBuilder.steps_of(cell)
			- MapBuilder.START_LAND_RADIUS - 1) / float(MapBuilder.WALL_STEP)))


## What an ordinary common body on this tile is carrying. Off the smooth distance and not the banded
## `MapBuilder.item_level_of`: two tiles at opposite ends of one level band are not worth the same.
static func base_gold(cell: Vector2i) -> float:
	return gold_at_steps(MapBuilder.steps_of(cell))


## The same purse asked of a walk, so a price can be quoted with no cell to point at (`TownPrices`).
static func gold_at_steps(steps: int) -> float:
	var walked := maxi(steps, 0)
	return maxf(1.0, roundf((BASE_GOLD + GOLD_PER_STEP * walked) * pow(GOLD_GROWTH, walked)))


## What one enemy is carrying: the tile's purse times the `hp_modifier` its health is built from. No
## player in it -- the finders are added in `_drop_purse` -- because a town's prices are quoted off it.
static func gold_of(enemy_name: String, cell: Vector2i) -> float:
	return maxf(1.0, roundf(base_gold(cell) * EnemyRoster.hp_modifier(enemy_name)))


static func base_xp(cell: Vector2i) -> int:
	return maxi(1, roundi(XP_PER_LEVEL * MapBuilder.item_level_of(cell)))


static func xp_of(enemy_name: String, cell: Vector2i) -> int:
	return maxi(1, roundi(base_xp(cell) * EnemyRoster.hp_modifier(enemy_name)))


## The name of the enemy that is out, or "" once the fight is over.
func enemy_name() -> String:
	return "" if index >= lineup.size() else lineup[index]


func _tier() -> EnemyRoster.Tier:
	return EnemyRoster.tier_of(lineup[index])


## What the nameplate calls the ground a boss holds, by environment.
const TITLE_GROUND := {
	"desert": "Dunes", "dirt": "Barrens", "forest": "Deepwood",
	"grass": "Meadows", "ice": "Frost", "mountains": "Peaks", DUNGEON_ENV: "Deep",
}
const BOSS_TITLES: Array[String] = ["Scourge", "Terror", "Warden", "Bane", "Tyrant"]
const ELITE_TITLES: Array[String] = [
	"Savage", "Ancient", "Grim", "Rabid", "Hulking", "Vicious", "Dread", "Feral",
]


## A word in front of an elite's name ("Savage"), a line under a boss's ("Scourge of the Dunes"),
## nothing for a common. Seeded from the cell and the slot, and for show only: a bounty counts
## `enemy_name()`.
func enemy_title() -> String:
	if index >= lineup.size():
		return ""
	if enraged(index):
		return "Enraged"
	var pick := hash(["title", cell, first_floor + index])
	match _tier():
		EnemyRoster.Tier.ELITE:
			return ELITE_TITLES[pick % ELITE_TITLES.size()]
		EnemyRoster.Tier.BOSS:
			return "%s of the %s" % [BOSS_TITLES[pick % BOSS_TITLES.size()],
					TITLE_GROUND.get(env, "Wilds")]
	return ""


func enemy_max_hp() -> float:
	return 0.0 if index >= lineup.size() else health[index]


func on_elite() -> bool:
	return index < lineup.size() and _tier() == EnemyRoster.Tier.ELITE


## Whether the body at `at` is the Enraged elite: a settlement's last, ENRAGED_HP more health a wall inside
## and ENRAGED times an elite's loot (`_rage`, `_rage_hp`), its look `CombatActor`'s. Asked as the body joins, so `lineup[at]` is already it.
func enraged(at: int) -> bool:
	return enraged_last and at == enemies - 1 and at < lineup.size() \
			and EnemyRoster.tier_of(lineup[at]) == EnemyRoster.Tier.ELITE


func on_enraged() -> bool:
	return enraged(index)


func _rage(at: int) -> float:
	return ENRAGED if enraged(at) else 1.0


func _rage_hp(at: int) -> float:
	return 1.0 + ENRAGED_HP * walls_inside(cell) if enraged(at) else 1.0


## Enemies still to beat, the one out now included. Meaningless while `endless`.
func remaining() -> int:
	return enemies - index


func kills() -> int:
	return index


## A click: one blow at the enemy out, unless the hand is stilled. It is counted, and towards a
## Knucklebone streak, whether or not it lands. Returns whether it landed.
func hit() -> bool:
	var landed := false if _hand_stilled() else _strike(false)
	if "knucklebone" in _worn:
		_click_streak += 1
	_count("clicks")
	_since_click = 0.0
	return landed


## The Metronome's price, and Pacifist Hands': the player's own hand does nothing.
func _hand_stilled() -> bool:
	return "metronome" in _worn or _cursed_with(Curses.PACIFIST_HANDS)


## A click from the player's hand: `hit()`, unless the hand has outrun its allowance, where it is no
## click at all -- no blow, no streak, no count. Only the scene calls it.
func click() -> bool:
	if _clicks_left < 1.0:
		return false
	_clicks_left -= 1.0
	return hit()


## The stats `arm` reads straight onto the field of the same name -> the most each may be; none is ever
## under nought. Through `set`, so there is no `bleed = ` to find: a new plain stat is a row here.
const ARM_STATS := {
	"attack_speed": INF, "bleed": INF, "drop_rate": INF, "item_rarity": INF,
	"gold_find": INF, "orb_find": INF, "click_damage": INF, "swing_damage": INF, "elite_damage": INF,
	"first_blow": INF, "burn": INF, "bleed_faster": INF, "burn_faster": INF, "xp_more": INF,
	"after_click": INF, "double_strike": INF,
	"click_increase": INF, "swing_increase": INF, "elite_increase": INF, "first_blow_increase": INF,
	"after_click_increase": INF, "tree_increase": INF,
	"click_times": INF, "swing_times": INF, "elite_times": INF, "first_blow_times": INF, "after_click_times": INF,
	"tile_ward": INF, "less_health": INF,
	"elite_chance": 100.0, "spawn_speed": 100.0,
}


## What the player's gear and skills are worth, from `Inventory.stats()`. It may run again mid-fight
## (the gear changed in the bag), so everything here starts from `stats`, never from what the last
## `arm` left. A fight nobody arms is a bare-handed one.
func arm(stats: Dictionary) -> void:
	for key: String in ARM_STATS:
		assert(key in self, "ARM_STATS names no field: " + key)
		set(key, clampf(float(stats.get(key, 0.0)), 0.0, float(ARM_STATS[key])))
	# Kept with its fraction: a blow rounds it by chance (`_dither`).
	damage = maxf(BARE_DAMAGE, float(stats.get("damage", 0.0)) + BARE_DAMAGE)
	# Clamped: a chance is not a quantity, and eight pieces can total more than certainty.
	var raw_crit := BEGINNERS_LUCK if "beginners_luck" in _worn else float(stats.get("crit_chance", 0.0))
	crit_chance = clampf(raw_crit, 0.0, CRIT_CAP)
	crit_damage = float(stats.get("crit_damage", 0.0))
	# The Overflowing Chalice: what the clamp above throws away is kept as crit damage.
	if "overcrit" in _worn:
		crit_damage += maxf(0.0, raw_crit - CRIT_CAP) * _dial("overflowing_chalice", "times")
	camp_more = maxf(0.0, float(stats.get("camp_earnings", 0.0)))
	extra_enemies = roundi(float(stats.get("extra_enemies", 0.0)))
	_bare_sockets = maxi(0, int(stats.get("bare_sockets", 0)))
	_bag_pieces = maxi(0, int(stats.get("bag_pieces", 0)))
	_strength = maxf(0.0, float(stats.get("strength", 0.0)))
	_dexterity = maxf(0.0, float(stats.get("dexterity", 0.0)))
	_attribute_lines = maxi(0, int(stats.get("attribute_lines", 0)))
	_pure_pieces = maxi(0, int(stats.get("pure_pieces", 0)))
	# The gear's seconds on the clock, none of them on a run: the Fight Clock's, and what `tile_ward` gives
	# back of a Dusk. Moved by the difference, so arming again never refills the clock.
	var more := 0.0
	if not endless:
		more += maxf(0.0, LootTable.seconds_of("fight_clock", float(stats.get("fight_clock", 0.0))))
		more -= TileMods.total(mods, "seconds", wild) * weakened(tile_ward)
	seconds += more - _clock_more
	time_left += more - _clock_more
	_clock_more = more
	# A run's later bodies are asked as they join (`_append_enemy`).
	if not _promoted:
		_promoted = true
		_shape()
	# Meadowstriders at IV.
	if env == "grass" and _home_peak():
		xp_more += HOME_XP
	# The tile's own say, last: what it takes off the player's numbers, and what it pays -- added to
	# the finders like any other percent, so the drops have no second path.
	attack_speed = minf(attack_speed * _tile_factor("swing"), SWING_CAP)
	walk_in = WALK_IN * _tile_factor("walk_in") * (1.0 - spawn_speed / 100.0)
	if phase == Phase.WALKING_IN:
		phase_left = minf(phase_left, walk_in)
	drop_rate += TileMods.paid(TileMods.total(mods, "drop_rate"), wild)
	item_rarity += TileMods.paid(TileMods.total(mods, "item_rarity"), wild)
	gold_find += TileMods.paid(TileMods.total(mods, "gold_find"), wild)
	xp_more += TileMods.paid(TileMods.total(mods, "xp"), wild)
	# The curses' rarity, last of all: a factor on the finished figure, which every roll of a rarity reads.
	var rarer := (HOME_RARITY if _cursed_with(Curses.HOMELAND) and _at_home() else 1.0) \
			* (CHANCES_TIMES if _cursed_with(Curses.NO_SECOND_CHANCES) else 1.0) \
			* (GUCCI_RARITY if _cursed_with(Curses.GUCCI_HOBO) else 1.0)
	if rarer != 1.0:
		item_rarity = _lifted(item_rarity, rarer)


## What the gear does to the lineup already rolled, once, as the fight is first armed: bodies more or
## fewer, health sized again only where the gear moved it, then the elite chance.
func _shape() -> void:
	_take_extra()
	if _softened("hp") > 0.0 or less_health > 0.0:
		_size_again(index)
	for at in range(index, lineup.size()):
		if _promote(at) and at == index:
			hp = health[at]


## The body armour's count: commons put on the front of what is left, from the cell's own draw so a
## tile fields the same ones each time, or taken off it. A tile's fight only: a run has no count, the
## dungeon's floors are counted, and a wall, a chest or a lair is one body (a lair's boss shown first: the
## user's, 2026-12-08; an Imp stood before the Dragon).
func _take_extra() -> void:
	if extra_enemies == 0 or endless or dungeon or lair or index >= lineup.size() \
			or lineup[index] in [WALL_NAME, MIMIC]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["extra", cell])
	for i in extra_enemies:
		var picked := EnemyRoster.pick(env, EnemyRoster.Tier.COMMON, rng)
		if picked.is_empty():
			break
		lineup.insert(index, picked)
		health.insert(index, _health_of(picked, index))
	_thin(-extra_enemies, index)


## A tile modifier's factor on one of the player's numbers, less the share of its bite `tile_ward`
## takes back: half the swings under a Stillness tile at 100 points (half) is 75%.
func _tile_factor(key: String) -> float:
	return 1.0 + (TileMods.factor(mods, key, wild) - 1.0) * (1.0 - weakened(tile_ward))


## What `tile_ward` takes back of an added lift the tile put on (`hp`). Asked where
## the lift is used, so a modifier that leaves the fight (`forget_mod`) takes its share of this with it.
func _softened(key: String) -> float:
	return TileMods.total(mods, key, wild) * weakened(tile_ward)


func _cursed_with(curse: String) -> bool:
	return Curses.effect(curse) in _worn


## Whether this fight is on one of the Homeland's two lands.
func _at_home() -> bool:
	return (Curses.HOME_PREFIX + env) in _worn


## How many things are spending the clock for damage: the Glass Edge, the Glass World, or both.
func _glass() -> int:
	return _many("glass_edge") + int(_cursed_with(Curses.GLASS_WORLD))


## Whether the weapon swings on its own at all: the one answer to it.
func swings() -> bool:
	return attack_speed > 0.0 and not "berserk" in _worn and not _cursed_with(Curses.BERSERKERS_WORLD)


## Raw Finds: a piece of gear falls as a common with nothing on it. Never a unique.
func _raw(item: Item) -> Item:
	if item != null and item.unique.is_empty() and _cursed_with(Curses.RAW_FINDS):
		item.rarity = ItemRarity.Rarity.COMMON
		item.mods = []
	return item


## `rate` as the lift that multiplies the finished chance by `factor`: a finder is a percent added to
## 100, so half the chance at +20% is -40%, and twice it is +140%.
static func _lifted(rate: float, factor: float) -> float:
	return (100.0 + rate) * factor - 100.0


## The dev's even loot: one find at a rarity drawn evenly from common to unique. A ground with no
## unique pool gives an elite in the unique's place.
func _even_find() -> Item:
	var step := loot_rng.randi_range(ItemRarity.Rarity.COMMON, ItemRarity.Rarity.UNIQUE)
	if step == ItemRarity.Rarity.UNIQUE:
		var found := _roll_unique(unlocked, true)
		if found != null:
			return found
		step = ItemRarity.Rarity.ELITE
	return LootTable.roll(lineup[index], loot_rng, true, _level(), 0.0, 0.0, step)


## The drop rate a gear roll is handed: the player's, with the curses' factors on the finished chance --
## Lean Pickings' half, and what Short Days, the Homeland at home and No Second Chances pay.
func _gear_rate() -> float:
	var times := (LEAN_LESS if _cursed_with(Curses.LEAN_PICKINGS) else 1.0) \
			* (SHORT_DROPS if _cursed_with(Curses.SHORT_DAYS) else 1.0) \
			* (HOME_DROPS if _cursed_with(Curses.HOMELAND) and _at_home() else 1.0) \
			* (CHANCES_TIMES if _cursed_with(Curses.NO_SECOND_CHANCES) else 1.0)
	return drop_rate if times == 1.0 else _lifted(drop_rate, times)


## What every body's experience is multiplied by, once every "more" has been added: Hard Lessons' "less"
## and the pay of No Rest, the Pauper and No Second Chances.
func _xp_times() -> float:
	return (LESSONS_XP if _cursed_with(Curses.HARD_LESSONS) else 1.0) \
			* (REST_XP if _cursed_with(Curses.NO_REST) else 1.0) \
			* (PAUPER_XP if _cursed_with(Curses.PAUPER) else 1.0) \
			* (CHANCES_TIMES if _cursed_with(Curses.NO_SECOND_CHANCES) else 1.0)


func _roll_gear(certain: bool) -> Item:
	return LootTable.roll(lineup[index], loot_rng, certain, _level(), _gear_rate(), item_rarity)


## A unique out of `pool`. A `certain` one draws no chance, so `rate` is nothing to it. Under the Collector one
## never found is COLLECTOR_FAVOUR times as likely as one that was.
func _roll_unique(pool: Array, certain: bool, rate := 0.0) -> Item:
	var favoured := pool.filter(func(id: String) -> bool: return id not in collected) if "collector" in _worn else []
	return UniqueTable.roll(lineup[index], pool, unique_rng, _level(), rate, certain, item_rarity, favoured,
			COLLECTOR_FAVOUR)


## Lean Pickings' other half, and the Ascent rune's whole: a find that falls may fall already ascended,
## one draw against the curse's odds (`LEAN_PLUS`) where both are on, the rune's (`ASCENT_PLUS`) otherwise.
## Drawn only under the curse or on an ascended tile, so nobody else's loot stream moves.
func _lean(item: Item) -> Item:
	var lean := _cursed_with(Curses.LEAN_PICKINGS)
	if item == null or not (lean or ascended):
		return item
	var odds: Array = LEAN_PLUS if lean else ASCENT_PLUS
	var roll := loot_rng.randf()
	var plus := 0
	var edge := 0.0
	# The rarest band first: the most pluses under its own chance, one fewer under the next.
	for step in range(odds.size() - 1, -1, -1):
		edge += float(odds[step])
		if roll < edge:
			plus = step + 1
			break
	for i in plus:
		item.ascend()
	return item


## One blow, from a click or from the weapon swinging itself. Nothing while an enemy is running in or
## dying, or once the fight is over; returns whether it landed. `average_blow` is this averaged: change
## what a blow deals here and change it there.
func _strike(automatic: bool) -> bool:
	if finished or phase != Phase.WAITING:
		return false
	# Beginner's Luck sets the chance outright: the Serpent's Eye has nothing to build on.
	var chance := crit_chance if "beginners_luck" in _worn else minf(crit_chance + _serpent, CRIT_CAP)
	var crit := chance > 0.0 and crit_rng.randf() * 100.0 < chance
	var first := _blows == 0
	_blows += 1
	if automatic:
		_count("swings")
	var big := _tier() != EnemyRoster.Tier.COMMON
	# The Duelist's Buckler: the first blows an enemy takes are crits, whoever swung them.
	var opening := "opening_strike" in _worn and _blows <= _dial("duelists_buckler", "blows")
	if opening:
		crit = true
	if crit:
		_count("crits")
	# The Serpent's Eye: one on each doll builds twice as fast, and at IV a crit keeps some of it.
	if "serpent" in _worn:
		if crit:
			_serpent = _serpent * SERPENT_KEPT if _peak("serpents_eye") else 0.0
		else:
			_serpent += _dial("serpents_eye", "step") * _many("serpent")
	_crit_kill = crit
	var dealt := damage * (1.0 + crit_damage / 100.0) if crit else damage
	# The Duelist's Buckler at IV: its opening blows deal double, on every enemy (the user's, 2026-12-10).
	if opening and _peak("duelists_buckler"):
		dealt *= DUELIST_PEAK_TIMES
	if "giant_slayer" in _worn and big:
		dealt *= GIANT_SLAYER_TIMES
	# The two sums, each applied once: the gear's just before the uniques', never inside it.
	dealt *= 1.0 + gear_more(automatic, big, first, _since_click < AFTER_CLICK)
	dealt *= tree_more(automatic, big, first, _since_click < AFTER_CLICK)
	dealt *= 1.0 + unique_more(automatic)
	# The Mason's Chisel: one on each doll counts twice.
	if lineup[index] == WALL_NAME and "chisel" in _worn:
		dealt *= 1.0 + (CHISEL_TIMES - 1.0) * _many("chisel")
	# Two blows' worth: every tenth click that lands under the Berserker's Band at IV and one crit in ten
	# under the Overflowing Chalice at IV. Then Double Strike: a blow more for each whole 100, triple at 200
	# and quad at 300 (the user's, 2026-11-05), and what is left a chance of one more. The last two are drawn
	# only where there is a chance, so no one else's crits move.
	if not automatic and "berserk" in _worn and _peak("berserkers_band"):
		_hand_blows += 1
		if _hand_blows % BERSERK_EVERY == 0:
			dealt *= 2.0
	if crit and "overcrit" in _worn and _peak("overflowing_chalice") and crit_rng.randf() < CHALICE_TWICE:
		dealt *= 2.0
	if double_strike > 0.0:
		var sure := floorf(double_strike / 100.0)
		var extra := 1.0 if crit_rng.randf() * 100.0 < double_strike - sure * 100.0 else 0.0
		dealt *= 1.0 + sure + extra
	# The Gambler's Die is a different blow every time, not more damage, so it stands outside the sums.
	# At IV the first blow on each enemy is drawn twice and the better kept.
	if "gamble" in _worn:
		var top := _dial("gamblers_die", "top")
		var worth := gamble_rng.randf_range(GAMBLE_LEAST, top)
		if first and _peak("gamblers_die"):
			worth = maxf(worth, gamble_rng.randf_range(GAMBLE_LEAST, top))
		dealt *= worth
	dealt = maxf(1.0, _dither(dealt))
	hp -= dealt
	# Execute takes what is left once it is a sliver; the Ogre's Knuckle at IV makes strength Execute too.
	var finish := EXECUTE_SHARE if "execute" in _worn else 0.0
	if "headsman" in _worn:
		finish += _dial("headsman", "share") / 100.0
	if "ogre" in _worn and _peak("ogres_knuckle"):
		finish += minf(_strength / OGRE_EXECUTE_STRENGTH, OGRE_EXECUTE_MOST) / 100.0
	if hp > 0 and hp < enemy_max_hp() * finish:
		if "headsman" in _worn and _peak("headsman"):
			_executed = hp
		hp = 0.0
	hit_landed.emit(dealt, crit, automatic)
	enemy_hit.emit(hp)
	# The Three-Headed Torc: the blow is three bites of a third each, and each strikes on as the whole
	# blow would (the user's wording, 2026-10-29) -- three wounds, three burns.
	var bites := TORC_BITES if "torc" in _worn else 1
	if hp <= 0:
		_domino = first and "domino" in _worn
		if crit:
			_count("crit_kills")
		_one_blow = _one_blow + 1 if first else 0
		_best("domino_streak", _one_blow)
		_kill(automatic)
	else:
		# Only where the body survived. The deeper wound wins and nothing adds, but every blow keeps it
		# open; the Labrys adds them up instead. Burns stack, one a blow (the user's, 2026-12-10).
		for bite in bites:
			if bleed > 0.0:
				var wound := dealt * bleed / 100.0 * (1.0 + bleed_faster / 100.0)
				_bleed = _bleed + wound if "labrys" in _worn else maxf(_bleed, wound)
				_bleed_left = _bleed_seconds()
			if burn > 0.0:
				var burns_for := BURN_SECONDS / (1.0 + burn_faster / 100.0)
				_burns.append(dealt * burn / 100.0 / burns_for)
				_burns_left.append(burns_for)
	return true


## `_strike` averaged, against a common body as the fight starts: its crits, `gear_more` and
## `unique_more`, Double Strike, the Band's tenth click and the Chalice's doubled crit at IV, and the
## Gambler's Die's mean -- but no streak built, no kill made, no clock run low, and nothing of Giant
## Slayer, Elite Damage or First Blow Damage. `automatic` is the weapon's swing; a click is the hand's.
func average_blow(automatic: bool) -> float:
	if not automatic and _hand_stilled():
		return 0.0
	var crits := crit_chance / 100.0 * crit_damage / 100.0
	if "overcrit" in _worn and _peak("overflowing_chalice"):
		crits += crit_chance / 100.0 * CHALICE_TWICE * (1.0 + crit_damage / 100.0)
	var blow := damage * (1.0 + crits) * (1.0 + gear_more(automatic, false, false)) \
			* tree_more(automatic, false, false) * (1.0 + unique_more(automatic)) * (1.0 + double_strike / 100.0)
	if not automatic and "berserk" in _worn and _peak("berserkers_band"):
		blow *= 1.0 + 1.0 / BERSERK_EVERY
	if "gamble" in _worn:
		blow *= (GAMBLE_LEAST + _dial("gamblers_die", "top")) / 2.0
	return blow


## A second of the weapon on its own, hands off: its average swing as often as it swings, and the
## bleed and the burn that leaves. Nothing where it does not swing at all. A wound bleeds only
## `_bleed_seconds` after a swing, so under slower swings it is open that share of the time, and a faster one pays
## only where the next swing opens it again; a blow's whole burn is `burn` of it, whatever the swings and its speed.
func per_second() -> float:
	return average_blow(true) * (attack_speed * (1.0 + burn / 100.0)
			+ bleed / 100.0 * minf(attack_speed * BLEED_SECONDS, 1.0 + bleed_faster / 100.0)) if swings() else 0.0


## How long a wound stays open after a blow: BLEED_SECONDS, less what `bleed_faster` takes off.
func _bleed_seconds() -> float:
	return BLEED_SECONDS / (1.0 + bleed_faster / 100.0)


## What the weapon's lines add to a blow, as a share. `big`: at an elite or a boss. `first`: the first
## blow a body takes. `clicked`: within `AFTER_CLICK` of a click, which `average_blow` leaves out as it does
## the first blow, or the headlines would flicker with every click. **One sum**, beside `unique_more` and
## never inside it.
func gear_more(automatic: bool, big: bool, first: bool, clicked := false) -> float:
	var more := swing_damage if automatic else click_damage
	# The Riposte: a click takes its rank's share of the swings' line too, one share a dagger.
	if not automatic and "riposte" in _worn:
		more += swing_damage * _dial("riposte", "share") / 100.0 * _many("riposte")
	if big:
		more += elite_damage
	if first:
		more += first_blow
	if clicked:
		more += after_click
	return more / 100.0


## What the nodes' "increased" and "multiplied by" forms of `gear_more`'s lines make of a blow, as a factor
## (the user's, 2026-12-08). An increase joins the tree's increased damage, which `damage` already holds, so the
## blow is that pool with it over the pool without; each multiplier that applies multiplies on its own.
func tree_more(automatic: bool, big: bool, first: bool, clicked := false) -> float:
	var increase := swing_increase if automatic else click_increase
	var times := 1.0 + (swing_times if automatic else click_times) / 100.0
	if big:
		increase += elite_increase
		times *= 1.0 + elite_times / 100.0
	if first:
		increase += first_blow_increase
		times *= 1.0 + first_blow_times / 100.0
	if clicked:
		increase += after_click_increase
		times *= 1.0 + after_click_times / 100.0
	# Brawler's Wraps, increased damage since 2026-12-10 (the user's; "more" before): strength on the hand and
	# dexterity on the weapon -- and at IV both on both.
	if "brawler" in _worn:
		var points := _dexterity if automatic else _strength
		if _peak("brawlers_wraps"):
			points = _strength + _dexterity
		increase += _dial("brawlers_wraps", "more") * points * _many("brawler")
	return (1.0 + (tree_increase + increase) / 100.0) / (1.0 + tree_increase / 100.0) * times


## What the worn uniques, and the curses that are a unique's rule, add to a blow, as a share: 2.0 is
## three times the damage. **One sum**: a new damage unique adds a line here, never a multiplier of
## its own.
func unique_more(automatic: bool) -> float:
	var more := 0.0
	if automatic:
		more += (_dial("metronome", "times") - 1.0) * _many("metronome")
		if _cursed_with(Curses.PACIFIST_HANDS):
			more += PACIFIST_MORE
	else:
		more += (_dial("berserkers_band", "times") - 1.0) * _many("berserk")
		if _cursed_with(Curses.BERSERKERS_WORLD):
			more += BERSERK_WORLD_MORE
	# The streak is the hand's: the weapon's own swings are not what it rewards -- until rank IV, where
	# the full bonus reaches them too.
	if "knucklebone" in _worn:
		var most := _dial("knucklebone_ring", "most")
		var bonus := minf(_dial("knucklebone_ring", "step") * _click_streak, most)
		if not automatic or (bonus >= most and _peak("knucklebone_ring")):
			more += bonus / 100.0 * _many("knucklebone")
	if ("home:" + env) in _worn:
		more += _dial(UniqueTable.home_piece(env), "times") - 1.0
	# The clock pieces are paid for in clock, and a run has none: there they are worth nothing -- but
	# the Glass Edge at IV pays where no clock runs as well.
	if not endless or _peak("glass_edge"):
		more += (_dial("glass_edge", "times") - 1.0) * _many("glass_edge")
	if not endless:
		if _cursed_with(Curses.GLASS_WORLD):
			more += GLASS_MORE
		if "last_gasp" in _worn and time_left <= _dial("last_gasp", "seconds"):
			more += LAST_GASP_MORE
	if "ascetic" in _worn:
		more += _dial("ascetics_cord", "more") / 100.0 * _bare_sockets
	if "momentum" in _worn:
		more += minf(MOMENTUM_MORE * kills(), MOMENTUM_MOST)
	if "packmule" in _worn:
		more += _dial("packmule", "more") / 100.0 * _bag_pieces
	if "patchwork" in _worn:
		more += _dial("patchwork_coat", "more") / 100.0 * _attribute_lines * _many("patchwork")
	if "purist" in _worn:
		more += _dial("purists_seal", "more") / 100.0 * _pure_pieces * _many("purist")
	return more


## The enemy that is out goes down: the one path to a death, apart from `_strike` because a wound and
## a carry (overkill, Dominoes) kill with no blow. `swung`: the weapon's own swing felled it, which the Metronome at
## IV answers with the next swing ready the moment the next body stands.
func _kill(swung := false) -> void:
	phase = Phase.DYING
	phase_left = DEATH
	_swing = 1.0 if swung and "metronome" in _worn and _peak("metronome") else 0.0
	# What the killing blow had past the body's health carries only under an item (the user's, 2026-12-16; every
	# fight carried it from 2026-12-09): Whirlwind (`cleave`) the whole of it into the next body as it stands,
	# felling it if it is enough; Dominoes its rank's share where the body fell to its first blow; the Headsman at
	# IV what an execution took, off the next before it is out, never felling it.
	var over := maxf(0.0, -hp)
	_spilled = over if "cleave" in _worn else 0.0
	_overkill = _executed
	_executed = 0.0
	_carried = over * _dial("dominoes", "share") / 100.0 if _domino else 0.0
	_domino = false
	# A Gollux down is his depth won: the next starts on a whole clock. Set, never added, so it banks nothing.
	if dungeon and (first_floor + index) % enemies == enemies - 1:
		time_left = seconds
	enemy_died.emit(index)
	if not dungeon:
		_pay()
	# The dungeon pays nothing, from anything -- an Hourglass second down here would be a clock that
	# never ran out -- but a rune, once the third wall has opened them.
	elif runes_drop:
		var rune := RuneTable.roll(lineup[index], loot_rng)
		if not rune.is_empty():
			rune_dropped.emit(index, rune)
	kill_paid.emit(index)


## Everything a body on the land leaves. Keep its steps in this order: it is the order their
## generators are drawn in and their signals go out. Nothing is rolled when the clock runs out, which
## is why drops survive a loss for free.
func _pay() -> void:
	# A lair's last life is his unique; the lives before it are a boss's loot, as on a tile.
	if lair and lair_lives >= MapBuilder.LAIR_LIVES - 1:
		_pay_lair()
		return
	var mimic := lineup[index] == MIMIC
	if mimic:
		_count("chests")
	var big := _tier() != EnemyRoster.Tier.COMMON
	var boss := _tier() == EnemyRoster.Tier.BOSS
	# A chest holds a unique or its certain gear, never both. The unique ignores the kill count uniques
	# otherwise wait for; a ground with no pool falls back to the gear.
	var chest_unique: Item = null
	if mimic and loot_rng.randf() < MIMIC_UNIQUE:
		chest_unique = _roll_unique(unlocked, true)
	# No ordinary gear at all: under the Tithe (at IV an elite's and a boss's still fall), on a Gilded
	# tile, and on the Homeland's other four lands -- but never a chest or the wall, which are no land's.
	# Under the Gucci Hobo none anywhere, a chest's and the wall's too (the user's, 2026-12-09).
	var abroad := _cursed_with(Curses.HOMELAND) and not _at_home() and not mimic \
			and lineup[index] != WALL_NAME
	var tithe := "tithe" in _worn and not (big and _peak("the_tithe"))
	var no_gear := tithe or "gilded" in mods or abroad or _cursed_with(Curses.GUCCI_HOBO)
	# The Treasure Hunter's Spade: certain pieces more out of every chest, its unique or its gear alike.
	var dug := 0
	if mimic and not no_gear:
		dug = int(_dial("treasure_hunters_spade", "pieces")) * _many("spade")
	_drop_gear(mimic, big, no_gear or chest_unique != null, dug)
	_drop_purse(no_gear)
	# The curses' factors come once every "more" has been added (`_xp_times`). A Depth rune's level
	# counts the way the tile's own does: experience is so much a level.
	var worth := maxi(1, int(_dither(xp_of(lineup[index], cell) * float(_level()) / MapBuilder.item_level_of(cell)
			* (1.0 + xp_more / 100.0) * _xp_times() * _rage(index))))
	if not endless and index + 1 >= lineup.size():
		worth = maxi(worth, lift_to - xp)
	xp += worth
	xp_dropped.emit(index, worth)
	# A lair's unique is his last life's alone.
	if not lair:
		for again in int(_rage(index)):
			_drop_unique(mimic, big, chest_unique)
	# The Hourglass: its rank's seconds back for anything but a boss -- and at IV a boss's own -- and
	# never past what the fight began with, so the clock can be held but not banked. A run has none.
	if "hourglass" in _worn and not endless:
		if not boss:
			time_left = minf(seconds, time_left + _dial("hourglass_amulet", "seconds"))
		elif _peak("hourglass_amulet"):
			time_left = minf(seconds, time_left + HOURGLASS_BOSS)
	for again in int(_rage(index)):
		_drop_orb()
		_drop_stone()


## A lair's boss at his last life: his own unique, every time, at a level rolled as any boss's drop is, his
## purse and his experience -- no gear, orb or stone (the user's, 2026-10-29, the purse 2026-11-08).
func _pay_lair() -> void:
	_drop_purse(false)
	var worth := maxi(1, int(_dither(xp_of(lineup[index], cell) * (1.0 + xp_more / 100.0) * _xp_times())))
	xp += worth
	xp_dropped.emit(index, worth)
	var level := LootTable.drop_level(EnemyRoster.Tier.BOSS, _level(), ItemRarity.Rarity.UNIQUE, unique_rng)
	var id := UniqueTable.lair_unique(lineup[index])
	loot_dropped.emit(index, _lean(Item.rolled_unique(id, unique_rng, level)))


## The body's gear: one roll, a chest's certain several, or `none`; and `more` rolls on top of either.
func _drop_gear(mimic: bool, big: bool, none: bool, more := 0) -> void:
	var rolls := 1
	if mimic:
		rolls = HUNGRY_ROLLS if _cursed_with(Curses.HUNGRY_MIMICS) else MIMIC_ROLLS
	if none:
		rolls = 0
	rolls = (rolls + more) * int(_rage(index))
	if _scripted():
		if _dealt(SWORD, loot_rng):
			loot_dropped.emit(index, Item.rolled(LootTable.FIRST_DROP, ItemRarity.Rarity.COMMON, loot_rng))
		return
	if even_loot and not mimic:
		rolls = 0
		if loot_rng.randf() < EVEN_LOOT_CHANCE:
			loot_dropped.emit(index, _even_find())
	for roll in rolls:
		# Certain: a forest elite under the Hunter's Lantern at IV.
		var certain: bool = always_drop or mimic or (roll == 0
				and ((guarantee_elite and on_elite()) or (on_elite() and env == "forest" and _home_peak())))
		var dropped := _roll_gear(certain)
		# Lucky Wound: a body felled by a crit rolls its rank's number of times and leaves the best.
		if _crit_kill and "lucky_wound" in _worn:
			for again in int(_dial("lucky_wound", "rolls")) - 1:
				dropped = _better(dropped, _roll_gear(certain))
		var found := 0
		while dropped != null:
			dropped = _lean(_raw(dropped))
			# Midas: now and then the piece falls as gold instead, MIDAS_TIMES what a trader would pay for it.
			if "midas" in _worn and loot_rng.randf() < MIDAS_CHANCE:
				var worth := TownPrices.sell_price(dropped) * MIDAS_TIMES
				gold += worth
				gold_dropped.emit(index, worth)
			else:
				loot_dropped.emit(index, dropped)
			found += 1
			# A find that beat the chance rolls again, never certain, up to MOST_DROPS. A certain roll
			# does not, because it beat nothing.
			dropped = null if certain or found >= MOST_DROPS else _roll_gear(false)


## The purse every body carries, lifted by gold find alone: drop rate is items' (the user's, 2026-12-15).
func _drop_purse(no_gear: bool) -> void:
	var purse := gold_of(lineup[index], cell) * _rage(index) \
			* (1.0 + gold_find / 100.0) * pow(GOLD_GROWTH, MapBuilder.LEVEL_TILES * deeper)
	# Two Tithes add (at rank I five times, not nine), the way two global modifiers do.
	purse *= 1.0 + (_dial("the_tithe", "times") - 1.0) * _many("tithe")
	# The Sunscorched Sandals at IV.
	if env == "desert" and _home_peak():
		purse *= HOME_PURSE
	# The Magpie's Band: now and then the purse is a piece of gear instead -- but never where no
	# ordinary gear falls, and there the purse stays a purse.
	if "magpie" in _worn and not no_gear and loot_rng.randf() < MAGPIE_CHANCE:
		purse = 0.0
		loot_dropped.emit(index, _lean(_raw(_roll_gear(true))))
	# The curses' factors on the finished purse: the Pauper's half, and what Iron Foes and No Second
	# Chances pay.
	var times := (PAUPER_PURSE if _cursed_with(Curses.PAUPER) else 1.0) \
			* (IRON_GOLD if _cursed_with(Curses.IRON_FOES) else 1.0) \
			* (CHANCES_TIMES if _cursed_with(Curses.NO_SECOND_CHANCES) else 1.0)
	if purse > 0.0:
		purse = maxf(1.0, _dither(purse * times))
	if "barren" in mods:
		purse = 0.0
	if purse > 0.0:
		gold += purse
		gold_dropped.emit(index, purse)


## A unique, beside the gear and not from its table. A chest's is its toss and nothing on top; then
## the promised first; then, past `uniques_after`, the chance.
func _drop_unique(mimic: bool, big: bool, chest_unique: Item) -> void:
	if chest_unique != null:
		loot_dropped.emit(index, _lean(chest_unique))
	elif mimic or even_loot or _scripted():
		return
	elif _due(UNIQUE, unique_rng):
		promised.erase(UNIQUE)
		loot_dropped.emit(index, _lean(_roll_unique([UniqueTable.FIRST_UNIQUE], true)))
	elif uniques_after != NO_UNIQUES and index >= uniques_after:
		# Thick Fog's pay, and the Homeland's on its own two lands: factors on the finished chance.
		var lucky := (FOG_UNIQUES if _cursed_with(Curses.THICK_FOG) else 1.0) \
				* (HOME_UNIQUES if _cursed_with(Curses.HOMELAND) and _at_home() else 1.0)
		var rate := _lifted(drop_rate, lucky)
		var found := _roll_unique(unlocked, false, rate)
		# A second chance, never a second unique: an elite in the mountains under Stonebreaker at IV, and
		# a crit kill under the Lucky Wound at IV.
		if found == null and ((big and env == "mountains" and _home_peak())
				or (_crit_kill and "lucky_wound" in _worn and _peak("lucky_wound"))):
			found = _roll_unique(unlocked, false, rate)
		if found != null:
			# Luck got there first: the promise is a first unique, and this is one.
			promised.erase(UNIQUE)
			loot_dropped.emit(index, _lean(found))


## An orb, beside the gear rather than instead of it: the scripted ones while owed, and nothing else; then, past
## `orbs_after`, the chance, lifted by orb find alone (drop rate is items', the user's, 2026-12-15).
func _drop_orb() -> void:
	if _scripted():
		var dealt := OrbTable.FIRST_ORB if _dealt(TRANSMUTE, orb_rng) \
				else OrbTable.SECOND_ORB if _dealt(AUGMENT, orb_rng) else ""
		if not dealt.is_empty():
			for i in TRANSMUTES if dealt == OrbTable.FIRST_ORB else 1:
				orbs[dealt] = int(orbs.get(dealt, 0)) + 1
				orb_dropped.emit(index, dealt)
		return
	var orb := ""
	if always_orb or index >= orbs_after:
		# Raw Finds, and the Gravedigger's Charm at IV on dirt: factors on the finished chance.
		var lucky := (RAW_ORBS if _cursed_with(Curses.RAW_FINDS) else 1.0) \
				* (HOME_ORBS if env == "dirt" and _home_peak() else 1.0)
		# The Alchemist: two draws, and the rarer kept.
		orb = OrbTable.roll(lineup[index], orb_rng, always_orb, _lifted(orb_find, lucky),
				walls_down, orbs_kept_back, "alchemist" in _worn)
	if orb.is_empty():
		return
	# Either promise is spent by its orb, however that came.
	promised.erase(ORB_PROMISES.get(orb))
	orbs[orb] = int(orbs.get(orb, 0)) + 1
	orb_dropped.emit(index, orb)


## A skill node. Not gear, so nothing that keeps gear from falling keeps it. None falls before the
## promised first, which is no roll at all.
func _drop_stone() -> void:
	if _scripted():
		return
	if _due(NODE, stone_rng):
		promised.erase(NODE)
		loot_dropped.emit(index, SkillTree.first(lineup[index], stone_rng, _level()))
	elif stone_drops and NODE not in promised:
		var stone := SkillTree.roll(lineup[index], stone_rng, _level(), drop_rate, item_rarity)
		if stone != null:
			loot_dropped.emit(index, stone)


## Whether the body going down is the one that leaves `promise` (`PROMISED`): owed, past the kills it
## waits for, and the draw -- one chance in however many of its kills are left, so each is as likely as
## the next and the last is certain, as is any after it that a fight runs on into. Drawn only for a
## promise owed, so a fight owed nothing rolls as it always did.
func _due(promise: String, rng: RandomNumberGenerator) -> bool:
	if promise not in promised:
		return false
	var kill := kills_before + index + 1
	return kill > int(PROMISED[promise][0]) \
			and rng.randi_range(kill, maxi(kill, int(PROMISED[promise][1]))) == kill


## Whether a first node's find is owed, or was dealt here (`ON_NODE`): the fight drops that and gold, nothing more.
func _scripted() -> bool:
	return _dealt_one or promised.any(func(promise: String) -> bool: return ON_NODE.has(promise))


## Whether the body going down deals `promise` (`ON_NODE`), spending it: owed, a fight on its node's level or deeper,
## and the draw -- one chance in however many of the fight's bodies are left, so the last is certain.
func _dealt(promise: String, rng: RandomNumberGenerator) -> bool:
	if promise not in promised or MapBuilder.level_of(cell) < int(ON_NODE[promise]):
		return false
	var kill := index + 1
	if rng.randi_range(kill, maxi(kill, enemies)) != kill:
		return false
	promised.erase(promise)
	_dealt_one = true
	return true


## The better of two finds, either of which may be null: the higher rarity, then the higher level.
static func _better(a: Item, b: Item) -> Item:
	if a == null or b == null:
		return b if a == null else a
	if a.rarity != b.rarity:
		return a if a.rarity > b.rarity else b
	return a if a.level >= b.level else b


## Runs the clock, and the walking-in and dying that the clock runs through. Called every frame by
## CombatScene; tests drive it themselves.
func advance(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	if not endless:
		# The Glass Edge's price, and the Glass World's: each is a third faster, and both are both.
		var spent := delta * pow(GLASS_CLOCK, _glass())
		# Rimetreads at IV: on ice the clock runs slower.
		if env == "ice" and _home_peak():
			spent *= HOME_CLOCK
		# Past nothing for the rest of this step; the verdict at the foot is what stops it at nothing.
		time_left -= spent
	_since_click += delta
	_clicks_left = minf(_clicks_left + delta * CLICK_CAP, CLICK_BURST)
	if _since_click > KNUCKLE_WINDOW:
		_click_streak = 0
	while not finished and phase != Phase.WAITING and delta > 0.0:
		# A phase that ends part-way through the frame hands the rest of the frame to the next one.
		if delta < phase_left:
			phase_left -= delta
			break
		delta -= phase_left
		_advance_phase()
	_swing_weapon(delta)
	# Only while a body stands: a wound the Cleaver hands on keeps its second through the walk-in.
	if phase == Phase.WAITING and not finished:
		var bleeding := minf(delta, _bleed_left)
		_bleed_left -= bleeding
		_wear_down(_bleed * bleeding, true)
		var burnt := 0.0
		for i in _burns.size():
			burnt += _burns[i] * clampf(_burns_left[i], 0.0, delta)
			_burns_left[i] -= delta
		while not _burns_left.is_empty() and _burns_left[0] <= 0.0:
			_burns.remove_at(0)
			_burns_left.remove_at(0)
		_wear_down(burnt)
	if endless or finished or time_left > 0.0:
		return
	time_left = 0.0
	# None is spent where the last body is already going down, which wins the fight (`_end`). The Worry Stone first:
	# once a fight each, the clock gets back SECOND_WIND_SECONDS. Then Undying: a coin toss each time the clock runs
	# out, half the whole clock back, then a quarter, an eighth (the user's, 2026-12-15), so it never banks time.
	if not _winning() and _saves_used < _many("worry_stone"):
		_saves_used += 1
		time_left = SECOND_WIND_SECONDS
	elif not _winning() and "second_wind" in _worn and undying_rng.randf() < UNDYING_CHANCE:
		_undying += 1
		time_left = seconds * pow(UNDYING_SHARE, _undying)
	else:
		# A descent is not lost, only over: the floor it reached is the whole of it.
		_end(dungeon)


## The one path for damage nobody dealt, `amount` of it: a wound (`bleeding`) or a burn. Only while
## the body is standing, and a death this way was nobody's blow, so no crit, no unique's more and no Dominoes
## come of it.
func _wear_down(amount: float, bleeding := false) -> void:
	if amount <= 0.0 or finished or phase != Phase.WAITING:
		return
	hp -= amount
	enemy_hit.emit(maxf(hp, 0.0))
	if hp <= 0.0:
		_domino = false
		_crit_kill = false
		_one_blow = 0
		_bled_out = bleeding
		if bleeding:
			_count("bleed_kills")
		_kill()


## The weapon swinging on its own, earning only while an enemy stands to be hit: nothing banks through
## a walk-in or a death.
func _swing_weapon(delta: float) -> void:
	if not swings() or finished or phase != Phase.WAITING:
		return
	_swing += delta * attack_speed
	while _swing >= 1.0 and phase == Phase.WAITING and not finished:
		_swing -= 1.0
		_strike(true)


## Ends the fight at once, however much of it is left. For tests and for leaving early.
func give_up() -> void:
	_end(false)


## Ends a run on the player's say-so. Not a loss: a run cannot be lost.
func stop() -> void:
	_end(true)


## Ends the fight where it stands, for the clock running out, `stop` and `give_up`. A body already
## going down fell before the end came, so it is counted whatever the frame rate, and where it was the
## last of a tile's the fight is won. Counted here and not by `_advance_phase`, which would announce
## the next enemy, and draw one on a run's generator, as the fight ends.
func _end(win: bool) -> void:
	if finished:
		return
	win = win or _winning()
	if phase == Phase.DYING:
		index += 1
	_finish(win)


## Whether the body going down is the last of a tile's fight, whose death wins it.
func _winning() -> bool:
	return phase == Phase.DYING and not endless and not dungeon and index + 1 >= lineup.size()


## The walking-in or dying that just ran out: the enemy either takes its stand or leaves the field.
func _advance_phase() -> void:
	if phase == Phase.WALKING_IN:
		phase = Phase.WAITING
		enemy_spawned.emit(index, lineup[index], hp)
		_take_carried()
		return
	_blows = 0
	_crit_kill = false
	# The Butcher's Cleaver at IV: a body that died of its wound hands it to the next.
	if _bled_out and "butcher" in _worn and _peak("butchers_cleaver"):
		_bleed_left = _bleed_seconds()
	else:
		_bleed = 0.0
		_bleed_left = 0.0
	_bled_out = false
	_burns.clear()
	_burns_left.clear()
	index += 1
	if index >= lineup.size():
		if not endless and not dungeon:
			_finish(true)
			return
		_append_enemy(roster_rng)
	# What the Headsman at IV carried comes off the body before it is out; it never fells one.
	hp = maxf(1.0, health[index] - _overkill)
	_overkill = 0.0
	# Dominoes carries into a common, and into an elite or a boss only at IV, and then half.
	if _tier() != EnemyRoster.Tier.COMMON:
		_carried *= DOMINO_BIG if _peak("dominoes") else 0.0
	phase = Phase.WALKING_IN
	phase_left = walk_in
	enemy_coming.emit(index, lineup[index], hp)


## What the last death carried, dealt to the body that has just taken its stand: the overkill, into any body,
## and Dominoes' share on top. A body it fells falls then and there, one more in the one-blow streak and no
## crit's, and passes its own leftover on; felled with Dominoes' share in it, it passes that share on too.
func _take_carried() -> void:
	var dealt := _spilled + _carried
	var domino := _carried > 0.0
	_spilled = 0.0
	_carried = 0.0
	if dealt <= 0.0 or finished:
		return
	hp -= dealt
	enemy_hit.emit(maxf(hp, 0.0))
	if hp <= 0.0:
		_crit_kill = false
		_domino = domino
		_one_blow += 1
		_best("domino_streak", _one_blow)
		_kill()


func _finish(win: bool) -> void:
	finished = true
	victory = win
	phase = Phase.OVER
	# A step may have run the clock under nothing before the last death played out (`advance`).
	time_left = maxf(time_left, 0.0)
	if win:
		won.emit()
	else:
		lost.emit()


func _count(key: String, n := 1) -> void:
	tally[key] = int(tally.get(key, 0)) + n


## A streak's length, kept in `tally` only where it is the longest this fight has seen.
func _best(key: String, streak: int) -> void:
	tally[key] = maxi(int(tally.get(key, 0)), streak)


## How many of effect `id` are worn: two of one ring are two.
func _many(id: String) -> int:
	return int(_worn.get(id, 0))
