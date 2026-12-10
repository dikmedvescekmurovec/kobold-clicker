extends "res://tests/short.gd"
## Short: too weak to wear it (`shorts-scenarios.md` #55), attribute requirements and Giant's Leafwrap (the Cyclops's
## unique: every requirement met). A greatsword too heavy for the hero in the bag, its square pressed and its Equip
## grey with the reason; the Cyclops's last life in his lair clicked down and the Leafwrap falling; the Leafwrap put
## on, and the greatsword's Equip pressed. The payoff reads the damage a second with it on.

const LEVEL := 40
const BLADE := "Golden Greatsword"
const ENV := "desert"


func _run() -> void:
	var inventory: Inventory = await _open_main("leafwrap")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = 5
	inventory.items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var blade := Item.rolled(BLADE, ItemRarity.Rarity.ELITE, rng, LEVEL)
	inventory.add(blade)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	var why := inventory.why_not_equip(blade, Equipment.Socket.WEAPON)
	print("Refused: '%s'" % why)
	_bare_map()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.2
	await create_timer(0.4).timeout

	_start()
	_say("this piece says i'm\ntoo weak. rude", "")
	await _glide(_spot(blade), 0.5)
	await _click(0.06, 0.3)
	var equip := _button_in(main.bag_page, func(b: Button) -> bool: return b.text.begins_with("Equip"))
	if equip != null:
		await _glide(equip.get_global_rect().get_center(), 0.4)
		await _click(0.06, 0.2)
	await create_timer(1.0).timeout
	_shut_pages()
	_fights_only()
	var lair := Encounter.for_lair(CELL, ENV, EnemyRoster.LAIRS[ENV], MapBuilder.LAIR_LIVES - 1)
	var wrap := [null]
	lair = _showcase(ENV, [], {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0}, 8.0, 2, "golden", lair)
	lair.loot_dropped.connect(func(_index: int, item: Item) -> void: wrap[0] = item)
	_say("the cyclops\nhad a fix", "")
	await _standing(lair)
	_pointer = _enemy_spot()
	await _click_out(lair, 0.08)
	_away()
	await create_timer(2.2, true, false, true).timeout
	_say("", "")
	var leafwrap: Item = wrap[0]
	if leafwrap == null or leafwrap.unique != "giants_leafwrap":
		push_error("The Cyclops left no Leafwrap: %s" % leafwrap)
		leafwrap = Item.rolled_unique("giants_leafwrap", rng, LEVEL)
	_leave_fight()
	_bare_map()
	inventory.equipment.equip(Equipment.Socket.BAG, leafwrap)
	main._sync_character()
	await _open_bag()
	await create_timer(0.3).timeout
	await _glide(_spot(blade), 0.4)
	await _click(0.06, 0.3)
	equip = _button_in(main.bag_page, func(b: Button) -> bool: return b.text.begins_with("Equip"))
	if equip != null:
		await _glide(equip.get_global_rect().get_center(), 0.4)
		await _click(0.06, 0.2)
	_away()
	await create_timer(0.6).timeout
	print("Worn: %s" % inventory.equipment.item_at(Equipment.Socket.WEAPON))
	_say("giant's leafwrap. %s a\nsecond. who's weak now" % BigNumber.format(_dps()), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
