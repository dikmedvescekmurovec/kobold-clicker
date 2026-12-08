extends "res://tests/short.gd"
## Short, "Is it worth it?" (a series): two amulets in the bag, tried on with Shift-click in turn: a rare one
## that does least for damage of the seeds tried, then an epic one that does most. The character panel's own
## damage a second says each verdict, read off it after each equip. Amulets ask no attribute, so the equips
## are real.

const LEVEL := 30
## How many seeds of each amulet are tried on before the Short, each one's damage read off the panel.
const SEEDS := 300
## A first amulet that adds less than this is "MEH."; one that takes damage away, "NOPE.".
const MEH := 0.25

var flashy: Item
var epic: Item


func _run() -> void:
	var inventory: Inventory = await _open_main("worth")
	inventory.level = LEVEL
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# A hero in the middle of a world: a good sword worn (put on by hand: it asks for strength), a plain
	# amulet, and a bag of this and that.
	inventory.equipment.equip(Equipment.Socket.WEAPON,
			Item.rolled("Golden Greatsword", ItemRarity.Rarity.RARE, rng, LEVEL))
	inventory.equipment.equip(Equipment.Socket.AMULET,
			Item.rolled("Gold Amulet", ItemRarity.Rarity.UNCOMMON, rng, LEVEL - 6))
	for spec in [["Shadow Boots", ItemRarity.Rarity.RARE], ["Jade Ring", ItemRarity.Rarity.UNCOMMON],
			["Travel Satchel", ItemRarity.Rarity.COMMON]]:
		inventory.add(Item.rolled(spec[0], spec[1], rng, LEVEL - 8))
	var plain := inventory.equipment.item_at(Equipment.Socket.AMULET)
	flashy = _amulet("Ruby Amulet", ItemRarity.Rarity.RARE, false)
	epic = _amulet("Emerald Amulet", ItemRarity.Rarity.ELITE, true)
	# Every achievement either would reach earned now, quietly, so neither equip raises a banner.
	for piece: Item in [flashy, epic]:
		inventory.equipment.equip(Equipment.Socket.AMULET, piece)
		_earn_quietly()
	inventory.equipment.equip(Equipment.Socket.AMULET, plain)
	inventory.add(flashy)
	inventory.add(epic)
	main._sync_character()
	main._on_bag_pressed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.4).timeout
	_pointer = _spot(flashy)
	await create_timer(0.3).timeout

	_start()
	_say("WHICH ONE\nIS WORTH IT?", "")
	await create_timer(1.6).timeout
	var before := _dps()
	_say("MY DAMAGE:", "%s/S" % BigNumber.format(before))
	await create_timer(1.2).timeout
	_say("THIS ONE?", "")
	await create_timer(0.8).timeout
	await _click(0.08, 0.2, MOUSE_BUTTON_LEFT, true)
	await create_timer(0.7).timeout
	var first := _dps()
	_say(_change(before, first), "NOPE." if first < before else "MEH." if first < before * (1.0 + MEH) else "OK.")
	await create_timer(1.4).timeout
	await _glide(_spot(epic), GLIDE)
	_say("OR THIS ONE?", "")
	await create_timer(0.8).timeout
	await _click(0.08, 0.2, MOUSE_BUTTON_LEFT, true)
	await create_timer(0.7).timeout
	var second := _dps()
	print("Damage a second: %s, %s, %s" % [before, first, second])
	_say(_change(first, second), "WORTH IT.")
	await create_timer(1.8).timeout
	await _end_card(whole)
	await _end()


## Of `SEEDS` rolls of `base` at `rarity`, each worn in turn, the one the panel says does most for damage, or
## with `best` false the least.
func _amulet(base: String, rarity: ItemRarity.Rarity, best: bool) -> Item:
	var kept: Item = null
	var kept_dps := 0.0
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var piece := Item.rolled(base, rarity, rng, LEVEL)
		main.inventory.equipment.equip(Equipment.Socket.AMULET, piece)
		main._sync_character()
		var dps := _dps()
		if kept == null or (dps > kept_dps if best else dps < kept_dps):
			kept = piece
			kept_dps = dps
	return kept


## The character panel's damage a second, as it reads now.
func _dps() -> float:
	return main._character._per_second


## "+180% DAMAGE" from `was` to `now`, to a whole percent.
func _change(was: float, now: float) -> String:
	var share := roundi((now / was - 1.0) * 100.0) if was > 0.0 else 0
	return "%s%d%% DAMAGE" % ["+" if share >= 0 else "", share]


func _spot(piece: Item) -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == piece and slot.is_visible_in_tree():
			return slot.get_global_rect().get_center()
	push_error("%s is not in the bag" % piece.display_name())
	return Vector2.ZERO
