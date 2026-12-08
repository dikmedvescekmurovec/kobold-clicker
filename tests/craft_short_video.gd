extends "res://tests/short.gd"
## The Short made by `shorts-guidelines.md`: a common Masterwork Greatsword crafted in the real bag to a god
## roll, one rarity a press (Transmutation, Alchemy, Alchemy), Chaos spammed until every line is offence,
## then Exaltation spammed up the tiers, ending on the logo and the link. It opens on the finished card in
## the close-up it ends on, and the end card falls away off it, so the end loops into the start. Rarity steps
## spark; captions sit mid-screen and just appear, drawn by the encoder (`_say`), each headed by the hero's
## total damage a second with the sword as it stands worn (the user's, 2026-12-04). The rolls are the game's
## own, off the one seed `_seed` picks up front.

const SWORD := "Masterwork Greatsword"
const SWORD_LEVEL := 18
const TRANSMUTE := "Orb of Transmutation"
const ALCHEMY := "Orb of Alchemy"
const CHAOS := "Orb of Chaos"
const EXALT := "Orb of Exaltation"
## The press of Chaos the all-offence roll may land on, first to last: the first two read, the rest spammed.
const SPAM := Vector2i(5, 9)
const EXALTS := 6
## Words in a modifier's id that make it a line a weapon wants.
const OFFENCE := ["damage", "crit", "attack", "strike", "blow"]
const SEEDS := 20000
## The rows over the card in a close-up.
const CARD_TOP := 56.0
## The close-up on the card: 9:16 at 5x, as the six-line card is taller than a `CLOSEUP` at 6x.
const CARD_VIEW := Vector2(216, 384)

var sword: Item
## The hero's damage a second with the sword worn, before any press and after each (`_dps_of`).
var dps: Array[float] = []
## Presses made on the sword so far, which `dps` is read at.
var pressed := 0


func _run() -> void:
	var inventory: Inventory = await _open_main("craft_short")
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# A lived-in bag around the sword.
	for spec in [["Steel Zweihander", ItemRarity.Rarity.RARE, 12], ["Golden Aegis", ItemRarity.Rarity.UNCOMMON, 14],
			["Shadow Boots", ItemRarity.Rarity.COMMON, 15], ["Golden Greaves", ItemRarity.Rarity.RARE, 16],
			["Opal Ring", ItemRarity.Rarity.UNCOMMON, 17]]:
		inventory.add(Item.rolled(spec[0], spec[1], rng, spec[2]))
	var common := Item.rolled(SWORD, ItemRarity.Rarity.COMMON, rng, SWORD_LEVEL)
	var picked := _seed(common)
	var craft_seed: int = picked[0]
	var chaos: int = picked[1]
	# The finished sword, shown first: the very presses the clip makes below, on a copy.
	sword = Item.from_dict(common.to_dict())
	rng.seed = craft_seed
	dps.append(_dps_of(sword))
	for orb: String in _presses(chaos):
		OrbTable.apply(orb, sword, rng)
		dps.append(_dps_of(sword))
	inventory.add(sword)
	for orb in [[TRANSMUTE, 9], ["Orb of Augmentation", 6], [ALCHEMY, 6], ["Orb of Divinity", 5],
			[CHAOS, chaos + 7], [EXALT, EXALTS + 4]]:
		inventory.add_orb(orb[0], orb[1])
	main._on_bag_pressed()
	# The corner row faded out where it stands (hiding it would lay the page out again).
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	for wait in 2:
		await process_frame
	_pointer = _sword_spot()
	await _card_up()
	var bag: Rect2 = main.bag_page._panel.get_global_rect()
	var shown: Rect2 = bag.merge(main._item_card.get_global_rect())
	var wide := Rect2(clampf(shown.get_center().x - FRAME.x / 2.0, 0.0, root.size.x - FRAME.x),
			clampf(shown.end.y + 70.0 - FRAME.y, 0.0, root.size.y - FRAME.y), FRAME.x, FRAME.y)
	_show(wide)
	var close := _card_view()
	await create_timer(0.3).timeout

	# The hook: the end first.
	_start()
	_cut(close)
	_say("Trash to\nTHIS?", _dps_text(dps.size() - 1))
	await create_timer(1.6).timeout
	# Then where it began: the same sword, common.
	await _swap(common)
	main.bag_page._craft_rng.seed = craft_seed
	await _card_up()
	_cut(wide)
	_shown("Common")
	await create_timer(1.0).timeout
	var held := ""
	for step in [[TRANSMUTE, "Magic"], [ALCHEMY, "Rare"], [ALCHEMY, "EPIC!"]]:
		# An orb stays in hand after a press, and pressing its square again would put it down.
		if step[0] != held:
			held = step[0]
			await _glide(_orb_spot(held), GLIDE)
			await _click()
		await _glide(_sword_spot(), GLIDE)
		await _hit(0.08, 0.15, true)
		_shown(step[1])
		await create_timer(0.5).timeout
	await _glide(_orb_spot(CHAOS), GLIDE)
	await _click()
	await _glide(_sword_spot(), GLIDE)
	_shown("Chaos")
	for press in 2:
		await _hit()
		_shown("Chaos: nope.")
		await create_timer(0.6).timeout
	for press in range(3, chaos + 1):
		await _hit(0.04, 0.12)
		_shown("Chaos x%d" % press)
	_shown("All DPS lines.")
	await create_timer(1.0).timeout
	await _glide(_orb_spot(EXALT), GLIDE)
	await _click()
	await _glide(_sword_spot(), GLIDE)
	var climb: Array[int] = [_tiers(sword)]
	for press in EXALTS - 1:
		await _hit(0.04, 0.25)
		climb.append(_tiers(sword))
		_shown("Tier up x%d" % (press + 1))
	# The last press lands in the close-up the Short opened on.
	_cut(close)
	await _hit(0.08, 0.15, true)
	climb.append(_tiers(sword))
	# Each press a tier more, or a press went nowhere.
	print("EXALTED tiers ", climb)
	_say("", "")
	await create_timer(0.3).timeout
	_shown("GOD ROLL.")
	await create_timer(1.3).timeout
	_say("", "")
	await _end_card(close)
	print("Seed %d, chaos x%d: %s" % [craft_seed, chaos, ", ".join(sword.mod_lines(true))])
	await _end()


## A press on the sword; with `burst`, a rarity step, sparks in the sword's new rarity.
func _hit(hold := 0.08, after := 0.15, burst := false) -> void:
	await _click(hold, after)
	pressed += 1
	if burst:
		Juice.burst(_cursor.get_parent(), _pointer, ItemRarity.BORDER_COLORS[sword.rarity], 28, 170.0, 4.0, 0.6)


## The damage a second as it stands, over `step`.
func _shown(step: String) -> void:
	_say(_dps_text(pressed), step)


func _dps_text(press: int) -> String:
	return "%s DPS" % BigNumber.format(dps[press])


## The hero's damage a second with `piece` in the weapon socket, as the character panel works it out; what
## was worn put back. Set straight into the socket: `Equipment.equip` would ask the piece's attribute.
func _dps_of(piece: Item) -> float:
	var equipment: Equipment = main.inventory.equipment
	var was: Item = equipment.item_at(Equipment.Socket.WEAPON)
	equipment.worn[Equipment.Socket.WEAPON] = piece
	var per_second := CharacterPage.armed(main.inventory, main.inventory.stats()).per_second()
	if was != null:
		equipment.worn[Equipment.Socket.WEAPON] = was
	else:
		equipment.worn.erase(Equipment.Socket.WEAPON)
	return per_second


## Every orb the clip presses on the sword, in order, `chaos` of them Chaos.
func _presses(chaos: int) -> Array[String]:
	var presses: Array[String] = [TRANSMUTE, ALCHEMY, ALCHEMY]
	for press in chaos:
		presses.append(CHAOS)
	for press in EXALTS:
		presses.append(EXALT)
	return presses


## [seed, chaos presses]: the seed whose rarity steps leave an epic of six lines that Chaos first turns all
## offence on a press inside `SPAM` -- the first two plainly poor -- and of those the one whose Exaltations
## end on the highest tiers.
func _seed(piece: Item) -> Array:
	var best := [0, SPAM.x]
	var best_tiers := -1
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var copy := Item.from_dict(piece.to_dict())
		for orb in [TRANSMUTE, ALCHEMY, ALCHEMY]:
			OrbTable.apply(orb, copy, rng)
		for press in range(1, SPAM.y + 1):
			OrbTable.apply(CHAOS, copy, rng)
			if _great(copy):
				if press >= SPAM.x:
					# Every Exaltation must lift a line: one with no line under its top tier is refused, a press
					# on screen that does nothing.
					var lifted := 0
					for exalt in EXALTS:
						lifted += int(OrbTable.apply(EXALT, copy, rng))
					if lifted == EXALTS and _tiers(copy) > best_tiers:
						best_tiers = _tiers(copy)
						best = [candidate, press]
				break
			if press <= 2 and copy.mods.filter(func(mod: Dictionary) -> bool: return not _offence(mod)).size() < 2:
				break
	if best_tiers < 0:
		push_error("No seed of %d crafts this sword as the Short needs" % SEEDS)
	return best


func _great(piece: Item) -> bool:
	return piece.mods.size() == ItemRarity.MOD_COUNT[ItemRarity.Rarity.ELITE][1] and piece.mods.all(_offence)


func _offence(mod: Dictionary) -> bool:
	return OFFENCE.any(func(word: String) -> bool: return word in str(mod["id"]))


func _tiers(piece: Item) -> int:
	var total := 0
	for mod in piece.mods:
		total += piece.tier_of(mod)
	return total


## The finished sword turned back into the common it began as, in place, so it keeps its square.
func _swap(common: Item) -> void:
	var start := Item.from_dict(common.to_dict())
	sword.rarity = start.rarity
	sword.mods = start.mods
	main.bag_page.refresh()
	# The card is drawn for whatever was hovered: move off and back so it is drawn again.
	_pointer += Vector2(0, -80)
	await process_frame
	_pointer = _sword_spot()


func _card_up() -> void:
	for wait in 120:
		if main._item_card.visible:
			break
		await process_frame
	await process_frame


## A `CARD_VIEW` over the sword's card: `CARD_TOP` above it, and the foot, which YouTube's title covers
## (guidelines, rule 17), below it.
func _card_view() -> Rect2:
	var card: Rect2 = main._item_card.get_global_rect()
	return Rect2(clampf(card.get_center().x - CARD_VIEW.x / 2.0, 0.0, root.size.x - CARD_VIEW.x),
			clampf(card.position.y - CARD_TOP, 0.0, root.size.y - CARD_VIEW.y), CARD_VIEW.x, CARD_VIEW.y)


## Cuts to `view`, a `CARD_VIEW` or the `FRAME`.
func _cut(view: Rect2) -> void:
	_close_up(view, view.size == CARD_VIEW)


func _sword_spot() -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == sword and slot.is_visible_in_tree():
			return slot.get_global_rect().get_center()
	return Vector2.ZERO


func _orb_spot(orb: String) -> Vector2:
	for slot: OrbSlot in main.bag_page._orb_tray.get_children():
		if slot.orb == orb:
			return slot.get_global_rect().get_center()
	return Vector2.ZERO
