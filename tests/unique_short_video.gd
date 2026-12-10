extends "res://tests/short.gd"
## Short: trash, trash, FINALLY (`shorts-scenarios.md` #9). One-click kills on a farm run, the pieces and the
## orb that fall shrugged at, then the Sage's Abacus off the last body: its beam, the slow motion and the
## collection log's banner, untold (the reveal), and the payoff over it. The rolls are the game's own, on seeds
## picked up front (`_drop_seeds`, `_unique_seed`), as the loot clip picks them.

const KILLS := 14
const PRIZE := "sages_abacus"
## How many bodies leave something before it: all but one a piece, that one an orb.
const TRASH := 4
## What is said of the `TRASH` finds, in turn: nothing but at the second.
const NOPES := ["", "keeping the socks\nanyway", "", ""]
## A late hero's finders, and bodies walking in quickly; slow auto-swings, so the clicks do the killing.
const HERO := {"drop_rate": 300.0, "item_rarity": 300.0, "spawn_speed": 60.0, "attack_speed": 0.3,
		"crit_chance": 25.0, "crit_damage": 150.0}
const SEEDS := 200000
const ENV := "forest"

var fight: Encounter
var _trashed := 0
## Whether the unique has fallen, which ends the clicking at once: its slow motion would stretch any wait.
var _finally := false


func _run() -> void:
	var inventory: Inventory = await _open_main("unique")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	# Deep enough that a few bodies' experience raises no "Level up" over the captions.
	inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_fights_only()
	fight = Encounter.farm(CELL, ENV)
	# Every body the Short fights drawn up front on a seeded generator, so the seeds below mean the same.
	fight.roster_rng.seed = WORLD_SEED
	fight.lineup.clear()
	fight.health.clear()
	while fight.lineup.size() < KILLS + 3:
		fight._append_enemy(fight.roster_rng)
	fight.hp = fight.health[0]
	fight.stone_drops = false
	fight.unlocked = UniqueTable.UNIQUES.keys()
	# A hand-built fight drops none until told how many kills to wait (`main._open_fight` tells it).
	fight.uniques_after = 0
	var stats := inventory.stats()
	stats.merge(HERO, true)
	stats["damage"] = Array(fight.health.slice(0, KILLS)).max() * 1.2
	fight.arm(stats)
	_fight(fight, ENV, "plain", 2, "golden")
	var seeds := _drop_seeds()
	fight.loot_rng.seed = seeds[0]
	fight.orb_rng.seed = seeds[1]
	fight.unique_rng.seed = _unique_seed()
	fight.crit_rng.seed = WORLD_SEED
	# The main scene's own answer to a drop, for the collection log's banner.
	fight.loot_dropped.connect(main._on_loot_dropped)
	fight.loot_dropped.connect(_on_find)
	fight.orb_dropped.connect(func(_index: int, _orb: String) -> void: _trash())
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await _standing(fight)
	var home := _enemy_spot()
	_pointer = home + Vector2(30, 40)

	_start()
	caption_middle = 0.26
	_say("fourteen kills.\nnothing good yet", "")
	await _glide(home, 0.3)
	var jitter := RandomNumberGenerator.new()
	jitter.seed = WORLD_SEED
	while not _finally:
		if fight.kills() > KILLS + 2:
			push_error("The unique never fell: the seeds no longer tell the story")
			break
		_pointer = home + Vector2(jitter.randf_range(-4, 4), jitter.randf_range(-4, 4)).round()
		await _click(0.04, 0.08)
	# Seconds of the Short, not of the unique's slowed-down game.
	await create_timer(3.6, true, false, true).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(whole)
	await _end()


func _on_find(_index: int, item: Item) -> void:
	if item.rarity != ItemRarity.Rarity.UNIQUE:
		_trash()
		return
	_finally = true
	_say("", "")
	_payoff.call_deferred(item)


## The payoff once the reveal has stood a beat, over the collection log's banner.
func _payoff(item: Item) -> void:
	await create_timer(0.9, true, false, true).timeout
	_tell(0.43, "caption", "%s.\nno idea what it does. love it" % item.display_name().to_lower())


func _trash() -> void:
	_say(NOPES[mini(_trashed, NOPES.size() - 1)], "")
	_trashed += 1


## The gear one body leaves, rolled as `Encounter._drop_gear` rolls it for a run with no curse or unique
## worn: a chance, and again for as long as it comes up, to `MOST_DROPS`.
func _gear(index: int, rng: RandomNumberGenerator) -> Array[Item]:
	var finds: Array[Item] = []
	var roll := func() -> Item:
		return LootTable.roll(fight.lineup[index], rng, false, fight._level(), fight._gear_rate(), fight.item_rarity)
	var dropped: Item = roll.call()
	while dropped != null:
		finds.append(dropped)
		dropped = null if finds.size() >= Encounter.MOST_DROPS else roll.call()
	return finds


## [loot seed, orb seed]: `TRASH` - 1 bodies leaving one piece each, a rare and an epic among them for the
## beams, and one more body an orb, every drop two or three bodies after the last.
func _drop_seeds() -> Array:
	var orb_at := {}
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var bodies: Array[int] = []
		for index in KILLS:
			if not OrbTable.roll(fight.lineup[index], rng, false, Encounter._lifted(fight.orb_find
					+ fight.drop_rate, 1.0), fight.walls_down).is_empty():
				bodies.append(index)
		if bodies.size() == 1 and not orb_at.has(bodies[0]):
			orb_at[bodies[0]] = candidate
			if orb_at.size() == KILLS:
				break
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var bodies: Array[int] = []
		var rarities: Array[int] = []
		for index in KILLS:
			var finds := _gear(index, rng)
			if not finds.is_empty():
				bodies.append(index)
				rarities.append_array(finds.map(func(item: Item) -> int: return item.rarity))
		if bodies.size() != TRASH - 1 or rarities.size() != bodies.size() \
				or not ItemRarity.Rarity.RARE in rarities or not ItemRarity.Rarity.ELITE in rarities:
			continue
		for orb: int in orb_at:
			if not orb in bodies and _even(bodies + [orb]):
				return [candidate, orb_at[orb]]
	push_error("No pair of seeds in %d tells the story" % SEEDS)
	return [0, 0]


func _even(bodies: Array) -> bool:
	var beats: Array = [-1] + bodies + [KILLS - 1]
	beats.sort()
	for i in beats.size() - 1:
		if beats[i + 1] - beats[i] < 2 or beats[i + 1] - beats[i] > 3:
			return false
	return true


## The seed whose first unique falls off the last body, and is `PRIZE`.
func _unique_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		for index in KILLS:
			var found := UniqueTable.roll(fight.lineup[index], fight.unlocked, rng, fight._level(),
					Encounter._lifted(fight.drop_rate, 1.0), false, fight.item_rarity)
			if found != null:
				if index == KILLS - 1 and found.unique == PRIZE:
					return candidate
				break
	push_error("No unique seed in %d drops %s off body %d" % [SEEDS, PRIZE, KILLS])
	return 0
