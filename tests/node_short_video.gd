extends "res://tests/tree_short.gd"
## Short: the perfect node, the craft Short on a skill node. On the black screen of a transcension, its Skill tree
## page open, a common Strength Node in the bag is crafted a rarity a press (Transmutation, Alchemy, Alchemy),
## Chaos spammed until every line is one for damage, then Exaltation up the tiers; then it is picked up and
## pressed into the slot the tree rings for it. Each caption is headed by the hero's damage a second with the
## node as it stands placed there, full of points. It opens on the finished node's card ("ROCK TO THIS?").
## The rolls are the game's own, off the one seed `_seed` picks up front.

const NODE := "Strength Node"
const NODE_TIER := 9
const NODE_CONNECTORS := 2
## Where it goes: the root's stone's second child, the tree's one empty slot.
const SLOT := "0.1"
const TRANSMUTE := "Orb of Transmutation"
const ALCHEMY := "Orb of Alchemy"
const CHAOS := "Orb of Chaos"
const EXALT := "Orb of Exaltation"
## The press of Chaos the all-damage roll may land on, first to last: the first two read, the rest spammed.
const SPAM := Vector2i(5, 9)
const EXALTS := 5
## A Strength Node's lines that count for the damage a second (`SkillTree.LINES`; click and elite damage do
## not, nor strength, which only asks).
const GOOD := ["added_damage", "added_crit_damage", "added_bleed", "global_increased_bleed",
		"global_increased_crit_damage", "global_increased_damage", "added_stone_ranks"]
const SEEDS := 20000

var black: TranscendPage
var node: Item
## The damage a second with the node placed, before any press and after each (`_dps_of`).
var dps: Array[float] = []
var pressed := 0
var _caption_at := 0.15


func _run() -> void:
	var inventory: Inventory = await _open_main("node")
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.equip(Equipment.Socket.WEAPON,
			Item.rolled("Golden Greatsword", ItemRarity.Rarity.RARE, rng, NODE_LEVEL))
	# A young tree: the root's stone and one under it, the other slot under it empty.
	var skills: Skills = inventory.skills
	skills.stones.clear()
	skills.ranks.clear()
	skills.stones["0"] = Item.rolled(NODE, ItemRarity.Rarity.RARE, rng, NODE_LEVEL, 1, 2)
	skills.stones["0.0"] = Item.rolled("Intelligence Node", ItemRarity.Rarity.RARE, rng, NODE_LEVEL, 2)
	var common := Item.rolled(NODE, ItemRarity.Rarity.COMMON, rng, NODE_LEVEL, NODE_TIER, NODE_CONNECTORS)
	var picked := _seed(common)
	var craft_seed: int = picked[0]
	var chaos: int = picked[1]
	# The finished node, shown first: the very presses the Short makes below, on a copy.
	node = Item.from_dict(common.to_dict())
	rng.seed = craft_seed
	dps.append(_dps_of(node))
	for orb: String in _presses(chaos):
		OrbTable.apply(orb, node, rng)
		dps.append(_dps_of(node))
	print("Damage a second, press by press: ", dps)
	inventory.level = 1
	for piece in [["Intelligence Node", ItemRarity.Rarity.RARE], ["Dexterity Node", ItemRarity.Rarity.UNCOMMON]]:
		inventory.add(Item.rolled(piece[0], piece[1], rng, NODE_LEVEL - 10, 3, 2))
	inventory.add(node)
	for orb in [[TRANSMUTE, 6], ["Orb of Augmentation", 4], [ALCHEMY, 5], ["Orb of Divinity", 3],
			[CHAOS, chaos + 5], [EXALT, EXALTS + 3]]:
		inventory.add_orb(orb[0], orb[1])
	black = TranscendPage.new(inventory, main.ui_scale)
	main._ui_layer.add_child(black)
	main._character.hide()
	await create_timer(TranscendPage.FADE + 0.3).timeout
	black._open(black._stones_page)
	for wait in 3:
		await process_frame
	# A `FRAME` round the tree's panel and the bag's, their foot at its foot and the black over them for the
	# captions: the whole window draws them small.
	var pages := (black._stones_page._worn_panel.get_global_rect() as Rect2) \
			.merge(black._stones_page._panel.get_global_rect())
	var view := Rect2((Vector2(pages.get_center().x - FRAME.x / 2.0, pages.end.y + 4.0 - FRAME.y)) \
			.clamp(Vector2.ZERO, Vector2(root.size) - FRAME).round(), FRAME)
	_caption_at = (pages.position.y - view.position.y) / 2.0 / FRAME.y
	_show(view)
	_pointer = _node_spot()
	await _card_up()
	await create_timer(0.3).timeout

	_start()
	_say("ROCK TO\nTHIS?", _dps_text(dps.size() - 1))
	await create_timer(1.6).timeout
	await _swap(common)
	black._stones_page._craft_rng.seed = craft_seed
	await _card_up()
	_shown("Common")
	await create_timer(1.0).timeout
	var held := ""
	for step in [[TRANSMUTE, "Magic"], [ALCHEMY, "Rare"], [ALCHEMY, "EPIC!"]]:
		# An orb stays in hand after a press, and pressing its square again would put it down.
		if step[0] != held:
			held = step[0]
			await _glide(_orb_spot(held), GLIDE)
			await _click()
		await _glide(_node_spot(), GLIDE)
		await _hit(0.08, 0.15, true)
		_shown(step[1])
		await create_timer(0.5).timeout
	await _glide(_orb_spot(CHAOS), GLIDE)
	await _click()
	await _glide(_node_spot(), GLIDE)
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
	await _glide(_node_spot(), GLIDE)
	for press in EXALTS:
		await _hit(0.04, 0.25)
		_shown("Tier up x%d" % (press + 1))
	await create_timer(0.4).timeout
	# The orb put down, the node picked up and pressed into the slot the tree rings for it.
	await _click(0.08, 0.15, MOUSE_BUTTON_RIGHT)
	await _click()
	await create_timer(0.3).timeout
	await _glide(_slot_spot(SLOT), 0.4)
	await _click()
	if inventory.skills.stones.get(SLOT) != node:
		push_error("The node never reached the tree")
	_shown("GOD NODE.")
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(1.8).timeout
	await _end_card(view)
	print("Seed %d, chaos x%d: %s" % [craft_seed, chaos, ", ".join(node.mod_lines(true))])
	await _end()


## Captions in the black above the tree's panel (`_caption_at`, a share of the view's height).
func _say(big: String, small: String) -> void:
	_tell(_caption_at, "caption", big, small)


## A press on the node; with `burst`, a rarity step, sparks in its new rarity.
func _hit(hold := 0.08, after := 0.15, burst := false) -> void:
	await _click(hold, after)
	pressed += 1
	if burst:
		Juice.burst(_cursor.get_parent(), _pointer, ItemRarity.BORDER_COLORS[node.rarity], 28, 170.0, 4.0, 0.6)


func _shown(step: String) -> void:
	_say(_dps_text(pressed), step)


func _dps_text(press: int) -> String:
	return "%s DPS" % BigNumber.format(dps[press])


## The damage a second with `piece` at `SLOT` and every node full of points, the level paying for them; the
## tree and the level put back.
func _dps_of(piece: Item) -> float:
	var skills: Skills = main.inventory.skills
	var level: int = main.inventory.level
	skills.stones[SLOT] = piece
	for path: String in skills.stones:
		skills.ranks[path] = SkillTree.most_ranks(skills.stones[path])
	main.inventory.level = 1 + skills.spent()
	var per_second := _dps()
	skills.stones.erase(SLOT)
	skills.ranks.clear()
	main.inventory.level = level
	return per_second


## Every orb the Short presses on the node, in order, `chaos` of them Chaos.
func _presses(chaos: int) -> Array[String]:
	var presses: Array[String] = [TRANSMUTE, ALCHEMY, ALCHEMY]
	for press in chaos:
		presses.append(CHAOS)
	for press in EXALTS:
		presses.append(EXALT)
	return presses


## [seed, chaos presses]: the seed whose rarity steps leave an epic node that Chaos first turns all damage on
## a press inside `SPAM` -- the first two plainly poor -- every Exaltation lifting a line, and of those the
## one whose lines end on the highest tiers.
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
					var lifted := 0
					for exalt in EXALTS:
						lifted += int(OrbTable.apply(EXALT, copy, rng))
					if lifted == EXALTS and _tiers(copy) > best_tiers:
						best_tiers = _tiers(copy)
						best = [candidate, press]
				break
			if press <= 2 and copy.mods.filter(func(mod: Dictionary) -> bool: return not mod["id"] in GOOD).size() < 2:
				break
	if best_tiers < 0:
		push_error("No seed of %d crafts this node as the Short needs" % SEEDS)
	return best


func _great(piece: Item) -> bool:
	return piece.rarity == ItemRarity.Rarity.ELITE and not piece.mods.is_empty() \
			and piece.mods.all(func(mod: Dictionary) -> bool: return mod["id"] in GOOD)


func _tiers(piece: Item) -> int:
	var total := 0
	for mod in piece.mods:
		total += piece.tier_of(mod)
	return total


## The finished node turned back into the common it began as, in place, so it keeps its square.
func _swap(common: Item) -> void:
	var start := Item.from_dict(common.to_dict())
	node.rarity = start.rarity
	node.mods = start.mods
	black._stones_page.refresh()
	# The card is drawn for whatever was hovered: move off and back so it is drawn again.
	_pointer += Vector2(0, -80)
	await process_frame
	_pointer = _node_spot()


func _card_up() -> void:
	for wait in 120:
		if main._item_card.visible:
			break
		await process_frame
	await process_frame


func _node_spot() -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == node and slot.is_visible_in_tree() and black._stones_page.is_ancestor_of(slot):
			return slot.get_global_rect().get_center()
	return Vector2.ZERO


func _orb_spot(orb: String) -> Vector2:
	for slot: OrbSlot in black._stones_page._orb_tray.get_children():
		if slot.orb == orb:
			return slot.get_global_rect().get_center()
	return Vector2.ZERO


func _slot_spot(path: String) -> Vector2:
	return (black._stones_page._tree.squares[path] as Control).get_global_rect().get_center()
