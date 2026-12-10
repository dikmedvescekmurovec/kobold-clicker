extends "res://tests/short.gd"
## Short: gold is damage (`shorts-scenarios.md` #19), the Hoardheart (+10% damage a digit of gold) worn with The
## Tithe (no ordinary gear, more gold). A fight the sword fights alone, the bag open over it, the gold just short of a new digit;
## each body's gold lands in the bag, and as the pile takes its next digit the fight is armed again and the
## corner's damage climbs. The payoff counts the digits and the Hoardheart's total.

const ENV := "forest"
const LEVEL := 30
## The sword alone: held upright a tap on the fight beside the open bag only shuts the bag.
const SWINGS := {"crit_chance": 0.0, "spawn_speed": 50.0, "attack_speed": 3.0}
## How far short of the next digit the pile starts, in bodies' gold.
const SHORT_BY := 2.5


func _run() -> void:
	var inventory: Inventory = await _open_main("hoard")
	inventory.level = LEVEL
	inventory.first_sword_taken = true
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.equip(Equipment.Socket.WEAPON, Item.rolled("Iron Sword", ItemRarity.Rarity.RARE, rng, LEVEL))
	inventory.equipment.equip(Equipment.Socket.RING_LEFT, Item.rolled_unique("hoardheart", rng, LEVEL))
	inventory.equipment.equip(Equipment.Socket.RING_RIGHT, Item.rolled_unique("the_tithe", rng, LEVEL))
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := Encounter.for_tile(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	_armed(fight, SWINGS)
	# A body's gold as this fight pays it, from a stand-in run of the same fight; the pile set that short.
	var purse := _purse()
	inventory.gold = pow(10.0, ceilf(log(purse * 40.0) / log(10.0))) - purse * SHORT_BY
	_armed(fight, SWINGS)
	_fight(fight, ENV, "plain", 2, "golden")
	main._let_bag_over()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.2
	var start_digits := inventory.gold_digits()
	fight.gold_dropped.connect(func(_index: int, amount: float) -> void:
		var was := inventory.gold_digits()
		inventory.gold += amount
		main.bag_page.refresh()
		if inventory.gold_digits() != was:
			_armed_again(fight))
	await _standing(fight)
	_away()
	print("Purse %s, pile %s" % [purse, inventory.gold])

	_start()
	_say("my ring\nloves money", "")
	var told := false
	while inventory.gold_digits() == start_digits:
		await process_frame
		if not told and fight.kills() >= 1:
			told = true
			_say("no gear drops. just\ngold. fine by me", "")
	await create_timer(0.6).timeout
	_say("%d-digit gold pile: +%d%%\ndamage. don't spend it" % [inventory.gold_digits(), roundi(inventory.hoard_more())], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


func _armed_again(fight: Encounter) -> void:
	var stats: Dictionary = main.inventory.stats()
	stats.merge(SWINGS, true)
	fight.arm(stats)
	main._show_damage()


## The gold one body of this fight's land pays the hero as worn, off a fight nobody sees.
func _purse() -> float:
	var trial := Encounter.for_tile(CELL, ENV)
	trial.wear(main.inventory.effects(), Achievements.ranks(main.inventory))
	trial.arm(main.inventory.stats())
	var paid := []
	trial.gold_dropped.connect(func(_index: int, amount: float) -> void: paid.append(amount))
	trial.start()
	for step in 2000:
		trial.advance(0.05)
		if trial.phase == Encounter.Phase.WAITING:
			trial.hit()
		if paid.size() >= 3:
			break
	return paid.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(paid.size(), 1.0)
