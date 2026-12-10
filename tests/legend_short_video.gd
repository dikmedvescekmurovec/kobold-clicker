extends "res://tests/short.gd"
## Short: rerolling a legend (`shorts-scenarios.md` #57). A worn unique whose damage line rolled low, its card up;
## Orbs of Divinity pressed on it (every line's tier and number rolled again), then Exaltations (a line a tier up).
## The rolls are the game's own, off the bag's crafting generator on a seed `_seed` picks up front so the damage
## line ends higher than it began. The payoff reads that line before and after.

const UNIQUE := "berserkers_band"
const LEVEL := 40
const DIVINE := "Orb of Divinity"
const EXALT := "Orb of Exaltation"
const DIVINES := 4
const EXALTS := 3
const SEEDS := 20000

var band: Item


func _run() -> void:
	var inventory: Inventory = await _open_main("legend")
	inventory.level = LEVEL
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	band = Item.rolled_unique(UNIQUE, rng, LEVEL)
	# Rolled low to start: the worst of a few rolls of its lines.
	for again in 30:
		var copy := Item.from_dict(band.to_dict())
		OrbTable.apply(DIVINE, copy, rng)
		if _value(copy) < _value(band):
			band = copy
	inventory.equipment.equip(Equipment.Socket.RING_LEFT, band)
	inventory.add_orb(DIVINE, DIVINES + 2)
	inventory.add_orb(EXALT, EXALTS + 2)
	main._sync_character()
	_earn_quietly()
	_no_banners()
	var craft_seed := _seed()
	await _open_bag()
	main.bag_page._craft_rng.seed = craft_seed
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = _spot(band)
	await _card_up()
	var start := _value(band)
	var line := ModifierTable.line(band.mods[0])
	caption_middle = 0.2
	await create_timer(0.3).timeout

	_start()
	_say("my best unique\nrolled badly", "")
	await create_timer(1.4).timeout
	for orb: String in [DIVINE, EXALT]:
		await _glide(_orb_spot(orb), GLIDE)
		await _click()
		await _glide(_spot(band), GLIDE)
		for press in DIVINES if orb == DIVINE else EXALTS:
			await _click(0.06, 0.1)
			await create_timer(0.5).timeout
			if orb == DIVINE and press == 0:
				_say("one more roll.\none more", "")
		if orb == DIVINE:
			_say("", "")
		await _click(0.08, 0.15, MOUSE_BUTTON_RIGHT)
	print("Line %s: %d -> %d" % [line, start, _value(band)])
	_away()
	await create_timer(0.4).timeout
	_say("%s: %d to %d.\nnow it's a legend" % [_name_of(band.mods[0]), start, _value(band)], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


## The first line's number: the damage the band adds.
func _value(piece: Item) -> int:
	return int(piece.mods[0].get("value", 0))


## The line's own words with its number taken out, lowercase.
func _name_of(mod: Dictionary) -> String:
	return ModifierTable.line(mod).replace(str(int(mod.get("value", 0))), "").replace("+", "").replace("%", "") \
			.strip_edges().to_lower()


## The seed whose presses, Divinity then Exaltation, leave the first line higher than it began.
func _seed() -> int:
	var start := _value(band)
	var best := 0
	var best_value := start
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var copy := Item.from_dict(band.to_dict())
		for press in DIVINES:
			OrbTable.apply(DIVINE, copy, rng)
		for press in EXALTS:
			OrbTable.apply(EXALT, copy, rng)
		if _value(copy) > best_value:
			best = candidate
			best_value = _value(copy)
	return best
