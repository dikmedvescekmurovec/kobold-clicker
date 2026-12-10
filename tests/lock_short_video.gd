extends "res://tests/short.gd"
## Short: lock the good line (`shorts-scenarios.md` #86). An Epic sword with one strong offence line and the rest
## not; at the nearest smith its Lock pressed (the smith draws the line, on a generator seeded so it draws that one,
## `_lock_seed`); then Orbs of Chaos pressed on it in the bag, every other line rolled again and the locked one held,
## on a crafting seed (`_craft_seed`) whose last press leaves every line offence. The payoff says both.

const SWORD := "Golden Sword"
const LEVEL := 30
const CHAOS := "Orb of Chaos"
const PRESSES := 5
const SEEDS := 20000
const OFFENCE := ["damage", "crit", "attack", "strike", "blow"]

var sword: Item
var _kept := -1


func _run() -> void:
	var inventory: Inventory = await _open_main("lock")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = LEVEL
	inventory.items.clear()
	inventory.gold = 1e12
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	sword = _one_good(rng)
	inventory.add(sword)
	inventory.add_orb(CHAOS, PRESSES + 3)
	_earn_quietly()
	_no_banners()
	main._sync_character()
	var page: TownPage = await _enter_town(_town_with(TownServices.SMITH))
	page._smith_rng.seed = _lock_seed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	var tab := _button_in(page, func(b: Button) -> bool:
		return b.tooltip_text == TownServices.label(TownServices.SMITH))
	_pointer = Vector2(root.size) * Vector2(0.8, 0.45)
	await _glide(tab.get_global_rect().get_center(), 0.2)
	await _click(0.06, 0.15)
	await _glide(_spot(sword), 0.2)
	await _click(0.06, 0.25)
	caption_middle = 0.5
	var locked := ModifierTable.line(sword.mods[_kept])

	_start()
	_say("one perfect line.\nthe rest can go", "")
	var lock := _button_in(page, func(b: Button) -> bool: return b.text.begins_with("Lock") and not b.disabled)
	await _glide(lock.get_global_rect().get_center(), 0.5)
	await _click(0.06, 0.6)
	main.bag_page._craft_rng.seed = _craft_seed()
	await _glide(_orb_spot(CHAOS), GLIDE)
	await _click()
	await _glide(_spot(sword), GLIDE)
	for press in PRESSES:
		await _click(0.06, 0.1)
		await create_timer(0.55).timeout
		if press == 0:
			_say("chaos, chaos...\nit stays put", "")
		elif press == 2:
			_say("", "")
	await _click(0.08, 0.15, MOUSE_BUTTON_RIGHT)
	_away()
	var offence := sword.mods.filter(_offence).size()
	print("Kept %s; %d of %d lines offence" % [locked, offence, sword.mods.size()])
	await create_timer(0.4).timeout
	_say("%s kept,\n%d damage lines. all offence" % [locked.to_lower(), offence], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## An Epic sword rolled again until one line is offence and at least two are not; that line is the one to keep.
func _one_good(rng: RandomNumberGenerator) -> Item:
	for again in 5000:
		var piece := Item.rolled(SWORD, ItemRarity.Rarity.ELITE, rng, LEVEL)
		var good := piece.mods.filter(_offence)
		if good.size() == 1 and piece.mods.size() >= 3:
			_kept = piece.mods.find(good[0])
			return piece
	push_error("No sword with one good line")
	return Item.rolled(SWORD, ItemRarity.Rarity.ELITE, rng, LEVEL)


func _offence(mod: Dictionary) -> bool:
	return OFFENCE.any(func(word: String) -> bool: return word in str(mod["id"]))


## A seed whose smith draws the line to keep.
func _lock_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		if rng.randi_range(0, sword.mods.size() - 1) == _kept:
			return candidate
	return 0


## A crafting seed whose `PRESSES` Chaos presses, the lock held, leave every line offence.
func _craft_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var copy := Item.from_dict(sword.to_dict())
		for press in PRESSES:
			OrbTable.apply(CHAOS, copy, rng)
		if copy.mods.all(_offence):
			return candidate
	push_error("No seed leaves every line offence")
	return 0
