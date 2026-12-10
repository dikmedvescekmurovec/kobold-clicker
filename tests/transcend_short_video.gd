extends "res://tests/short.gd"
## Short: the prestige reset. It opens on the black screen of a transcension ("I DELETED EVERYTHING."), goes
## back to the level 60 hero in full epic gear, the black screen fading in over it, then a new world, where
## the hero, carrying an heirloom and a grown tree, drops each body with one click.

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
const KILLS := 7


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
	# The black screen up and its star chart drawn before the Short starts: the hook.
	var black := TranscendPage.new(inventory, main.ui_scale)
	main._ui_layer.add_child(black)
	await create_timer(TranscendPage.FADE + 0.4).timeout

	_start()
	_say("I DELETED\nEVERYTHING.", "")
	await create_timer(1.8).timeout
	black.queue_free()
	_say("LEVEL %d." % LEVEL, "ALL MY GEAR")
	await create_timer(1.6).timeout
	_say("...TRANSCEND.", "")
	black = TranscendPage.new(inventory, main.ui_scale)
	main._ui_layer.add_child(black)
	await create_timer(TranscendPage.FADE + 0.6).timeout
	_say("GONE.", "")
	await create_timer(0.9).timeout

	# A new world: its first land, the hero kept only the heirloom and the tree.
	black.queue_free()
	main._close_left_pages()
	_fights_only()
	var fight := Encounter.farm(Vector2i(2, 0), "grass")
	fight.roster_rng.seed = WORLD_SEED
	fight.arm({"damage": 1e9, "attack_speed": 0.1, "spawn_speed": 60.0})
	_fight(fight, "grass", "plain", 3, "morning", Characters.FIRST, Vector2i(2, 0))
	_say("NEW WORLD.", "")
	await _standing(fight)
	var spot := _enemy_spot()
	_pointer = spot + Vector2(30, 40)
	await _glide(spot, 0.25)
	_say("BUT NOW...", "")
	while fight.kills() < KILLS:
		await _standing(fight)
		# Each click the standing body's health to the point: a bigger one would carry its overkill through
		# every body after it (`Encounter._take_carried`), none would stand to be clicked and the Short hung.
		fight.arm({"damage": fight.hp - Encounter.BARE_DAMAGE, "attack_speed": 0.1, "spawn_speed": 60.0})
		await _click(0.04, 0.05)
		if fight.kills() == 2:
			_say("ONE CLICK", "EACH")
	await create_timer(0.8).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(whole)
	await _end()
