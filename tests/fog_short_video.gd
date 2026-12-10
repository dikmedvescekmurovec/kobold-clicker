extends "res://tests/short.gd"
## Short: uniques in the dark (`shorts-scenarios.md` #72), the Thick Fog curse: less sight, four times the chance of a
## unique. A farm run under the night sky with the curse on, every unique unlocked, a body a click, played fast; the
## gold beams that fall are counted, and the payoff says how many came in the run.

const ENV := "forest"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 90.0, "drop_rate": 200.0}
const BODIES := 160
const FAST := 6.0


func _run() -> void:
	var inventory: Inventory = await _open_main("fog")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	_earn_quietly()
	_no_banners()
	_fights_only()
	var run := Encounter.farm(CELL, ENV)
	run.roster_rng.seed = WORLD_SEED
	for extra in BODIES:
		run._append_enemy(run.roster_rng)
	var fight := _showcase(ENV, [Curses.effect(Curses.THICK_FOG)], STATS, 0.9, 3, "night", run)
	fight.unlocked = UniqueTable.UNIQUES.keys()
	fight.uniques_after = 0
	fight.unique_rng.seed = WORLD_SEED
	var found := [0]
	fight.loot_dropped.connect(func(_index: int, item: Item) -> void:
		if item.rarity == ItemRarity.Rarity.UNIQUE:
			found[0] += 1)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("can't see a thing.\nthrilled", "")
	_play_at(FAST)
	while fight.kills() < BODIES - 5:
		await _click(0.02, 0.1)
		if fight.kills() == 40:
			_say("the good stuff\nhides in the dark", "")
		if fight.kills() == 90:
			_say("", "")
	_play_at(1.0)
	_full_speed()
	_away()
	print("Uniques: %d in %d kills" % [found[0], fight.kills()])
	await create_timer(0.8, true, false, true).timeout
	_say("%d uniques in one run.\nwho needs eyes" % found[0], "")
	await create_timer(2.8, true, false, true).timeout
	await _end_card(whole)
	await _end()
