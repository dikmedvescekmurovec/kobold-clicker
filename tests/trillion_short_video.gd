extends "res://tests/short.gd"
## Short: what comes after a trillion? (`shorts-scenarios.md` #12). One click a cut, a hero and a ground a cut,
## each blow a thousandfold the last's, so the floating number climbs through `BigNumber.SUFFIXES` from K to Dc;
## the payoff the last blow, as the game wrote it.

## The blows, one a cut: three figures and a name each, a name a cut.
const BLOWS := [1.23e5, 4.56e6, 7.89e9, 1.11e12, 2.34e15, 5.67e18, 8.9e21, 3.21e24, 6.54e27, 9.87e30, 4.2e34]
const HEROES := ["knight_1", "samurai", "karasu_tengu", "kitsune", "orc_warrior_green", "satyr_2",
		"skeleton_2", "red_werewolf", "huge_mushroom", "goblin_king", "demon_2"]
const GROUNDS := [["grass", "morning"], ["desert", "noon"], ["forest", "golden"], ["ice", "alpine"],
		["mountains", "twilight"], ["dirt", "night"]]
const CUT := 0.8


func _run() -> void:
	var inventory: Inventory = await _open_main("trillion")
	inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var view := Rect2()
	for i in BLOWS.size():
		var ground: Array = GROUNDS[i % GROUNDS.size()]
		var fight := Encounter.for_tile(CELL, ground[0], "plain")
		fight.roster_rng.seed = WORLD_SEED + i
		fight.arm({"damage": BLOWS[i], "attack_speed": 0.1, "crit_chance": 0.0})
		_fight(fight, ground[0], "plain", 1 + i % CombatScene.AREA_LAYOUTS, ground[1], HEROES[i])
		while fight.phase != Encounter.Phase.WAITING:
			fight.advance(0.05)
		# A body that takes the blow and stands, so the number floats off it and nothing else happens.
		fight.health[fight.index] = BLOWS[i] * 3.0
		fight.hp = fight.health[fight.index]
		await process_frame
		if i == 0:
			var spot := _enemy_spot()
			view = Rect2(Vector2(spot.x - 20.0 - FRAME.x / 2.0, spot.y - FRAME.y * 0.62).round(), FRAME)
			view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
			_show(view)
			_pointer = spot + Vector2(20, 30)
			caption_middle = 0.24
			_start()
			_say("what comes after\na trillion?", "")
		elif i == 4:
			_say("qa? qi?\nwho names these", "")
		elif i == 8:
			_say("", "")
		_pointer = _enemy_spot()
		await create_timer(0.12).timeout
		await _click(0.04, 0.0)
		await create_timer(CUT if i < BLOWS.size() - 1 else 0.5).timeout
	_away()
	_say("%s. i've run out\nof fingers" % BigNumber.format(BLOWS[-1]).to_lower(), "")
	await create_timer(2.6).timeout
	await _end_card(view)
	await _end()
