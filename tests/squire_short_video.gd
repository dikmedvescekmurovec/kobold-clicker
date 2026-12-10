extends "res://tests/short.gd"
## Short: everyone gets this by kill 120 (`shorts-scenarios.md` #69), the promised first unique: Squire's Blade falls
## somewhere in `Encounter.PROMISED`'s window for it. A farm run from a new player's first kill, each body one click,
## played fast with the ordinary drops along the way; at kill 90 back to speed, clicked on until the blade falls.

const ENV := "grass"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 90.0}
const FAST := 8.0
const SLOW_FROM := 90


func _run() -> void:
	var inventory: Inventory = await _open_main("squire")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	_earn_quietly()
	_no_banners()
	_fights_only()
	# A farm rolls each body as the last dies, at its own few points: rolled up front, the showcase's health
	# covers them all, and a click's overkill cannot chain through a row of fresh ones.
	var run := Encounter.farm(CELL, ENV)
	run.roster_rng.seed = WORLD_SEED
	for extra in int(Encounter.PROMISED[Encounter.UNIQUE][1]) + 10:
		run._append_enemy(run.roster_rng)
	var fight := _showcase(ENV, [], STATS, 0.9, 1, "morning", run)
	fight.promised = [Encounter.UNIQUE]
	fight.unique_rng.seed = WORLD_SEED
	var fell := [0]
	fight.loot_dropped.connect(func(index: int, item: Item) -> void:
		if item.rarity == ItemRarity.Rarity.UNIQUE:
			fell[0] = index + 1)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("everyone gets this\nby kill %d" % int(Encounter.PROMISED[Encounter.UNIQUE][1]), "")
	_play_at(FAST)
	while fight.kills() < SLOW_FROM and fell[0] == 0:
		await _click(0.02, 0.1)
	_play_at(1.0)
	_full_speed()
	_say("kill %d. it's coming.\ni can smell it" % fight.kills(), "")
	while fell[0] == 0:
		await _click(0.03, 0.22)
	_away()
	_say("", "")
	# Seconds of the Short, not of the unique's slowed-down game.
	await create_timer(2.2, true, false, true).timeout
	_say("kill %d. squire's blade.\nright on time" % fell[0], "")
	await create_timer(2.8, true, false, true).timeout
	await _end_card(whole)
	await _end()
