extends "res://tests/short.gd"
## Short: guess the damage (`shorts-scenarios.md` #43). A close-up on the doll, bare but for a sword, and good gear in
## the bag Shift-clicked on a piece a cut, the corner's damage hidden all the while; then the corner shown over the
## doll (the reveal, told nothing) and the payoff reads its damage a second.

const LEVEL := 40
const GEAR := ["Steel Stiletto", "Steel Main-Gauche", "Ruby Amulet", "Gold Ring", "Opal Ring", "Leather Boots",
		"Travel Satchel"]
const AMULET := 2


func _run() -> void:
	var inventory: Inventory = await _open_main("guess")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	inventory.items.clear()
	for socket: Equipment.Socket in Equipment.Socket.values():
		inventory.equipment.unequip(socket)
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var pieces: Array[Item] = []
	for base: String in GEAR:
		var piece := Item.rolled(base, ItemRarity.Rarity.ELITE, rng, LEVEL)
		inventory.add(piece)
		pieces.append(piece)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	main._on_bag_pressed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.4).timeout
	var doll := Rect2()
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.is_visible_in_tree() and slot.item == null and slot.get_parent() is Doll:
			var rect := slot.get_global_rect()
			doll = rect if doll.size == Vector2.ZERO else doll.merge(rect)
	if doll.size == Vector2.ZERO:
		doll = Rect2(Vector2(root.size) * 0.25, Vector2(root.size) * 0.5)
	var view := Rect2((doll.get_center().x - CLOSEUP.x / 2.0) as int, (doll.position.y - 110.0) as int,
			CLOSEUP.x, CLOSEUP.y)
	view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
	var shown := [false]
	# Read through `main`, never captured: a captured node freed at the end logs an error every frame.
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if is_instance_valid(main):
			var panel: CharacterPanel = main._character
			panel.visible = shown[0]
			main._strip.hide()
			panel.position = (Vector2(view.get_center().x - panel.size.x * panel.scale.x / 2.0, doll.position.y - 48.0)
					).round())
	caption_middle = 0.13
	_away()

	_start()
	_close_up(view)
	_say("guess my damage.\ngo", "")
	for i in pieces.size():
		await _glide(_spot(pieces[i]), 0.3)
		await _click(0.06, 0.1, MOUSE_BUTTON_LEFT, true)
		await create_timer(0.7).timeout
		if i == 1:
			_say("", "")
		if i == AMULET:
			_say("the amulet looks\nexpensive. that helps", "")
		if i == AMULET + 2:
			_say("", "")
	_away()
	await create_timer(0.5).timeout
	shown[0] = true
	var dps := _dps()
	print("Damage a second: %s, worn %d" % [dps, inventory.equipment.items().size()])
	await create_timer(1.2).timeout
	_say("%s a second.\ndid you guess higher?" % BigNumber.format(dps), "")
	await create_timer(2.8).timeout
	await _end_card(view)
	await _end()
