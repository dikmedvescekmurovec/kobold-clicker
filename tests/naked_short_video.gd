extends "res://tests/short.gd"
## Short: stronger naked (`shorts-scenarios.md` #3). A hero in plain gear wearing the Ascetic's Cord, every
## other piece Shift-clicked off the doll a cut each, the corner's damage a second climbing with each empty slot
## (the cord's "more", `Encounter`'s `ascetic`); the payoff the damage with the cord alone, read off the panel.
## The gear is commons a few levels under the hero's, so each piece is worth less than the slot it frees.

const LEVEL := 30
## The cord's rank: its "more" a slot at IV, so an empty doll is worth showing (an achievement raises it).
const CORD_RANK := 4
## Worn besides the cord, taken off in this order: plain commons a few levels in. The sword stays on: bare
## hands do not swing, and the corner's damage a second would read 0.
const GEAR := [
	[Equipment.Socket.OFFHAND, "Wooden Shield"],
	[Equipment.Socket.BAG, "Belt Pouch"],
	[Equipment.Socket.RING_LEFT, "Gold Ring"],
	[Equipment.Socket.RING_RIGHT, "Opal Ring"],
	[Equipment.Socket.BOOTS, "Leather Boots"],
]
const GEAR_LEVEL := 3


func _run() -> void:
	var inventory: Inventory = await _open_main("naked")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var cord := Item.rolled_unique("ascetics_cord", rng, LEVEL)
	inventory.equipment.equip(Equipment.Socket.AMULET, cord)
	inventory.equipment.equip(Equipment.Socket.WEAPON,
			Item.rolled("Golden Sword", ItemRarity.Rarity.RARE, rng, LEVEL))
	var pieces: Array[Item] = []
	for spec: Array in GEAR:
		var piece := Item.rolled(spec[1], ItemRarity.Rarity.COMMON, rng, GEAR_LEVEL)
		inventory.equipment.equip(spec[0], piece)
		pieces.append(piece)
	inventory.achievements["ascetics_cord"] = CORD_RANK
	_earn_quietly()
	main._sync_character()
	main._on_bag_pressed()
	main._show_damage()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	# The steps the Short will show, read before it, each piece off in turn and back on.
	var planned := [_dps()]
	for spec: Array in GEAR:
		inventory.equipment.unequip(spec[0])
		main._show_damage()
		planned.append(_dps())
	for i in GEAR.size():
		inventory.equipment.equip(GEAR[i][0], pieces[i])
	main._show_damage()
	print("Planned damage a second: ", planned)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.4).timeout
	# A 6x close-up on the doll, the corner's damage stood just over it, where it reads; the captions over both.
	var doll := Rect2()
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.is_visible_in_tree() and (slot.item == cord or slot.item in pieces):
			var rect := slot.get_global_rect()
			doll = rect if doll.size == Vector2.ZERO else doll.merge(rect)
	var view := Rect2((doll.get_center().x - CLOSEUP.x / 2.0) as int, (doll.position.y - 120.0) as int,
			CLOSEUP.x, CLOSEUP.y)
	view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
	# Read through `main`, never captured: a captured node freed at the end logs an error every frame.
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if is_instance_valid(main):
			var panel: CharacterPanel = main._character
			# Upright, a page up hides it for a strip along the top (`main._place_character`).
			panel.show()
			main._strip.hide()
			panel.position = (Vector2(view.get_center().x - panel.size.x * panel.scale.x / 2.0, doll.position.y - 48.0)
					).round())
	caption_middle = 0.13
	# Over the map beside the doll, hovering nothing.
	_pointer = Vector2(view.end.x - 12.0, doll.position.y - 70.0)
	var steps := [_dps()]
	await create_timer(0.3).timeout

	_start()
	_close_up(view)
	_say("the cord says\nlose the clothes", "")
	await create_timer(1.6).timeout
	for i in pieces.size():
		await _glide(_spot(pieces[i]), 0.35)
		await _click(0.06, 0.1, MOUSE_BUTTON_LEFT, true)
		main._show_damage()
		await create_timer(0.95).timeout
		steps.append(_dps())
		if i == 1:
			_say("don't look", "")
		elif i == 3:
			# The reveal: the last pieces come off untold.
			_say("", "")
	print("Damage a second, full gear to the cord alone: ", steps)
	if steps[-1] <= steps[0]:
		push_error("The cord alone is not stronger: %s" % steps)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.3).timeout
	_say("%s a second.\nit's cold" % BigNumber.format(steps[-1]), "")
	await create_timer(2.8).timeout
	await _end_card(view)
	await _end()


func _dps() -> float:
	return main._character._per_second


## Where `piece`'s square stands, in the bag or on the doll.
func _spot(piece: Item) -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == piece and slot.is_visible_in_tree():
			return slot.get_global_rect().get_center()
	push_error("%s is not shown" % piece.display_name())
	return Vector2.ZERO
