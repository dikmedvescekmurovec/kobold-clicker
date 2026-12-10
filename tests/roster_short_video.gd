extends "res://tests/short.gd"
## Short: which one are you? (`shorts-scenarios.md` #65). It opens on the characters page, every hero bought,
## then fast cuts: a hero a cut, each on its own ground and sky, felling a body with one click, its name and its place in the roster told; the last
## the Demon, held longer. Back on the page for the payoff.

## One a cut, in the roster's order so the count climbs; the last held, its count not told. Never the Hell
## Knight: a fight draws him too wide for an upright window, cut off at its left edge.
const HEROES := ["knight_1", "samurai", "karasu_tengu", "kitsune", "orc_warrior_green", "satyr_2",
		"skeleton_2", "red_werewolf", "huge_mushroom", "goblin_king", "demon_2"]
## [ground, sky], cycled.
const GROUNDS := [["grass", "morning"], ["desert", "noon"], ["forest", "golden"], ["ice", "alpine"],
		["mountains", "twilight"], ["dirt", "night"]]
const BEFORE_KILL := 0.12
const AFTER_KILL := 0.4


func _run() -> void:
	var inventory: Inventory = await _open_main("roster")
	inventory.level = 60
	for hero: String in Characters.ids():
		if hero != Characters.FIRST:
			inventory.owned_characters.append(hero)
	main._sync_character()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	main._toggle_left_page(main.roster_page)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.4).timeout

	_start()
	caption_middle = 0.12
	_say("i could be\nany of these", "")
	await create_timer(1.5).timeout
	main._close_left_pages()
	_fights_only()
	for i in HEROES.size():
		var ground: Array = GROUNDS[i % GROUNDS.size()]
		var fight := Encounter.for_tile(CELL, ground[0], "plain")
		fight.roster_rng.seed = WORLD_SEED + i
		fight.arm({"damage": fight.hp * 2.0, "attack_speed": 0.1, "spawn_speed": 60.0})
		_fight(fight, ground[0], "plain", 1 + i % CombatScene.AREA_LAYOUTS, ground[1], HEROES[i])
		# Cut in with the body already standing.
		while fight.phase != Encounter.Phase.WAITING:
			fight.advance(0.05)
		var last := i == HEROES.size() - 1
		if i == 0:
			caption_middle = 0.26
			_say("samurai? werewolf?\nthe mushroom??", "")
		elif i == HEROES.size() / 2:
			_say("", "")
		await process_frame
		_pointer = _enemy_spot()
		await create_timer(0.9 if last else BEFORE_KILL).timeout
		await _click(0.04, 0.0)
		await create_timer(0.9 if last else AFTER_KILL).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	combat.queue_free()
	combat = null
	main._combat = null
	main.map.show()
	main.inventory.character = HEROES[-1]
	main._toggle_left_page(main.roster_page)
	caption_middle = 0.12
	_say("%d heroes.\nsame greed" % Characters.ids().size(), "")
	await create_timer(2.4).timeout
	await _end_card(whole)
	await _end()
