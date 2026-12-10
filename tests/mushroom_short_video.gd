extends "res://tests/short.gd"
## Short: I'm a mushroom (`shorts-scenarios.md` #35). The kobold a moment in a fight, then the heroes page, the Huge
## Mushroom's square and Select pressed as a player would; the mushroom then fights the Huge Knight's last life in
## his lair with the save's own gear, the sword alone. The payoff is the corner's damage a second.

const HERO := "huge_mushroom"
const ENV := "grass"
const LEVEL := 40
const SWINGS := {"spawn_speed": 60.0, "attack_speed": 2.5}


func _run() -> void:
	var inventory: Inventory = await _open_main("mushroom")
	inventory.level = LEVEL
	inventory.first_sword_taken = true
	inventory.owned_characters.append(HERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.equip(Equipment.Socket.WEAPON, Item.rolled("Iron Mace", ItemRarity.Rarity.RARE, rng, LEVEL))
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _armed(Encounter.for_tile(CELL, ENV), SWINGS)
	_fight(fight, ENV, "plain", 1, "morning")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(fight)

	_start()
	_say("i could be anyone.\ni picked mushroom", "")
	await create_timer(1.4).timeout
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	main._toggle_left_page(main.roster_page)
	var page: RosterPage = main.roster_page
	await create_timer(0.4).timeout
	var square: Control = page._grid.get_node(HERO)
	var up := square.get_parent()
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(square)
	await process_frame
	await _glide(square.get_global_rect().get_center(), 0.5)
	await _click(0.05, 0.3)
	await _glide(page._deed.get_global_rect().get_center(), 0.4)
	await _click(0.05, 0.4)
	_away()
	_shut_pages()
	_say("a mushroom with\na grudge", "")
	var lair := _armed(Encounter.for_lair(CELL, ENV, EnemyRoster.LAIRS[ENV], MapBuilder.LAIR_LIVES - 1), SWINGS)
	var blow := lair.average_blow(true) * lair.attack_speed
	for i in lair.health.size():
		lair.health[i] = blow * 6.0
	lair.hp = lair.health[0]
	_fight(lair, ENV, "plain", 2, "golden", inventory.character)
	await _standing(lair)
	var dps := _dps()
	while not lair.finished:
		await process_frame
	_say("%s a second.\nrespect the fungus" % BigNumber.format(dps), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
