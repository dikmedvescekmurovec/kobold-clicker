extends "res://tests/short.gd"
## Short: sell all (`shorts-scenarios.md` #44). The bag filled with ordinary pieces of one level (rolled as the land's
## bodies drop them), the hero stood in the nearest town that buys gear; its level's Sell mark pressed and the
## question answered Sell, as a player would. The payoff counts the pieces and the gold they fetched.

const LEVEL := 12
const PIECES := 30


func _run() -> void:
	var inventory: Inventory = await _open_main("sell")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = 30
	inventory.items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var body := EnemyRoster.pick("grass", EnemyRoster.Tier.COMMON, rng)
	while inventory.items.size() < mini(PIECES, inventory.capacity()):
		var piece := LootTable.roll(body, rng, true, LEVEL)
		if piece.rarity != ItemRarity.Rarity.UNIQUE:
			piece.level = LEVEL
			inventory.add(piece)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	var town := _town_with(TownServices.GEAR)
	await _enter_town(town)
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	var tab := _button_in(main.town_page, func(b: Button) -> bool:
		return b.tooltip_text == TownServices.label(TownServices.GEAR))
	if tab != null:
		tab.pressed.emit()
	_pointer = Vector2(root.size) * Vector2(0.8, 0.6)
	caption_middle = 0.5
	await create_timer(0.5).timeout
	var sell := _button_in(main.bag_page, func(b: Button) -> bool: return b.tooltip_text.begins_with("Sell "))
	if sell == null:
		push_error("No Sell mark in the bag")
	var held := inventory.items.size()
	var gold := inventory.gold

	_start()
	_say("this is all junk.\nvaluable junk", "")
	await create_timer(1.2).timeout
	await _glide(sell.get_global_rect().get_center(), 0.5)
	await _click(0.06, 0.4)
	var yes := _button_in(root, func(b: Button) -> bool: return b.text == "Sell")
	if yes != null:
		await _glide(yes.get_global_rect().get_center(), 0.35)
		await _click(0.06, 0.2)
	_say("", "")
	_away()
	await create_timer(1.4).timeout
	print("Sold %d pieces for %s" % [held - inventory.items.size(), inventory.gold - gold])
	_say("%d pieces of junk, %s gold.\nbye, junk" % [held - inventory.items.size(),
			BigNumber.format(inventory.gold - gold)], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
