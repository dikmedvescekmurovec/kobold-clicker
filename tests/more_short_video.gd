extends "res://tests/short.gd"
## Short: x1.08 or +40%? (`shorts-scenarios.md` #88), a "more" line against an "increased" one. Two amulets rolled
## as the game rolls them until one carries `more_damage` and the other `global_increased_damage` (the numbers are
## theirs), both in the bag; each Shift-clicked on in turn, the corner's damage a second read after each. The opening
## card asks with their own numbers, the payoff names the winner and the gap.

const LEVEL := 40
const BASE := "Ruby Amulet"
const MORE := "more_damage"
const INCREASED := "global_increased_damage"


func _run() -> void:
	var inventory: Inventory = await _open_main("more")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	inventory.items.clear()
	inventory.equipment.unequip(Equipment.Socket.AMULET)
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var more := _carrying(MORE, rng)
	var increased := _carrying(INCREASED, rng)
	inventory.add(more)
	inventory.add(increased)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	main._on_bag_pressed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_keep_panel(Vector2(root.size.x / 2.0, 6.0))
	_away()
	caption_middle = 0.2
	await create_timer(0.4).timeout
	var times := 1.0 + _value(more, MORE) / 100.0
	var plus := _value(increased, INCREASED)

	_start()
	_say("x%.2f or +%d%%?\nguess" % [times, plus], "")
	await create_timer(1.6).timeout
	_say("", "")
	var dps := {}
	for piece: Item in [more, increased]:
		await _glide(_spot(piece), 0.35)
		await _click(0.06, 0.1, MOUSE_BUTTON_LEFT, true)
		main._show_damage()
		await create_timer(1.3).timeout
		dps[piece] = _dps()
	_away()
	var winner := "x%.2f" % times if dps[more] >= dps[increased] else "+%d%%" % plus
	var gap := absf(dps[more] - dps[increased])
	print("More %s, increased %s" % [dps[more], dps[increased]])
	_say("%s. +%s a second.\nmath is weird" % [winner, BigNumber.format(gap)], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## An amulet as the game rolls one, rolled again until it carries `id`.
func _carrying(id: String, rng: RandomNumberGenerator) -> Item:
	for again in 5000:
		var piece := Item.rolled(BASE, ItemRarity.Rarity.RARE, rng, LEVEL)
		if piece.mods.any(func(mod: Dictionary) -> bool: return mod["id"] == id):
			return piece
	push_error("No %s rolled a %s" % [BASE, id])
	return Item.rolled(BASE, ItemRarity.Rarity.RARE, rng, LEVEL)


func _value(piece: Item, id: String) -> float:
	for mod: Dictionary in piece.mods:
		if mod["id"] == id:
			return float(mod["value"])
	return 0.0
