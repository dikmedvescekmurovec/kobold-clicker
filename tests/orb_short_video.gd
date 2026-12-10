extends "res://tests/short.gd"
## Short: one more orb (`shorts-scenarios.md` #8). A worn epic sword whose every line is offence, its card up, then
## Chaos pressed on it a press a beat, the lines changing and the panel's damage a second dropping in red; the
## payoff what the last press left, against what it was. The rolls are the game's own, off the bag's crafting
## generator on a seed `_seed` picks up front so the first press is worse and the last far worse.

const SWORD := "Masterwork Greatsword"
const LEVEL := 30
const CHAOS := "Orb of Chaos"
const PRESSES := 6
## The last press leaves the damage a second under this share of the start.
const SINK := 0.6
const SEEDS := 4000
const OFFENCE := ["damage", "crit", "attack", "strike", "blow"]

var sword: Item


func _run() -> void:
	var inventory: Inventory = await _open_main("orb")
	inventory.level = LEVEL
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	sword = _perfect(rng)
	inventory.equipment.worn[Equipment.Socket.WEAPON] = sword
	for spec in [["Steel Zweihander", ItemRarity.Rarity.RARE], ["Golden Aegis", ItemRarity.Rarity.UNCOMMON],
			["Opal Ring", ItemRarity.Rarity.UNCOMMON], ["Shadow Boots", ItemRarity.Rarity.COMMON]]:
		inventory.add(Item.rolled(spec[0], spec[1], rng, LEVEL - 4))
	inventory.add_orb(CHAOS, PRESSES + 3)
	main._sync_character()
	_earn_quietly()
	_no_banners()
	var craft_seed := _seed()
	await _open_bag()
	main.bag_page._craft_rng.seed = craft_seed
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = _spot(sword)
	await _card_up()
	var start := _dps()
	caption_middle = 0.2
	await create_timer(0.3).timeout

	_start()
	_say("it's perfect.\ni have one more orb", "")
	await create_timer(1.6).timeout
	await _glide(_orb_spot(CHAOS), GLIDE)
	await _click()
	await _glide(_spot(sword), GLIDE)
	var dps: Array[float] = [start]
	for press in PRESSES:
		await _click(0.06, 0.1)
		await create_timer(0.55).timeout
		dps.append(_dps())
		if press == 0:
			_say("that's fine.\nthere are more orbs", "")
		elif press == 2:
			# The reveal, told nothing.
			_say("", "")
	print("Damage a second, press by press: ", dps)
	await _click(0.08, 0.15, MOUSE_BUTTON_RIGHT)
	await create_timer(0.4).timeout
	if dps[-1] > start:
		_say("%d orbs later: %s.\ntold you" % [PRESSES, BigNumber.format(dps[-1])], "")
	else:
		_say("%d orbs later: %s.\nit was perfect" % [PRESSES, BigNumber.format(dps[-1])], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


## An epic sword whose every line is offence: Chaos on a roll until it is.
func _perfect(rng: RandomNumberGenerator) -> Item:
	var piece := Item.rolled(SWORD, ItemRarity.Rarity.ELITE, rng, LEVEL)
	for press in 2000:
		if piece.mods.size() == ItemRarity.MOD_COUNT[ItemRarity.Rarity.ELITE][1] and piece.mods.all(_offence):
			return piece
		OrbTable.apply(CHAOS, piece, rng)
	push_error("No perfect sword in 2000 presses")
	return piece


func _offence(mod: Dictionary) -> bool:
	return OFFENCE.any(func(word: String) -> bool: return word in str(mod["id"]))


## The seed whose first press lowers the damage a second and whose last leaves it under `SINK` of the start.
func _seed() -> int:
	var start := _dps_with(sword)
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var copy := Item.from_dict(sword.to_dict())
		var first := 0.0
		for press in PRESSES:
			OrbTable.apply(CHAOS, copy, rng)
			if press == 0:
				first = _dps_with(copy)
		if first < start and _dps_with(copy) < start * SINK:
			return candidate
	push_error("No seed of %d sinks the sword" % SEEDS)
	return 0


## The damage a second with `piece` worn in the sword's place, as the character panel works it out.
func _dps_with(piece: Item) -> float:
	var equipment: Equipment = main.inventory.equipment
	equipment.worn[Equipment.Socket.WEAPON] = piece
	var per_second := CharacterPage.armed(main.inventory, main.inventory.stats()).per_second()
	equipment.worn[Equipment.Socket.WEAPON] = sword
	return per_second
