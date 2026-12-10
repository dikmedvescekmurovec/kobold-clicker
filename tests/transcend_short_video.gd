extends "res://tests/short.gd"
## Short: I deleted everything (`shorts-scenarios.md` #6). The level 60 hero in full epic gear, the black screen of a
## transcension fading in over it untold (the reveal), then a new world where the hero, an heirloom's damage and a
## grown tree, fells each body as it walks in: the payoff the panel's damage a second.

## What the hero wears, all of it epic: [base, socket].
const GEAR := [
	["Masterwork Greatsword", Equipment.Socket.WEAPON], ["Emerald Amulet", Equipment.Socket.AMULET],
	["Masterwork Rucksack", Equipment.Socket.BAG], ["Opal Ring", Equipment.Socket.RING_LEFT],
	["Pearl Ring", Equipment.Socket.RING_RIGHT], ["Masterwork Boots", Equipment.Socket.BOOTS],
]
## The bag's, around it.
const CARRIED := ["Golden Greatsword", "Ruby Amulet", "Shadow Boots", "Gold Ring", "Travel Satchel",
		"Steel Zweihander", "Jade Ring", "Golden Sword"]
const LEVEL := 60
## The new world's hero: an heirloom's damage and a grown tree's speed.
## Its damage `STRONGER` times the old hero's a click.
const NEW_WORLD := {"attack_speed": 2.5, "spawn_speed": 60.0}
const STRONGER := 6.0


func _run() -> void:
	var inventory: Inventory = await _open_main("transcend")
	inventory.level = LEVEL
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# Worn as the doll shows it, with no attribute asked: the Short is a picture of a late hero.
	for piece: Array in GEAR:
		inventory.equipment.equip(piece[1], Item.rolled(piece[0], ItemRarity.Rarity.ELITE, rng, LEVEL))
	for base: String in CARRIED:
		inventory.add(Item.rolled(base, ItemRarity.Rarity.ELITE if rng.randf() < 0.6 else ItemRarity.Rarity.RARE,
				rng, LEVEL - rng.randi_range(0, 8)))
	_earn_quietly()
	main._sync_character()
	main._on_bag_pressed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.4).timeout

	# Over the bag page's top, clear of the doll's middle.
	caption_middle = 0.2

	_start()
	_say("level 60.\nthrowing it all away", "")
	await create_timer(2.0).timeout
	_say("", "")
	var black := TranscendPage.new(inventory, main.ui_scale)
	main._ui_layer.add_child(black)
	await create_timer(TranscendPage.FADE + 1.2).timeout

	# A new world: its first land, the hero kept only the heirloom and the tree; every swing felling the body
	# out and its leftover each body after it as it stands.
	black.queue_free()
	main._show_damage()
	var stats := NEW_WORLD.duplicate()
	stats["damage"] = main._character._per_click * STRONGER
	# Closed with no slide: the slide is a picture of the page's patch of screen, the black page and all.
	Settings.animations = Settings.Anim.NONE
	main._close_left_pages()
	Settings.animations = Settings.Anim.DEFAULT
	_fights_only()
	var fight := Encounter.farm(Vector2i(2, 0), "grass")
	fight.roster_rng.seed = WORLD_SEED
	fight.arm(stats)
	_fight(fight, "grass", "plain", 3, "morning", Characters.FIRST, Vector2i(2, 0))
	caption_middle = 0.26
	_say("new world.\nsame greedy kobold", "")
	await _standing(fight)
	var spot := _enemy_spot()
	_pointer = spot + Vector2(30, 40)
	await _glide(spot, 0.25)
	# Clicked on for as long as the card is read: the leftover fells every body as it stands, so none waits.
	for click in 9:
		await _click(0.04, 0.25)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	main._show_damage()
	_say("%s a second.\nshould've done it sooner" % BigNumber.format(main._character._per_second), "")
	print("Kills in the new world: %d" % fight.kills())
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()
