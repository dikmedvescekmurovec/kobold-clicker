extends "res://tests/short.gd"
## Short: every loot beam (`shorts-scenarios.md` #45), one drop of each rarity, worst to best, the unique last in
## its slow motion. The drops are the dev option "even loot" (`Encounter.even_loot`: a body leaves a find one time
## in three, every rarity alike); before each killing click the loot generator is seeded with one that rolls a find
## of the next rarity, picked up front (`_seed_for`). The payoff names the unique that fell.

const ENV := "grass"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 60.0}
const SEEDS := 100000


func _run() -> void:
	var inventory: Inventory = await _open_main("beams")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, [], STATS, 0.9, 1, "golden")
	fight.even_loot = true
	fight.unlocked = UniqueTable.UNIQUES.keys()
	fight.uniques_after = 0
	fight.orb_find = 0.0
	var found: Array[Item] = []
	fight.loot_dropped.connect(func(_index: int, item: Item) -> void: found.append(item))
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("waiting for the\ngold one", "")
	for rarity in range(ItemRarity.Rarity.COMMON, ItemRarity.Rarity.UNIQUE + 1):
		await _standing(fight)
		_pointer = _enemy_spot()
		fight.loot_rng.seed = _seed_for(rarity)
		await _click(0.03, 0.1)
		if rarity == ItemRarity.Rarity.UNCOMMON:
			_say("not gold...\nnot gold...", "")
		if rarity == ItemRarity.Rarity.ELITE:
			_say("", "")
		if rarity < ItemRarity.Rarity.UNIQUE:
			await create_timer(1.6).timeout
	_away()
	print("Found: ", found.map(func(item: Item) -> String: return "%s %d" % [item.display_name(), item.rarity]))
	# Seconds of the Short, not of the unique's slowed-down game.
	await create_timer(2.6, true, false, true).timeout
	var unique := found.back() as Item
	_say("%s. gold.\nfinally" % unique.display_name().to_lower(), "")
	await create_timer(2.8, true, false, true).timeout
	await _end_card(whole)
	await _end()


## A seed whose generator gives a find, of `rarity`, as the even loot rolls one.
func _seed_for(rarity: int) -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		if rng.randf() < Encounter.EVEN_LOOT_CHANCE \
				and rng.randi_range(ItemRarity.Rarity.COMMON, ItemRarity.Rarity.UNIQUE) == rarity:
			return candidate
	push_error("No seed rolls rarity %d" % rarity)
	return 0
