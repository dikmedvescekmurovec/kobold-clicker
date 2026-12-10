extends "res://tests/short.gd"
## Short: a bag for my bag (`shorts-scenarios.md` #36). The bag full to its last square, a Masterwork Rucksack among
## the pieces; its square pressed and its Equip pressed as a player would, and the grid grows by the rucksack's
## squares at once; then pieces fill them. The payoff counts the squares gained.

const BAG := "Masterwork Rucksack"
const LEVEL := 30


func _run() -> void:
	var inventory: Inventory = await _open_main("bagbag")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	inventory.items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.unequip(Equipment.Socket.BAG)
	var rucksack := Item.rolled(BAG, ItemRarity.Rarity.COMMON, rng, LEVEL)
	var body := EnemyRoster.pick("forest", EnemyRoster.Tier.COMMON, rng)
	while inventory.items.size() < inventory.capacity() - 1:
		inventory.add(LootTable.roll(body, rng, true, LEVEL))
	inventory.add(rucksack)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	_bare_map()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.2
	await create_timer(0.4).timeout
	var before := inventory.capacity()

	_start()
	_say("bag full. solution:\nmore bag", "")
	await create_timer(1.0).timeout
	await _glide(_spot(rucksack), 0.5)
	await _click(0.06, 0.4)
	var equip := _button_in(main.bag_page, func(b: Button) -> bool: return b.text.begins_with("Equip"))
	if equip == null:
		push_error("No Equip on the rucksack's card")
	else:
		await _glide(equip.get_global_rect().get_center(), 0.4)
		await _click(0.06, 0.1)
	_say("", "")
	_away()
	var gained := inventory.capacity() - before
	print("Capacity %d -> %d" % [before, inventory.capacity()])
	await create_timer(1.2).timeout
	while inventory.items.size() < inventory.capacity():
		inventory.add(LootTable.roll(body, rng, true, LEVEL))
		main.bag_page.refresh()
		await create_timer(0.08).timeout
	_say("+%d squares. a bag\ninside a bag. genius" % gained, "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
