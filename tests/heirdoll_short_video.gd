extends "res://tests/short.gd"
## Short: my second kobold (`shorts-scenarios.md` #94), the heirloom doll: pieces kept from old worlds are worn on a
## second doll and count beside the hero's. The heirlooms page open, its doll empty; an heirloom put on it a cut
## (as each world thrown away left one), the corner's damage a second climbing. The payoff counts them and the gain.

const LEVEL := 40
const KEPT := [
	[Equipment.Socket.WEAPON, "Golden Greatsword"],
	[Equipment.Socket.AMULET, "Ruby Amulet"],
	[Equipment.Socket.RING_LEFT, "Gold Ring"],
	[Equipment.Socket.RING_RIGHT, "Opal Ring"],
	[Equipment.Socket.BOOTS, "Ranger's Boots"],
]


func _run() -> void:
	var inventory: Inventory = await _open_main("heirdoll")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	var stash := inventory.stash()
	stash.items.clear()
	for socket: Equipment.Socket in Equipment.Socket.values():
		stash.equipment.unequip(socket)
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var pieces: Array[Item] = []
	for spec: Array in KEPT:
		pieces.append(Item.rolled(spec[1], ItemRarity.Rarity.ELITE, rng, LEVEL))
	_earn_quietly()
	_no_banners()
	main._sync_character()
	_bare_map()
	main._show_corner(true)
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	main._on_heirlooms_pressed()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_keep_panel(Vector2(root.size.x / 2.0, 6.0))
	_away()
	caption_middle = 0.2
	await create_timer(0.4).timeout
	var start := _dps()

	_start()
	_say("my old worlds\nleft me gear", "")
	await create_timer(1.4).timeout
	for i in pieces.size():
		stash.equipment.equip(KEPT[i][0], pieces[i])
		main.heirloom_page.refresh()
		main._sync_character()
		await create_timer(0.9).timeout
		if i == 0:
			_say("one heirloom per\nworld i threw away", "")
		if i == 2:
			_say("", "")
	var gain := _dps() - start
	print("Damage a second %s -> %s" % [start, _dps()])
	_say("%d heirlooms, +%s a second.\nthanks, old me" % [pieces.size(), BigNumber.format(gain)], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
