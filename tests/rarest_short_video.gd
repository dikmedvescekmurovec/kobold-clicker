extends "res://tests/short.gd"
## Short: the rarest line in the game (`shorts-scenarios.md` #22), +1 Attack Speed on a weapon. A bag of rare
## swords hovered one card after another, the last holding the line; it is worn and the next fight shows the
## sword swinging faster. The swords are rolled in order off one seed, the run of them ending on the first with
## the line.

const LEVEL := 20
const BASE := "Iron Sword"
## How many swords the bag shows, the last the one with the line.
const SHOWN := 16
const LINE := "added_attack_speed"

var found_on := 0


func _run() -> void:
	var inventory: Inventory = await _open_main("rarest")
	inventory.level = LEVEL
	inventory.first_sword_taken = true
	var swords := _swords()
	var rolls := found_on
	var found: Item = swords[-1]
	for sword in swords:
		inventory.add(sword)
	main._sync_character()
	_earn_quietly()
	_no_banners()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	# The bag and the cards beside it, at the window's foot, a third bigger.
	var bag: Rect2 = main.bag_page.get_global_rect()
	_close_up(Rect2(Vector2(clampf(bag.get_center().x - FRAME.x / 2.0, 0.0, root.size.x - FRAME.x),
			root.size.y - FRAME.y).round(), FRAME), false)
	_pointer = _spot(swords[0]) + Vector2(0, 30)
	caption_middle = 0.1
	await create_timer(0.3).timeout

	_start()
	_say("one line is rarer\nthan the rest", "")
	for i in swords.size():
		if i == 4:
			_say("i will check every\nsword in this world", "")
		if i == SHOWN - 4:
			_say("", "")
		await _glide(_spot(swords[i]), 0.08)
		await _card_up()
		await create_timer(0.12 if i < swords.size() - 1 else 1.6).timeout
	_say("+1 attack speed.\nsword %d. i'm not crying" % rolls, "")
	await create_timer(1.4).timeout
	_away()
	inventory.equipment.equip(Equipment.Socket.WEAPON, found)
	inventory.items.erase(found)
	_shut_pages()
	_fights_only()
	var fight := Encounter.for_tile(CELL, "forest")
	fight.roster_rng.seed = WORLD_SEED
	_armed(fight)
	_fight(fight, "forest", "plain", 1, "noon")
	_close_up(whole, false)
	caption_middle = 0.26
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


## `SHOWN` rare swords rolled off one seed in a row, the last the first with `LINE` and the rest without it.
func _swords() -> Array[Item]:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var rolled: Array[Item] = []
	for roll in 5000:
		var sword := Item.rolled(BASE, ItemRarity.Rarity.RARE, rng, LEVEL)
		rolled.append(sword)
		if sword.mods.any(func(mod: Dictionary) -> bool: return mod["id"] == LINE):
			found_on = rolled.size()
			print("The line on roll %d" % found_on)
			break
	return rolled.slice(maxi(rolled.size() - SHOWN, 0))
