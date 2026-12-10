extends "res://tests/short.gd"
## Short: it might break (`shorts-scenarios.md` #4). The hero's sword held up to the start town's smith and
## Upgrade pressed a blow at a time, each a level, until the hammer breaks it (`Blacksmith.BREAK_CHANCE`), told
## nothing (the reveal); the payoff the level it broke at. The break is the game's own draw on the smith's
## generator, seeded up front (`_break_seed`) so the sword lasts `BLOWS` blows and breaks on the next.

## Blows the sword survives before the one that breaks it.
const BLOWS := 6
const SEEDS := 200000
## The land the counter's cap is read off: two walls out, as deep as the scratch save has gone. The start town's
## own cap (its circle's) is a few levels, too few to hammer at.
const DEEP := Vector2i((MapBuilder.START_LAND_RADIUS + 3 + 2 * MapBuilder.WALL_STEP) * Chart.CELL_TILES, 0)


func _run() -> void:
	var inventory: Inventory = await _open_main("smith")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = 30
	var view: MapBuilder = main.view
	var map: HexMap = main.map
	var town := _smith_town(view)
	var cap := MapBuilder.circle_level(DEEP)
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# Low enough that every blow but the last is a level, and the cap is never what stops it.
	var sword := Item.rolled("Steel Sword", ItemRarity.Rarity.ELITE, rng, maxi(1, cap - BLOWS - 3))
	# Carried: in a town the doll is a tab of the bag's, and the bag is what stands open.
	inventory.add(sword)
	inventory.gold = 1e12
	_earn_quietly()
	main._sync_character()
	print("Town %s, cap %d, sword level %d, player at %s" % [town, cap, sword.level, view.player_cell])
	await _put_down(view, town)
	map.select_cell(town)
	main._on_tile_clicked(town, map.get_tile_info(town))
	main._on_town_pressed()
	var page: TownPage = main.town_page
	page._cell = DEEP
	page._smith_rng.seed = _break_seed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.5).timeout
	var tab := _button_with(func(b: Button) -> bool: return b.tooltip_text == TownServices.label(TownServices.SMITH))
	_pointer = Vector2(root.size) * Vector2(0.8, 0.45)
	# The smith's counter and the sword open on it before the Short: it opens on "Break 5%" and Upgrade.
	await _glide(tab.get_global_rect().get_center(), 0.2)
	await _click(0.06, 0.15)
	await _glide(_spot(sword), 0.2)
	await _click(0.06, 0.25)
	# 4x on the counter, its foot the window's; the captions in the bag's empty squares over it.
	var counter := page._panel.get_global_rect()
	var shot := Rect2(roundf(counter.get_center().x - FRAME.x / 2.0), roundf(counter.end.y - FRAME.y), FRAME.x,
			FRAME.y)
	shot.position = shot.position.clamp(Vector2.ZERO, Vector2(root.size) - shot.size)
	caption_middle = 0.17
	var up := _upgrade()
	_pointer = up.get_global_rect().get_center() + Vector2(30, -40)
	await create_timer(0.3).timeout

	_start()
	_close_up(shot, false)
	_say("5% chance it breaks.\ntiny number", "")
	await create_timer(0.6).timeout
	var blows := 0
	while not sword.broken:
		if blows > BLOWS + 1:
			push_error("The sword never broke")
			break
		up = _upgrade()
		if up == null:
			push_error("No Upgrade to press at level %d" % sword.level)
			break
		await _glide(up.get_global_rect().get_center(), 0.2 if blows > 0 else 0.35)
		await _click(0.06, 0.1)
		blows += 1
		if blows == 3:
			_say("just one more", "")
		elif blows == BLOWS:
			_say("", "")
		await create_timer(0.75).timeout
	print("Broke at level %d after %d blows" % [sword.level, blows])
	await create_timer(0.9).timeout
	_say("level %d.\nit was a good sword" % sword.level, "")
	await create_timer(2.6).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(shot)
	await _end()


## A seed for the smith's generator whose first `BLOWS` draws hold and whose next one breaks.
func _break_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var held := 0
		while rng.randf() >= Blacksmith.BREAK_CHANCE:
			held += 1
		if held == BLOWS:
			return candidate
	push_error("No seed breaks the sword on blow %d" % (BLOWS + 1))
	return 0


func _upgrade() -> Button:
	return _button_with(func(b: Button) -> bool: return b.text.begins_with("Upgrade") and not b.disabled)


func _button_with(test: Callable) -> Button:
	for button: Button in main.town_page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and test.call(button):
			return button
	return null


func _spot(piece: Item) -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == piece and slot.is_visible_in_tree():
			return slot.get_global_rect().get_center()
	push_error("%s is not shown" % piece.display_name())
	return Vector2.ZERO


## The nearest town on made land with a smith (the start town has none on this seed).
func _smith_town(view: MapBuilder) -> Vector2i:
	var best := HexMap.NO_CELL
	for cell: Vector2i in view.lattice.towns:
		var tier := view.town_tier(cell)
		if not view.is_land(cell) or tier == -1:
			continue
		if not TownServices.SMITH in TownServices.services_for(tier, view.origin + cell, main.towns.seed_value):
			continue
		if best == HexMap.NO_CELL or Chart.gap(cell, view.player_cell) < Chart.gap(best, view.player_cell):
			best = cell
	return best


## Charts the way to `cell` and stands the player on it, no walk (`jump_to`, the scour's).
func _put_down(view: MapBuilder, cell: Vector2i) -> void:
	var reach := view.dark_reach
	view.dark_reach = func() -> int: return 99
	view.chart(cell, 1)
	view.dark_reach = reach
	while view.walking:
		await process_frame
	if view.player_cell != cell and not view.jump_to(cell):
		push_error("Could not stand on the town at %s" % cell)
