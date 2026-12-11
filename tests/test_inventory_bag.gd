extends "res://tests/inventory_base.gd"
## Headless checks for the loot table, the rarities and modifiers a drop rolls, the inventory and its
## save file. Run from the project folder:
##   python tests/run_all.py inventory_bag
## The rolls are played with a seeded RandomNumberGenerator rather than a scene, and the save tests
## write to their own file so the player's own inventory is never touched.


func _run() -> void:
	_clear_save()
	_check(_test_kinds() == true, "kind tests ran to the end")
	_check(_test_level_rolls() == true, "level roll tests ran to the end")
	_check(_test_item_levels() == true, "item level tests ran to the end")
	_check(_test_bag_order() == true, "bag order tests ran to the end")
	_check(_test_capacity() == true, "capacity tests ran to the end")
	_check(_test_autodiscard() == true, "autodiscard tests ran to the end")
	_check(_test_loot_filter() == true, "loot filter tests ran to the end")
	_check(_test_stones() == true, "skill stone tests ran to the end")
	_check(await _test_bag_filter() == true, "bag filter tests ran to the end")
	_check(_test_deltas() == true, "delta tests ran to the end")
	_check(_test_upgrade_mark() == true, "upgrade mark tests ran to the end")
	_check(await _test_comparing() == true, "comparison tests ran to the end")
	_check(_test_attribute_requirements() == true, "attribute requirement tests ran to the end")
	_check(await _test_heirlooms() == true, "heirloom tests ran to the end")
	_check(_test_mod_tiers() == true, "modifier tier tests ran to the end")
	_check(await _test_loadouts() == true, "loadout tests ran to the end")
	_clear_save()
	_report("inventory: bag")


## The heirlooms: the second stash and doll, how a piece gets there, what the two dolls add up to,
## which uniques count which side, what is left when the world is, and the page they are kept on.
func _test_heirlooms() -> bool:
	_clear_save()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# Straight onto the doll: these pieces are fixtures for the heirlooms' rules, and past
	# `LootTable.NEEDS_FROM` the player's Equip would ask for attributes nobody here wears.
	var wear := func(side: Inventory, piece: Item) -> void:
		side.items.append_array(side.equipment.equip(side.equipment.sockets_for(piece)[0], piece))
		_check(piece in side.equipment.items(), "%s goes on" % piece.display_name())
	var ring_of := func(percent: int) -> Item:
		var ring := Item.new()
		ring.type = "Gold Ring"
		ring.stats = Item.scaled_stats(ring.type, 1)
		ring.mods = [{"id": "global_increased_damage", "value": percent}]
		return ring

	# A modifier carried to another level keeps its place in the band.
	for id: String in ["increased_damage", "added_damage", "global_increased_damage"]:
		var deep := ModifierTable.band_for(id, 20)
		var shallow := ModifierTable.band_for(id, 1)
		_check(ModifierTable.rescaled(id, deep[0], 20, 1) == shallow[0]
				and ModifierTable.rescaled(id, deep[1], 20, 1) == shallow[1],
				"%s: the ends of one band are the ends of the other" % id)
		_check(ModifierTable.rescaled(id, deep[0] - 5, 20, 1) == shallow[0]
				and ModifierTable.rescaled(id, deep[1] * 2, 20, 1) == shallow[1],
				"%s: a value outside its band is held to it" % id)
		var middle := ModifierTable.rescaled(id, (int(deep[0]) + int(deep[1])) / 2, 20, 1)
		_check(middle >= shallow[0] and middle <= shallow[1], "%s: the middle stays inside (%d)" % [id, middle])

	# What the end of a world does to one piece.
	var sword := Item.rolled("Wooden Sword", ItemRarity.Rarity.ELITE, rng, 12)
	var ids := sword.mods.map(func(mod: Dictionary) -> String: return mod["id"])
	sword.mods[0]["locked"] = true
	sword.transcend()
	_check(sword.level == 1 and sword.safe_level == 12 and sword.stats == Item.scaled_stats("Wooden Sword", 1),
			"level 1, the base stats of a level 1, and 12 remembered")
	_check(sword.mods.map(func(mod: Dictionary) -> String: return mod["id"]) == ids
			and sword.rarity == ItemRarity.Rarity.ELITE and not sword.locked_mod().is_empty(),
			"the same lines, the same rarity, the same lock")
	for mod in sword.mods:
		var band := ModifierTable.band_for(mod["id"], 1)
		_check(mod["value"] >= band[0] and mod["value"] <= band[1],
				"%s is back in level 1's band (%d)" % [mod["id"], mod["value"]])
	sword.level = 4
	sword.transcend()
	_check(sword.safe_level == 12, "a short run takes nothing off what it remembers")
	_check(Item.from_dict(sword.to_dict()).safe_level == 12
			and not _piece(ItemRarity.Rarity.COMMON, 1).to_dict().has("safe_level"),
			"it is saved with the piece, and only where there is one")

	# A wall is counted once.
	var bag := Inventory.new()
	_check(not bag.credit_walls(0) and bag.walls_credited == 0, "no wall, nothing counted")
	_check(bag.credit_walls(2) and bag.walls_credited == 2, "two walls down are two, as an old save finds")
	_check(not bag.credit_walls(2) and bag.walls_credited == 2, "asked again, nothing more")
	_check(bag.credit_walls(3) and bag.walls_credited == 3, "and the next wall is one more")

	# Making one: from the bag, or straight off the doll with the bag full, and never a broken piece.
	var from_bag := _piece(ItemRarity.Rarity.RARE, 7)
	var worn := _piece(ItemRarity.Rarity.RARE, 9)
	var ruined := _piece(ItemRarity.Rarity.RARE, 3)
	ruined.broken = true
	wear.call(bag, worn)
	bag.items.append(from_bag)
	bag.items.append(ruined)
	_check(not bag.can_make_heirloom(ruined), "a broken piece is refused")
	_check(not bag.can_make_heirloom(_piece(ItemRarity.Rarity.RARE, 1)), "and so is a piece the player does not hold")
	_check(bag.make_heirloom(from_bag) and not bag.items.has(from_bag) and bag.stash().items.has(from_bag),
			"a bag piece leaves the bag for the stash")
	while not bag.is_full():
		bag.items.append(_piece(ItemRarity.Rarity.COMMON, 1))
	_check(bag.make_heirloom(worn) and bag.equipment.worn.is_empty() and bag.stash().items.has(worn)
			and bag.total() == Inventory.CAPACITY, "a worn piece comes off the doll past a full bag, which is left alone")
	_check(worn.level == 9, "and nothing about the piece has moved")
	var dressed := Inventory.new()
	var first_heir := _plain("Wooden Sword")
	var second_heir := _plain("Wooden Sword")
	dressed.items.append_array([first_heir, second_heir])
	_check(dressed.make_heirloom(first_heir) and dressed.stash().equipment.item_at(Equipment.Socket.WEAPON) == first_heir
			and dressed.stash().items.is_empty(), "an heirloom made goes on the heirlooms' doll where it is bare")
	_check(dressed.make_heirloom(second_heir) and dressed.stash().items.has(second_heir)
			and dressed.stash().equipment.item_at(Equipment.Socket.WEAPON) == first_heir,
			"but it takes nothing off: the next waits in the stash")

	# The save, and a file from before there were heirlooms.
	_check(bag.stash().remove(worn) and bag.stash().equipment.equip(Equipment.Socket.WEAPON, worn).is_empty(),
			"an heirloom goes on the heirlooms' doll")
	_check(bag.save(TEST_PATH), "it saves")
	var back := Inventory.load_from(TEST_PATH)
	_check(back.stash().total() == 1 and back.stash().items[0].level == 7
			and back.stash().items[0].rarity == ItemRarity.Rarity.RARE, "the stash comes back")
	_check(back.stash().equipment.items().size() == 1 and back.stash().equipment.items()[0].level == 9,
			"and so does the heirlooms' doll")
	_check(back.walls_credited == 3, "with the walls counted")
	var old := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 13, "items": [], "gold": 5}))
	old.close()
	var before := Inventory.load_from(TEST_PATH)
	_check(before.stash().total() == 0 and before.walls_credited == 0,
			"a version 13 save has none, and no wall counted")

	# Two dolls. Flats add; each doll's global percents are a multiplier of their own.
	var both := _hero()
	wear.call(both, _piece(ItemRarity.Rarity.COMMON, 5))
	var one_sword: float = both.stats()["damage"]
	wear.call(both.stash(), _piece(ItemRarity.Rarity.COMMON, 5))
	_check(is_equal_approx(both.stats()["damage"], one_sword * 2.0), "a sword on each doll is both swords")
	wear.call(both, ring_of.call(20))
	wear.call(both.stash(), ring_of.call(20))
	_check(is_equal_approx(both.stats()["damage"], one_sword * 2.0 * 1.2 * 1.2),
			"20%% on each doll is x1.44 (%s)" % both.stats()["damage"])
	var one_doll := _hero()
	wear.call(one_doll, _piece(ItemRarity.Rarity.COMMON, 5))
	wear.call(one_doll, ring_of.call(20))
	wear.call(one_doll, ring_of.call(20))
	_check(is_equal_approx(one_doll.stats()["damage"], one_sword * 1.4), "where two on one doll are x1.4")
	_check(is_equal_approx(both.equipment.totals()["damage"], one_sword * 1.2),
			"and a doll asked alone still answers for itself alone")

	# A count is its own side's.
	var counted := Inventory.new()
	wear.call(counted, _piece(ItemRarity.Rarity.COMMON, 1))
	wear.call(counted.stash(), Item.rolled_unique("ascetics_cord", rng, 1))
	_check(counted.stats()["bare_sockets"] == Equipment.NAMES.size() - 1,
			"the cord on the heirlooms' doll counts that doll's bare places (%d)" % counted.stats()["bare_sockets"])
	wear.call(counted, Item.rolled_unique("ascetics_cord", rng, 1))
	_check(counted.stats()["bare_sockets"] == (Equipment.NAMES.size() - 1) + (Equipment.NAMES.size() - 2),
			"and one on each counts both")
	wear.call(counted.stash(), Item.rolled_unique("packmule", rng, 1))
	counted.items.append(_piece(ItemRarity.Rarity.COMMON, 1))
	counted.items.append(_piece(ItemRarity.Rarity.COMMON, 1))
	counted.stash().items.append(_piece(ItemRarity.Rarity.COMMON, 1))
	_check(counted.stats()["bag_pieces"] == 1, "the harness on the heirlooms' doll counts the stash and not the bag")

	# Each doll's home piece is its own, and the sack pays from either.
	var split := Inventory.new()
	wear.call(split, Item.rolled_unique("meadowstriders", rng, 1))
	wear.call(split.stash(), Item.rolled_unique("rimeplate", rng, 1))
	_check(split.effects() == ["home:grass", "home:ice"], "a home piece on each doll is two lone pieces (%s)"
			% [split.effects()])
	var junk := _piece(ItemRarity.Rarity.RARE, 8)
	_check(split.salvage(junk) == 0.0, "no sack, no salvage")
	wear.call(split.stash(), Item.rolled_unique("rag_and_bone_sack", rng, 1))
	_check(split.salvage(junk) > 0.0, "the sack among the heirlooms pays for what the bag throws away")

	# What is left when the world is.
	var leaving := Inventory.new()
	leaving.gold = 5000.0
	leaving.level = 20
	leaving.kills = 900
	leaving.tips = ["first_item"]
	leaving.note_unique("metronome")
	leaving.add_orb(OrbTable.orbs()[0], 3)
	leaving.walls_credited = 2
	leaving.items.append(_piece(ItemRarity.Rarity.ELITE, 20))
	var held := _piece(ItemRarity.Rarity.RARE, 15)
	var on_doll := _piece(ItemRarity.Rarity.RARE, 18)
	leaving.stash().items.append(held)
	wear.call(leaving.stash(), on_doll)
	var next := leaving.transcended()
	_check(next.gold == 0.0 and next.level == 1 and next.total() == 0 and next.total_orbs() == 0
			and next.equipment.worn.is_empty() and next.walls_credited == 0, "the world's things stay in it")
	_check(next.kills == 900 and next.tips == ["first_item"] and next.uniques_found == ["metronome"]
			and next.first_sword_taken and next.first_orb_taken, "what the player knows goes along")
	_check(next.stash().total() == 1 and next.stash().items[0].level == 1 and next.stash().items[0].safe_level == 15,
			"the stash goes along, at level 1")
	var still_on: Item = next.stash().equipment.items()[0]
	_check(still_on.level == 1 and still_on.safe_level == 18, "and the heirlooms' doll stays dressed")
	_check(next.raise_heirlooms(16) and next.stash().items[0].level == 15 and still_on.level == 16,
			"both climb with the land charted, the stash's and the doll's, each no further than it had been")
	_check(held.level == 15 and on_doll.level == 18, "the inventory that was left is untouched, should the write fail")

	# A save from when there were super orbs (or a version 14 save's picks) reads with nothing lost.
	leaving.save(TEST_PATH)
	var old_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_PATH))
	old_save["super_orbs"] = 2
	old_save["heirloom_picks"] = 2
	SafeFile.write(TEST_PATH, JSON.stringify(old_save))
	var problem: Array = []
	var read := Inventory.load_from(TEST_PATH, problem)
	_check(problem.is_empty() and read.stash().total() == 1, "a save holding super orbs still reads")
	_clear_save()
	_check(_test_curses() == true, "curse tests ran to the end")
	_check(_test_more_curses() == true, "second batch curse tests ran to the end")

	# The pages. The ordinary bag makes no heirloom; a transcension's does, at its foot, and writes
	# nothing: the whole transcension is one write, and the main scene's.
	var owner := Inventory.new()
	owner.tips.append(BagPage.SKIP_CONFIRM + "discard_heirloom")
	var treasure := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 6)
	owner.items.append(treasure)
	var bag_page := BagPage.new(owner, TEST_PATH, 2.0)
	root.add_child(bag_page)
	await process_frame
	bag_page._select_item(0)
	_check(_deep_button(bag_page, "Make heirloom") == null, "the bag itself makes no heirloom")
	bag_page.queue_free()
	var made: Array = []
	var choosing := BagPage.new(owner, "", 2.0, false, true)
	choosing.heirloom_made.connect(func(item: Item) -> void: made.append(item))
	root.add_child(choosing)
	await process_frame
	_check(_deep_button(choosing, "Make heirloom").disabled, "with nothing open its Make heirloom is dead")
	choosing._select_item(0)
	var make := _deep_button(choosing, "Make heirloom")
	_check(not make.disabled and _deep_button(choosing, "Equip") == null and _deep_button(choosing, "Discard") == null,
			"an open piece can be made one, and there is nothing else to do with it")
	make.pressed.emit()
	_check(owner.items.has(treasure) and choosing._confirm != null, "which asks first")
	_deep_button(choosing._confirm, "Keep").pressed.emit()
	_check(owner.stash().items.has(treasure) and made == [treasure],
			"and Keep does it")
	_check(not FileAccess.file_exists(TEST_PATH), "and writes nothing")
	choosing.queue_free()
	# The black screen asks for a name for it, which it goes by from then on, through the save as well.
	var black := TranscendPage.new(owner, 2.0)
	root.add_child(black)
	await process_frame
	black._name_heirloom(treasure)
	var naming: Array = black.get_children().filter(func(child: Node) -> bool: return child is TextPrompt)
	_check(naming.size() == 1, "making one asks for its name")
	(naming[0] as TextPrompt).entered.emit("  Fang ")
	var named := Item.from_dict(treasure.to_dict())
	_check(treasure.display_name() == "Fang" and named.nickname == "Fang" and named.base_name() == "Wooden Sword",
			"and the name it is given is its name, in the save too")
	(naming[0] as TextPrompt).entered.emit("Wooden Sword")
	_check(treasure.nickname.is_empty(), "its own name is no name")
	black.queue_free()

	# No tray over the heirlooms on the black screen.
	var heirlooms := BagPage.new(owner, "", 2.0, true, true)
	root.add_child(heirlooms)
	await process_frame
	_check(not heirlooms._orb_tray.visible and heirlooms._orb_tray.get_child_count() == 0,
			"the black screen's heirlooms have no orbs to press")
	heirlooms.queue_free()
	var page := BagPage.new(owner, TEST_PATH, 2.0, true)
	root.add_child(page)
	await process_frame
	_check(_by_tooltip(page, "Auto") == null and _by_tooltip(page._sections, "Discard ") == null,
			"an heirloom's level has no Auto and no bin")
	page.shop(PackedStringArray([TownServices.GEAR]))
	page._select_item(0)
	_check(_deep_button(page, "Sell") == null and _deep_button(page, "Discard") != null,
			"no counter buys one: Discard stays Discard")
	_deep_button(page, "Discard").pressed.emit()
	_check(owner.stash().items.has(treasure) and page._confirm != null,
			"throwing one away asks, even with the question ticked away")
	_deep_button(page._confirm, "Discard").pressed.emit()
	_check(owner.stash().total() == 0, "gone")
	page.queue_free()
	await process_frame
	return true


## Tiers: the same average a modifier always had, a top about twice what it was, and a tier that
## moves with the piece's level and with nothing else.
func _test_mod_tiers() -> bool:
	var falloff := ModifierTable.TIER_FALLOFF
	for id: String in ["increased_damage", "global_increased_damage", "added_crit_damage", "added_crit", "added_damage"]:
		for level: int in [1, 5, 20]:
			var sum := 0.0
			var weights := 0.0
			for tier in range(1, level + 1):
				var band := ModifierTable.band_for(id, tier)
				sum += pow(falloff, level - tier) * (int(band[0]) + int(band[1])) / 2.0
				weights += pow(falloff, level - tier)
			var old := _old_band(id, level)
			var target := (float(old[0]) + float(old[1])) / 2.0
			_check(absf(sum / weights - target) <= maxf(0.5, target * 0.02),
					"%s at level %d averages what it did: %.1f against %.1f" % [id, level, sum / weights, target])
	_check(ModifierTable.band_for("increased_damage", 1) == ModifierTable.MODS["increased_damage"]["range"],
			"and tier 1 is the band as written")

	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var total := 0.0
	for i in 2000:
		var mod := ModifierTable.rolled_mod("increased_damage", rng, 20)
		var under := int(mod.get("under", 0))
		_check(under >= 0 and under < 20 and (under > 0) == mod.has("under"), "a tier from 1 to the level: %s" % mod)
		total += int(mod["value"])
	var old_20 := _old_band("increased_damage", 20)
	var target_20 := (float(old_20[0]) + float(old_20[1])) / 2.0
	_check(absf(total / 2000.0 - target_20) < target_20 * 0.05,
			"two thousand rolls average what they did: %.1f against %.1f" % [total / 2000.0, target_20])
	for id: String in ["added_fight_clock", "added_elite_chance"]:
		_check(not ModifierTable.tiered(id) and not ModifierTable.rolled_mod(id, rng, 20).has("under"),
				"%s has one band, and so no tier" % id)

	# A Divinity moves the tier and the number with it; the smith moves neither.
	var sword := Item.rolled("Wooden Sword", ItemRarity.Rarity.ELITE, rng, 20)
	for i in 10:
		OrbTable.apply("Orb of Divinity", sword, rng)
	for mod in sword.mods:
		var band := ModifierTable.band_for(str(mod["id"]), sword.tier_of(mod))
		_check(int(mod["value"]) >= int(band[0]) and int(mod["value"]) <= int(band[1]),
				"and rolls inside it: %s in %s" % [mod, band])
	# A line with one band at every level (+1 Attack Speed) has no tier to keep: `tier_of` is the piece's level.
	var tier_of := func(mod: Dictionary) -> int:
		return sword.tier_of(mod) if ModifierTable.tiered(str(mod["id"])) else 0
	var tiers := sword.mods.map(tier_of)
	var values := sword.mods.map(func(mod: Dictionary) -> int: return int(mod["value"]))
	_check(Blacksmith.upgrade(sword, 99, _never_breaks()), "the hammer lands")
	_check(sword.mods.map(tier_of) == tiers
			and sword.mods.map(func(mod: Dictionary) -> int: return int(mod["value"])) == values,
			"an upgrade is a level and leaves every tier and number (%s %s -> %s)" % [tiers, values, sword.mods])

	# A line saved before there were tiers keeps its number and is given the tier that holds it.
	var saved := sword.to_dict()
	saved["mods"] = [{"id": "increased_damage", "value": roundi(old_20[0])}]
	var old_piece := Item.from_dict(saved)
	var line: Dictionary = old_piece.mods[0]
	var fitted := ModifierTable.band_for("increased_damage", old_piece.tier_of(line))
	_check(int(line["value"]) == roundi(old_20[0]) and int(line.get("under", 0)) > 0
			and int(fitted[0]) <= int(line["value"]) and int(line["value"]) <= int(fitted[1]),
			"an old line keeps its number, in a tier that holds it: %s in %s" % [line, fitted])
	_check(Item.from_dict(old_piece.to_dict()).mods == old_piece.mods, "and the save keeps the tier")
	_check(old_piece.mod_lines(true)[0].ends_with(" T%d" % old_piece.tier_of(line))
			and not old_piece.mod_lines()[0].contains(" T"), "which only a detailed line writes")
	return true


## What a piece asks before it goes on (`LootTable.requirement`, `Inventory.why_not_equip`): nothing
## up to `NEEDS_FROM` or on jewellery, its kind's attribute past it, met by both dolls but never by
## the piece itself or by what the swap takes off.
func _test_attribute_requirements() -> bool:
	var past := LootTable.NEEDS_FROM + 5
	_check(LootTable.requirement("Wooden Sword", LootTable.NEEDS_FROM).is_empty(), "nothing asked up to the grace")
	_check(LootTable.requirement("Gold Ring", past).is_empty(), "jewellery asks nothing")
	_check(LootTable.requirement("Bone Knife", past)[0] == "dexterity"
			and LootTable.requirement("Wooden Torch", past)[0] == "intelligence", "each kind asks its own")
	var needs: int = LootTable.requirement("Wooden Sword", past)[1]
	_check(needs > 0 and LootTable.requirement("Wooden Sword", past + 1)[1] > needs, "and more a level")
	var strong := func(points: int) -> Item:
		var ring := Item.new()
		ring.type = "Iron Band"
		ring.stats = Item.scaled_stats(ring.type, 1)
		ring.mods = [{"id": "added_strength", "value": points}]
		return ring

	var bag := Inventory.new()
	var sword := _piece(ItemRarity.Rarity.COMMON, past)
	bag.items.append(sword)
	_check(bag.why_not_equip(sword, Equipment.Socket.WEAPON) == "Needs %d Strength" % needs
			and not bag.equip(sword, Equipment.Socket.WEAPON), "a bare player cannot wear it")
	sword.mods = [{"id": "added_strength", "value": needs}]
	_check(not bag.can_equip(sword, Equipment.Socket.WEAPON), "its own strength does not lift it")
	bag.equipment.equip(Equipment.Socket.RING_LEFT, strong.call(needs))
	_check(bag.equip(sword, Equipment.Socket.WEAPON), "a ring's strength does")
	# A second sword asking the same, over a first that carries the strength: the swap takes it off.
	var worn := Inventory.new()
	var carrier := _piece(ItemRarity.Rarity.COMMON, 1)
	carrier.mods = [{"id": "added_strength", "value": needs}]
	worn.equipment.equip(Equipment.Socket.WEAPON, carrier)
	var next := _piece(ItemRarity.Rarity.COMMON, past)
	worn.items.append(next)
	_check(not worn.can_equip(next, Equipment.Socket.WEAPON), "what the swap takes off does not count")
	# Both dolls: a ring among the heirlooms meets the bag's piece, and the bag's ring an heirloom's.
	var two := Inventory.new()
	two.stash().equipment.equip(Equipment.Socket.RING_LEFT, strong.call(needs))
	var mine := _piece(ItemRarity.Rarity.COMMON, past)
	two.items.append(mine)
	_check(two.can_equip(mine, Equipment.Socket.WEAPON), "the heirlooms' strength counts for the bag")
	var heir := Inventory.new()
	heir.equipment.equip(Equipment.Socket.RING_LEFT, strong.call(needs))
	var kept := _piece(ItemRarity.Rarity.COMMON, past)
	heir.stash().items.append(kept)
	_check(heir.stash().can_equip(kept, Equipment.Socket.WEAPON), "and the bag's for the heirlooms")
	_check(heir.equipment.worn.size() == 1 and two.stash().equipment.worn.size() == 1,
			"asking takes nothing off either doll")
	return true

## The bag's green arrow: something gained and nothing lost against what Equip would take off.
func _test_upgrade_mark() -> bool:
	# Level 5 and under: those ask for no attribute (`LootTable.requirement`), so only the stats decide.
	var player := Inventory.new()
	var worn := player.equipment
	var low := _piece(ItemRarity.Rarity.COMMON, 1)
	_check(BagPage.is_upgrade(low, player), "anything beats a bare socket")
	var mid := _piece(ItemRarity.Rarity.COMMON, 3)
	worn.equip(Equipment.Socket.WEAPON, mid)
	_check(not BagPage.is_upgrade(low, player), "a weaker sword is no upgrade")
	_check(BagPage.is_upgrade(_piece(ItemRarity.Rarity.COMMON, 5), player), "a stronger one is")
	_check(not BagPage.is_upgrade(_piece(ItemRarity.Rarity.COMMON, 3), player), "an equal one gains nothing")
	_check(not BagPage.is_upgrade(mid, player), "and the worn piece is never its own upgrade")
	# Stronger, but it asks for Strength the player does not have: Equip would refuse it, so no arrow.
	var heavy := _piece(ItemRarity.Rarity.COMMON, 20)
	_check(not LootTable.requirement(heavy.type, heavy.level).is_empty()
			and not BagPage.is_upgrade(heavy, player), "nor is one the player cannot put on")
	return true


## The bag is read level-major, for the player looking for a piece.
func _test_bag_order() -> bool:
	var bag := Inventory.new()
	# Added oldest first. Two at level 5, so the tie-break inside a rarity is exercised too.
	var l5_common_old := _piece(ItemRarity.Rarity.COMMON, 5)
	var l5_common_new := _piece(ItemRarity.Rarity.COMMON, 5)
	var l5_rare := _piece(ItemRarity.Rarity.RARE, 5)
	var l9_common := _piece(ItemRarity.Rarity.COMMON, 9)
	var l2_elite := _piece(ItemRarity.Rarity.ELITE, 2)
	for piece: Item in [l5_common_old, l5_common_new, l5_rare, l9_common, l2_elite]:
		bag.add(piece)

	var read: Array[Item] = []
	for i in bag.order():
		read.append(bag.items[i])
	_check(read == [l9_common, l5_rare, l5_common_new, l5_common_old, l2_elite],
			"the bag reads by level, then rarity, then newest first")
	_check(bag.levels() == [9, 5, 2], "and the sections run highest level first")
	_check(bag.count_at(5) == 3 and bag.count_at(9) == 1 and bag.count_at(1) == 0,
			"with the right number in each")

	# An orb lifts the older common past the rare, but the open bag sorts by what it was.
	l5_common_old.rarity = ItemRarity.Rarity.ELITE
	read.clear()
	for i in bag.order({l5_common_old: ItemRarity.Rarity.COMMON}):
		read.append(bag.items[i])
	_check(read == [l9_common, l5_rare, l5_common_new, l5_common_old, l2_elite],
			"a piece held at its old rarity keeps its place")
	_check(bag.items[bag.order()[1]] == l5_common_old, "and sorted afresh it moves up")
	return true


## The bag has a bottom to it, and going past it destroys nothing: it overencumbers the player.
func _test_capacity() -> bool:
	var bag := Inventory.new()
	for i in Inventory.CAPACITY:
		bag.add(_piece(ItemRarity.Rarity.RARE, 5))
	_check(bag.total() == Inventory.CAPACITY, "the bag fills to the cap")
	_check(bag.is_full() and bag.room_left() == 0, "and says it is full")
	_check(not bag.encumbered(), "which is not yet too heavy")

	var common := _piece(ItemRarity.Rarity.COMMON, 9)
	bag.add(common)
	_check(bag.total() == Inventory.CAPACITY + 1 and bag.items.has(common),
			"a find past the cap goes in all the same")
	_check(bag.encumbered() and bag.room_left() == 0, "and leaves the player overencumbered")

	# A swap takes one out for one back, so an over-full bag may still make it; a two-hander that
	# hands two back may not.
	var worn_blade := _piece(ItemRarity.Rarity.RARE, 4)
	bag.equipment.equip(Equipment.Socket.WEAPON, worn_blade)
	_check(bag.can_equip(bag.items[0], Equipment.Socket.WEAPON), "an over-full bag can still swap one for one")
	bag.remove(common)
	bag.equipment.unequip(Equipment.Socket.WEAPON)
	_check(not bag.encumbered(), "back at the cap the weight is gone")

	# Taking a piece off is the one thing the player can do that grows the bag, so it refuses rather
	# than destroying something to make room for a piece they only wanted a closer look at.
	var worn := _piece(ItemRarity.Rarity.RARE, 4)
	bag.equipment.equip(Equipment.Socket.WEAPON, worn)
	_check(bag.is_full(), "the bag is still full")
	_check(not bag.unequip(Equipment.Socket.WEAPON), "a full bag refuses to take a piece back")
	_check(bag.equipment.item_at(Equipment.Socket.WEAPON) == worn, "so it stays on")
	bag.remove(bag.items[0])
	_check(bag.unequip(Equipment.Socket.WEAPON), "with one square free it comes off")
	_check(bag.equipment.item_at(Equipment.Socket.WEAPON) == null and bag.items.has(worn),
			"and is in the bag")
	return true


## The loot filter, the sixth wall's (`Inventory.leaves_behind`, `Settings.filter_*`): nothing until the
## wall has fallen in some world, then the least rarity and material, a level counted down from the find's
## land, and ascended pieces only -- never a unique, a kind with one material never short of one, a skill
## stone by its rarity alone -- and a level's own rule all along.
func _test_loot_filter() -> bool:
	# The item level of the land every find here drops on.
	const LAND := 12
	var player := Inventory.new()
	var plain := _piece(ItemRarity.Rarity.COMMON, 3)
	Settings.filter_rarity = ItemRarity.Rarity.RARE
	Settings.filter_below = 0
	_check(not player.leaves_behind(plain, LAND), "before the sixth wall the filter is not there")
	player.set_autodiscard(3, true)
	_check(player.leaves_behind(plain, LAND), "but a level's own rule always is")
	player.set_autodiscard(3, false)
	player.farthest_land = MapBuilder.START_LAND_RADIUS + 6 * MapBuilder.WALL_STEP
	Settings.filter_rarity = 0
	Settings.filter_below = Settings.FILTER_BELOW_ANY
	_check(not player.leaves_behind(plain, LAND), "a filter keeping everything leaves nothing")

	Settings.filter_rarity = ItemRarity.Rarity.RARE
	var rare := _piece(ItemRarity.Rarity.RARE, 3)
	_check(player.leaves_behind(plain, LAND) and not player.leaves_behind(rare, LAND),
			"under the least rarity it is left")
	var unique := _piece(ItemRarity.Rarity.UNIQUE, 1)
	_check(not player.leaves_behind(unique, LAND), "a unique never is")
	Settings.filter_rarity = 0

	Settings.filter_below = LAND - 5
	_check(player.leaves_behind(plain, LAND) and not player.leaves_behind(_piece(ItemRarity.Rarity.COMMON, 5), LAND),
			"more levels under its land than the filter allows, it is left")
	_check(not player.leaves_behind(plain, 3 + Settings.filter_below),
			"and the same find on land nearer its level is kept")
	Settings.filter_below = Settings.FILTER_BELOW_ANY

	Settings.filter_material = 2
	var steel := _piece(ItemRarity.Rarity.COMMON, 6)
	steel.type = "Steel Sword"
	var ring := _piece(ItemRarity.Rarity.COMMON, 6)
	ring.type = "Gold Ring"
	_check(player.leaves_behind(plain, LAND) and not player.leaves_behind(steel, LAND),
			"a wooden sword is short of steel, a steel one is not")
	_check(not player.leaves_behind(ring, LAND), "jewellery has one material and is never short of one")
	# A kind that names its own levels is worth the material of each: the torch's three are the
	# plainest's, steel's and the masterwork's, and the greaves begin at iron.
	var left := func(type: String) -> bool:
		var item := _piece(ItemRarity.Rarity.COMMON, 6)
		item.type = type
		return player.leaves_behind(item, LAND)
	_check(left.call("Wooden Torch") and not left.call("Blazing Torch")
			and left.call("Iron Greaves") and not left.call("Steel Greaves"),
			"a Blazing Torch and Steel Greaves are steel's, a Wooden Torch and Iron Greaves short of it")
	Settings.filter_material = LootTable.TIER_MIN_LEVEL.size() - 1
	_check(left.call("Blazing Torch") and not left.call("Masterwork Torch")
			and not left.call("Masterwork Greaves") and not left.call("Masterwork Sword"),
			"and masterwork only keeps the Masterwork Torch with every other masterwork")
	Settings.filter_material = 0

	Settings.filter_ascended = true
	var ascended := _piece(ItemRarity.Rarity.COMMON, 3)
	ascended.plus = 1
	_check(player.leaves_behind(plain, LAND) and not player.leaves_behind(ascended, LAND), "ascended only keeps a +1")
	var stone := _node("Dexterity Node", "global_increased_attack_speed")
	Settings.filter_rarity = ItemRarity.Rarity.RARE
	player.set_autodiscard(stone.level, true)
	_check(not player.leaves_behind(stone, LAND), "a skill node is never left behind, by the filter or a level's rule")
	player.set_autodiscard(stone.level, false)
	Settings.filter_ascended = false
	Settings.filter_rarity = ItemRarity.Rarity.UNIQUE
	_check(player.leaves_behind(_piece(ItemRarity.Rarity.ELITE, 3), LAND) and not player.leaves_behind(unique, LAND)
			and not player.leaves_behind(stone, LAND), "uniques only leaves an epic, keeping the uniques and the nodes")
	Settings.filter_rarity = 0
	Settings.filter_ascended = false
	return true


## A level the player is done with: cleared once, and then told not to come back.
func _test_autodiscard() -> bool:
	var bag := Inventory.new()
	for level in [3, 3, 7]:
		bag.add(_piece(ItemRarity.Rarity.COMMON, level))
	_check(not bag.autodiscards(3), "nothing is autodiscarded to begin with")

	bag.set_autodiscard(3, true)
	_check(bag.autodiscards(3) and not bag.autodiscards(7), "a rule covers one level")
	bag.set_autodiscard(3, true)
	_check(bag.autodiscard.size() == 1, "and setting it twice is setting it once")
	# The rule is about what arrives. What is already held is the other button's business, and a rule
	# that emptied the section would leave a player who meant "no more of these" short three pieces.
	_check(bag.count_at(3) == 2, "turning a rule on leaves what is already held alone")

	bag.set_autodiscard(3, false)
	_check(not bag.autodiscards(3), "and it can be turned off again")
	bag.set_autodiscard(3, true)

	var gone := bag.discard_level(3)
	_check(gone.size() == 2 and bag.count_at(3) == 0, "Clear empties exactly that level")
	_check(bag.count_at(7) == 1, "and leaves the others")
	# The section survives its items, or the rule would have nowhere left to be turned off.
	_check(bag.levels() == [7, 3], "a level with a rule and nothing in it keeps its heading")
	bag.set_autodiscard(3, false)
	_check(bag.levels() == [7], "and loses it once the rule goes too")

	# A locked piece is passed by, and stays locked across a save.
	var kept := _piece(ItemRarity.Rarity.COMMON, 7)
	kept.locked = true
	bag.add(kept)
	gone = bag.discard_level(7)
	_check(gone.size() == 1 and bag.items == [kept], "Clear and Sell all leave a locked piece")
	_check(Item.from_dict(kept.to_dict()).locked, "and the lock is saved")
	_check(not Item.from_dict(gone[0].to_dict()).locked, "an unlocked one reads back unlocked")
	return true


## Skill nodes as items (the user's, 2026-10-08): carried and crafted like gear and never worn. A stone's
## tier lifts its lines and picks its disc, its connectors are saved with it, and a capstone is a leaf
## of unique rarity whose lines are its row's and which no orb touches.
func _test_stones() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	# Each base's pool is its own list (`SkillTree.LINES`), unlocked by item level whatever the tier (the
	# user's, 2026-12-08), never the lines any piece of gear may carry; ranks are on every base from level 1.
	for type: String in SkillTree.BASES:
		var first := ModifierTable.pool_for(type, 1)
		var deepest := ModifierTable.pool_for(type)
		_check("added_stone_ranks" in first, "%s may roll ranks from level 1" % type)
		_check(first.size() < deepest.size(), "%s unlocks lines as its level rises" % type)
		for id in first:
			_check(id in deepest, "%s keeps %s at a higher level" % [type, id])
		for id in deepest:
			_check(ModifierTable.MODS[id]["kind"] != ModifierTable.Kind.PERCENT,
					"%s rolls no percent of its own (%s)" % [type, id])
		_check(ModifierTable.pool_for(type, 0).is_empty(), "%s below level 1 has nothing to roll" % type)
	for tier in range(2, SkillTree.MOST_TIER + 1):
		_check(ModifierTable.weight_of("added_stone_ranks", tier) < ModifierTable.weight_of("added_stone_ranks", tier - 1),
				"ranks are drawn less at tier %d than at %d" % [tier, tier - 1])
	_check(ModifierTable.weight_of("added_damage", 1) == ModifierTable.weight_of("added_damage", 9),
			"and no other line's weight moves with the tier")
	# The ranks line is tiered, its band written by the tier: the table's `range` at T1, and `per_tier`
	# more on each end a tier past it.
	_check(ModifierTable.tiered("added_stone_ranks"), "the ranks line has tiers")
	var ranks: Dictionary = ModifierTable.MODS["added_stone_ranks"]
	for tier: int in [1, 2, 5, 26]:
		var band := [int(ranks["range"][0]) + int(ranks["per_tier"][0]) * (tier - 1),
				int(ranks["range"][1]) + int(ranks["per_tier"][1]) * (tier - 1)]
		_check(ModifierTable.band_for("added_stone_ranks", tier) == band,
				"ranks at T%d roll %s" % [tier, ModifierTable.band_for("added_stone_ranks", tier)])
	_check("added_spawn_speed" in ModifierTable.pool_for("Dexterity Node")
			and not "added_spawn_speed" in ModifierTable.pool_for("Strength Node"),
			"spawn speed is the dexterity stone's, not every stone's")
	_check("added_fight_clock" in ModifierTable.pool_for("Dexterity Node")
			and not "added_fight_clock" in ModifierTable.pool_for("Intelligence Node"),
			"and so is the fight clock")
	# An orb draws from what the stone's level unlocks, as the drop does, and a deep tier unlocks nothing more.
	var shallow := Item.rolled("Strength Node", ItemRarity.Rarity.ELITE, rng, 4, SkillTree.MOST_TIER, 0)
	for i in 20:
		OrbTable._reroll_at(shallow, ItemRarity.Rarity.ELITE, rng)
		for mod in shallow.mods:
			_check(SkillTree.LINES["Strength Node"][mod["id"]] <= 4, "an orb on a level 4 stone rolls %s" % mod["id"])
	# So does every other hand that gives a stone a line -- the drop, a reroll round a line held fast, an
	# Augmentation: each hands on the stone's level, and none the whole pool.
	var held := Item.rolled("Strength Node", ItemRarity.Rarity.ELITE, rng, 4, 1, 0)
	held.hold(0, "bound")
	var roomy := Item.rolled("Strength Node", ItemRarity.Rarity.ELITE, rng, 4, 1, 0)
	for i in 20:
		OrbTable._reroll_at(held, ItemRarity.Rarity.ELITE, rng)
		roomy.mods.pop_back()
		_check(OrbTable.apply("Orb of Augmentation", roomy, rng), "a tier I stone takes an Augmentation")
		for made: Item in [held, roomy, Item.rolled("Strength Node", ItemRarity.Rarity.ELITE, rng, 4, 1, 0)]:
			for mod in made.mods:
				_check(SkillTree.LINES["Strength Node"][mod["id"]] <= 4, "a level 4 stone is given %s" % mod["id"])

	var stone := Item.rolled("Strength Node", ItemRarity.Rarity.RARE, rng, 4, 3, 2)
	_check(stone.is_stone() and stone.stone_tier == 3 and stone.connectors == 2, "a stone keeps its shape")
	_check(stone.mod_level() == stone.level, "its lines read their bands at its level, whatever its tier")
	_check(stone.mods.size() == 2, "a rare stone carries two lines (%d)" % stone.mods.size())
	_check(stone.icon() == LootTable.icon("Strength Node", 3, 2)
			and LootTable.icon_path("Strength Node", 3, 2).ends_with("str_3_2.png"),
			"and wears its tier's disc with a peak a connector")
	_check(SkillTree.shape_text(stone) == "Tier 3 · 2 connectors", SkillTree.shape_text(stone))
	var back := Item.from_dict(stone.to_dict())
	_check(back != null and back.stone_tier == 3 and back.connectors == 2 and back.mods == stone.mods,
			"a stone reads back the stone it was")
	var saved_as_stone := stone.to_dict()
	saved_as_stone["type"] = "Strength Stone"
	_check(Item.from_dict(saved_as_stone).type == "Strength Node", "and one saved under its old name is a node now")
	_check(not Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng).is_stone(), "a sword is no stone")

	# The orbs work on a stone as on gear, to a stone's count: one line a step.
	var crafted := Item.rolled("Dexterity Node", ItemRarity.Rarity.UNCOMMON, rng, 1)
	_check(crafted.stone_tier == 1 and crafted.mods.size() == 1, "a stone is tier 1 at the least")
	_check(not OrbTable.can_apply("Orb of Augmentation", crafted), "an uncommon stone's one line is all it holds")
	_check(OrbTable.apply("Orb of Alchemy", crafted, rng) and crafted.mods.size() == 2,
			"an Alchemy makes it rare, with two (%d)" % crafted.mods.size())
	_check(OrbTable.apply("Orb of Divinity", crafted, rng), "and a Divine rerolls it")

	# A capstone: a leaf of its base at unique rarity, its row's lines, its old badge, and a unique's orbs alone.
	var cap := Item.rolled_capstone("titan", 2, rng, 5)
	_check(cap.rarity == ItemRarity.Rarity.UNIQUE and cap.connectors == 0 and cap.type == "Strength Node"
			and cap.stone_tier == 2, "a capstone is a unique-rarity leaf of its base")
	_check(cap.mods.map(func(mod: Dictionary) -> String: return mod["id"]) == SkillTree.CAPSTONES["titan"]["mods"],
			"carrying its row's lines")
	_check(cap.display_name() == "Titan" and not cap.effect_text().is_empty() and cap.icon() == SkillTree.icon("titan"),
			"under its own name, rule and badge")
	for orb: String in OrbTable.ORBS:
		if orb not in OrbTable.ON_UNIQUES:
			_check(not OrbTable.can_apply(orb, cap) and not OrbTable.why_not(orb, cap).is_empty(),
					"%s leaves a capstone alone" % orb)
	var cap_ids := cap.mods.map(func(mod: Dictionary) -> String: return mod["id"])
	for orb: String in OrbTable.ON_UNIQUES:
		if OrbTable.can_apply(orb, cap):
			_check(OrbTable.apply(orb, cap, rng) and cap.capstone == "titan"
					and cap.mods.map(func(mod: Dictionary) -> String: return mod["id"]) == cap_ids,
					"%s changes a capstone's numbers, keeping its lines" % orb)
	var cap_back := Item.from_dict(cap.to_dict())
	_check(cap_back != null and cap_back.capstone == "titan" and cap_back.stone_tier == 2
			and cap_back.rarity == ItemRarity.Rarity.UNIQUE, "a capstone reads back whole")
	var retired := cap.to_dict()
	retired["capstone"] = "retired"
	_check(Item.from_dict(retired) == null, "and one this build no longer has goes whole")

	# Never an heirloom, spared by the bin with the uniques, and nothing worn for the card to compare with.
	var bag := Inventory.new()
	bag.add(stone)
	bag.add(cap)
	_check(not bag.can_make_heirloom(stone), "a stone is never an heirloom")
	bag.discard_level(5, false)
	_check(bag.items.has(cap), "the bin spares a capstone with the uniques")
	var card := ItemCard.new(1.0)
	card.equipment = bag.equipment
	_check(card.worn_for(stone) == null, "a stone has nothing worn to compare against")
	card.free()
	return true


## The bag's filter tabs: a slot's tab shows only that slot's pieces and the levels holding one, and a
## level's bin under it takes only what it stands over.
func _test_bag_filter() -> bool:
	_clear_save()
	var piece := func(type: String, level: int) -> Item:
		var item := _piece(ItemRarity.Rarity.COMMON, level)
		item.type = type
		return item
	var bag := Inventory.new()
	for row: Array in [["Iron Sword", 3], ["Gold Ring", 3], ["Gold Ring", 7], ["Iron Greaves", 5]]:
		bag.add(piece.call(row[0], row[1]))
	var gone := bag.discard_level(3, true, "ring")
	_check(gone.size() == 1 and gone[0].type == "Gold Ring" and bag.count_at(3) == 1,
			"a level's discard given a slot takes only that slot's pieces")
	bag.add(piece.call("Gold Ring", 3))
	bag.set_autodiscard(9, true)

	var page := BagPage.new(bag, TEST_PATH, 2.0)
	root.add_child(page)
	await process_frame
	var tabs: Array = page._filter_tabs.get_children().filter(func(n: Node) -> bool: return n is Button)
	_check(tabs.size() == BagPage.FILTERS.size(), "a tab a filter")
	_check(page._filter_tabs.get_combined_minimum_size().x <= BagPage.WIDTH, "and they fit the bag's width")
	var shown := func() -> Array:
		return page._sections.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is ItemSlot) \
				.map(func(slot: ItemSlot) -> String: return slot.item.type)
	var headings := func() -> int:
		return page._sections.get_children().filter(func(n: Node) -> bool: return n is HBoxContainer).size()
	_check(shown.call().size() == 4 and headings.call() == 4, "every piece and level with nothing picked")

	tabs.filter(func(b: Button) -> bool: return b.tooltip_text == "Rings")[0].pressed.emit()
	await process_frame
	_check(shown.call() == ["Gold Ring", "Gold Ring"], "Rings shows the rings alone (%s)" % [shown.call()])
	# Levels 7 and 3 hold one; 5 holds only boots and goes; 9 holds nothing but a rule and stays.
	_check(headings.call() == 3, "and the levels holding one, and a rule's empty level")
	page._drop_level(3, false)
	_check(bag.count_at(3) == 1 and bag.items.any(func(i: Item) -> bool: return i.type == "Iron Sword"),
			"a level's bin under the filter leaves what it hides")

	tabs = page._filter_tabs.get_children().filter(func(n: Node) -> bool: return n is Button)
	tabs.filter(func(b: Button) -> bool: return b.tooltip_text == "All items")[0].pressed.emit()
	await process_frame
	_check(shown.call().size() == 3, "All items brings every piece back")

	# The skill stones' tab, the last: the stones alone.
	bag.add(Item.rolled("Dexterity Node", ItemRarity.Rarity.COMMON, RandomNumberGenerator.new(), 3))
	page.refresh()
	tabs = page._filter_tabs.get_children().filter(func(n: Node) -> bool: return n is Button)
	tabs.filter(func(b: Button) -> bool: return b.tooltip_text == "Skill nodes")[0].pressed.emit()
	await process_frame
	_check(shown.call() == ["Dexterity Node"], "Skill nodes shows the stones alone (%s)" % [shown.call()])
	page.queue_free()
	_clear_save()
	return true


## What level a drop comes out at: evenly anywhere up to what the tile allows, with rarity lifting
## the floor. The ceiling is what a tile is worth and not what it pays -- which is the reason to
## fight the same ground more than once.
func _test_level_rolls() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var steps := ItemRarity.NAMES.keys()
	for step: ItemRarity.Rarity in steps:
		_check(ItemRarity.LEVEL_FLOOR.has(step), "rarity %d has a level floor" % step)

	# Never outside the range, at any ceiling and any rarity. A ceiling of 1 is the case that would
	# break a floor allowed to climb past the top, and it is the middle of the map.
	for ceiling in range(1, 21):
		for step: ItemRarity.Rarity in steps:
			for i in 200:
				var level := ItemRarity.roll_level(step, ceiling, rng)
				_check(level >= 1 and level <= ceiling,
						"rarity %d rolled level %d under a ceiling of %d" % [step, level, ceiling])
				_check(level >= clampi(ceili(ceiling * float(ItemRarity.LEVEL_FLOOR[step])), 1, ceiling),
						"rarity %d rolled level %d, under its own floor at ceiling %d"
								% [step, level, ceiling])

	# Even, which is what makes a deep tile a chase rather than a payout: every level in the range
	# comes up, and no level is favoured beyond what this many draws can scatter.
	var ceiling := 8
	var seen := {}
	for i in ROLLS:
		var level := ItemRarity.roll_level(ItemRarity.Rarity.COMMON, ceiling, rng)
		seen[level] = int(seen.get(level, 0)) + 1
	var want := 1.0 / ceiling
	for level in range(1, ceiling + 1):
		_check(seen.has(level), "a common piece can roll level %d of %d" % [level, ceiling])
		var share := float(seen.get(level, 0)) / ROLLS
		_check(absf(share - want) < _tolerance(want, ROLLS),
				"level %d came up %.3f of the time, not the even %.3f" % [level, share, want])

	# The floors climb with rarity, so a better piece is never worth less for having rolled well.
	var floors: Array[float] = []
	for step: ItemRarity.Rarity in steps:
		floors.append(float(ItemRarity.LEVEL_FLOOR[step]))
	for i in floors.size() - 1:
		_check(floors[i] <= floors[i + 1], "rarity %d starts no higher up the range than %d" % [i, i + 1])
	_check(floors[0] == 0.0, "a common piece can roll the bottom of the range")

	# A body's drop: never past its tile and its tier, but a common body now and then one level past
	# its tile outright -- and only that one.
	for tier: EnemyRoster.Tier in LootTable.TIER_LEVEL:
		var most := 0
		for i in ROLLS:
			most = maxi(most, LootTable.drop_level(tier, 3, ItemRarity.Rarity.COMMON, rng))
		var want_most := 3 + maxi(int(LootTable.TIER_LEVEL[tier]), 1 if tier == EnemyRoster.Tier.COMMON else 0)
		_check(most == want_most, "a tier-%d body on a level-3 tile drops up to %d, not %d" % [tier, want_most, most])
	return true


## What a level is worth to a piece, and the promise that a piece never changes once it is rolled.
func _test_item_levels() -> bool:
	for stat: String in LootTable.STAT_LABELS:
		_check(LootTable.LEVEL_FLAT.has(stat), "%s says what a level is worth to it" % stat)

	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED

	# A level-1 piece is the piece the table describes times whatever its kind and its material are
	# worth, and nothing else: a level adds nothing at level 1, so what is left is the power alone.
	for type in LootTable.items():
		var plain := Item.rolled(type, ItemRarity.Rarity.COMMON, rng, 1)
		_check(plain.level == 1, "%s rolled at level 1 is level 1" % type)
		for stat: String in LootTable.stats_of(type):
			var raw := float(LootTable.stats_of(type)[stat]) * LootTable.power_of(type, stat)
			var want := snappedf(raw, 0.1) if stat in LootTable.RATE_STATS else float(roundi(raw))
			_check(is_equal_approx(float(plain.base_stats()[stat]), want),
					"a level-1 %s has %s %s, not %s" % [type, stat, plain.base_stats()[stat], want])

	# And a deeper one follows the curve, on a stat that starts small and one that starts large.
	for level in range(1, 21):
		var sword := Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng, level)
		_check(sword.level == level, "a sword rolled at level %d says so" % level)
		for stat: String in ["damage", "crit_damage"]:
			var want := LootTable.scale(stat, float(LootTable.stats_of("Wooden Sword")[stat]), level)
			_check(is_equal_approx(float(sword.base_stats()[stat]), float(roundi(want))),
					"a level-%d sword has %s %s, not the curve's %.2f"
							% [level, stat, sword.base_stats()[stat], want])
		# Damage is whole and gains a point about every two and a half levels (`LEVEL_FLAT`): never
		# less than the level before, always more than two levels back.
		var damage: float = sword.base_stats()["damage"]
		_check(is_equal_approx(damage, float(roundi(damage))), "a level-%d sword's damage is whole" % level)
		if level > 1:
			var under := Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng, level - 1)
			_check(damage >= float(under.base_stats()["damage"]),
					"a level-%d sword hits no softer than a level-%d one" % [level, level - 1])
		if level > 2:
			var lower := Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng, level - 2)
			_check(damage > float(lower.base_stats()["damage"]),
					"a level-%d sword hits harder than a level-%d one" % [level, level - 2])
		# A rate keeps its decimal, because it is read as one.
		var speed: float = sword.base_stats()["attack_speed"]
		_check(is_equal_approx(speed, snappedf(speed, 0.1)), "a level-%d sword's attack speed is a tenth" % level)

	# A probability may not be multiplied by a level. Every chance stat grows by its flat step alone,
	# so a deep set of gear cannot add up past certainty and make every hit a crit.
	for stat: String in LootTable.CHANCE_STATS:
		# Sight, the fight clock, the count of enemies, a bag's squares and a tree's ranks, depth and root points are
		# the ones in the list that are not probabilities, there so that a level cannot multiply them.
		_check(stat in LootTable.PERCENT_STATS or stat in ["sight", "fight_clock", "extra_enemies", "bag_slots",
				"strength_stones", "intelligence_stones", "dexterity_stones", "stone_ranks", "node_depth", "root_points"],
				"%s is written as a percentage" % stat)
		for level in [1, 10, 40]:
			var want := 5.0 + float(LootTable.LEVEL_FLAT[stat]) * float(level - 1)
			_check(is_equal_approx(LootTable.scale(stat, 5.0, level), want),
					"%s at level %d is %.1f, not %.1f" % [stat, level, LootTable.scale(stat, 5.0, level), want])
	var deep_sword := Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng, 30)
	_check(float(deep_sword.base_stats()["crit_chance"]) < Encounter.CRIT_CAP,
			"a level-30 sword's crit chance (%s%%) is still a chance" % deep_sword.base_stats()["crit_chance"])

	# The promise: once a piece is rolled it is that piece for good.
	var kept := Item.rolled("Wooden Sword", ItemRarity.Rarity.COMMON, rng, 6)
	var before := kept.base_stats().duplicate()
	var _other := Item.rolled("Wooden Sword", ItemRarity.Rarity.ELITE, rng, 19)
	_check(kept.base_stats() == before, "rolling another sword leaves the first one alone")
	var handed := kept.base_stats()
	handed["damage"] = 999.0
	_check(kept.base_stats() == before, "editing what base_stats() hands back leaves the item alone")
	var table_damage: Variant = LootTable.stats_of("Wooden Sword")["damage"]
	_check(table_damage == 1, "and the table itself was never written into: damage %s" % table_damage)

	# Modifiers grow with the level too, each kind its own way.
	for level in [1, 12]:
		var ring := Item.rolled("Gold Ring", ItemRarity.Rarity.ELITE, rng, level)
		for mod in ring.mods:
			var entry: Dictionary = ModifierTable.MODS[mod["id"]]
			var band: Array = entry["range"]
			var value := int(mod["value"])
			_check(value == roundi(value), "every modifier value is whole: %s" % mod)
			match entry["kind"]:
				ModifierTable.Kind.FLAT, ModifierTable.Kind.PERCENT, ModifierTable.Kind.GLOBAL:
					# In the band of the tier it drew; what the tiers add up to is `_test_mod_tiers`'.
					var tier_band := ModifierTable.band_for(mod["id"], ring.tier_of(mod))
					_check(ring.tier_of(mod) <= level and value >= int(tier_band[0]) and value <= int(tier_band[1]),
							"%s rolled %d at level %d, outside its tier's %s" % [mod["id"], value, level, tier_band])
				_:
					_check(value >= int(band[0]) and value <= int(band[1]),
							"a player buff keeps its written band: %s rolled %d" % [mod["id"], value])

	# Through the save and back, unchanged.
	var deep := Item.rolled("Ruby Amulet", ItemRarity.Rarity.RARE, rng, 14)
	var read := Item.from_dict(deep.to_dict())
	_check(read != null, "a levelled item round-trips")
	if read != null:
		_check(read.level == deep.level, "with its level: %d against %d" % [read.level, deep.level])
		_check(read.base_stats() == deep.base_stats(), "and every stat exactly, not nearly")
		_check(read.mods == deep.mods, "and every modifier")

	# A save from before pieces carried their own numbers: level 1, and the tables unscaled, which is
	# exactly what such a piece was worth on the day it was written.
	var old := Item.from_dict({"type": "Wooden Sword", "rarity": "common", "mods": []})
	_check(old != null, "an item with no level still loads")
	if old != null:
		_check(old.level == 1, "as a level-1 piece")
		_check(old.base_stats() == LootTable.stats_of("Wooden Sword"), "carrying the table as written")

	# And a piece saved with a stat its kind has since lost keeps it. A ring found today shows no Move
	# Speed; one already on a finger is frozen, and what the file holds is what it is worth.
	var ringed := Item.from_dict({"type": "Gold Ring", "rarity": "common", "level": 1,
			"stats": {"drop_rate": 5.0, "move_speed": 1.0}, "mods": []})
	_check(ringed != null, "a Gold Ring from an older save loads")
	if ringed != null:
		_check(is_equal_approx(float(ringed.base_stats().get("move_speed", 0.0)), 1.0),
				"with the Move Speed it was found with")
		_check(is_equal_approx(float(ringed.base_stats().get("drop_rate", 0.0)), 5.0), "and its drop rate")
	_check(not LootTable.stats_of("Gold Ring").has("move_speed"), "though a ring found today has none")
	# A stat the game no longer has at all is dropped on the way in, and a kind it no longer has
	# drops the whole piece: that is the migration for the health and the mage's gear that went.
	var gone := Item.from_dict({"type": "Iron Greaves", "rarity": "common", "level": 1,
			"stats": {"move_speed": 5.0, "health": 10.0, "armor": 3.0},
			"mods": [{"id": "added_health", "value": 8}, {"id": "added_armor", "value": 2}]})
	_check(gone != null and gone.base_stats() == {"move_speed": 5.0} and gone.mods.is_empty(),
			"a retired stat and a retired modifier are dropped")
	_check(Item.from_dict({"type": "Linen Robe", "rarity": "common", "level": 1}) == null,
			"and a retired kind is dropped whole")
	return true


## The kinds and their materials: how the drops are split between them, what a kind's power is worth
## against another's, what a material is worth on top of it, and the promise that the eight pieces the
## game shipped with are worth exactly what they always were.
func _test_kinds() -> bool:
	# What each slot was worth before there were kinds. Widening the table must not quietly change
	# which socket the player is filling -- only which of that socket's pieces turns up.
	# The bags and the three new offhands took what the helmets and the body armour left (2026-11-05).
	# Weapon, then offhand, rings, amulets and boots alike, bag last; no shield or buckler (the user's, 2026-11-08).
	var was := {"bag": 2, "boots": 3, "weapon": 12, "offhand": 9, "ring": 4, "amulet": 3}
	var weights := {}
	var total := 0
	var was_total := 0
	for slot: String in was:
		was_total += int(was[slot])
	for kind: String in LootTable.KINDS:
		var slot := str(LootTable.KINDS[kind]["slot"])
		var weight := int(LootTable.KINDS[kind]["weight"])
		if slot == SkillTree.SLOT:
			continue
		_check(weight > 0 or kind in ["broken_sword", "broken_torch", "shield", "buckler"], "%s can come up at all" % kind)
		weights[slot] = int(weights.get(slot, 0)) + weight
		total += weight
	_check(weights.size() == was.size(), "there are six slots (%s)" % [weights.keys()])
	for slot: String in was:
		var share := float(weights.get(slot, 0)) / total
		var want := float(was[slot]) / was_total
		_check(is_equal_approx(share, want),
				"the %s slot is %.4f of what drops, not the %.4f it always was" % [slot, share, want])

	# A kind's power is what makes a dagger a dagger: one base damage, three weapons out of it.
	var blades := {}
	for type: String in ["Bone Knife", "Wooden Sword", "Wooden Greatsword"]:
		blades[type] = float(Item.scaled_stats(type, 10)["damage"])
	_check(blades["Bone Knife"] < blades["Wooden Sword"]
			and blades["Wooden Sword"] < blades["Wooden Greatsword"],
			"a dagger hits under a sword hits under a greatsword: %s" % [blades])
	_check(LootTable.two_handed("Wooden Greatsword") and not LootTable.two_handed("Wooden Sword"),
			"and only the greatsword takes both hands")

	# A kind found in more than one material asks for an attribute past the first circle (`requirement`):
	# one with none would be the one piece of its level that goes on for nothing.
	for kind: String in LootTable.KINDS:
		if (LootTable.KINDS[kind]["tiers"] as Array).size() > 1:
			# A bag alone is free (the user's, 2026-11-05).
			_check(kind == "bag" or LootTable.KINDS[kind].get("needs", "") in SkillTree.ATTRIBUTES,
					"%s asks for an attribute" % kind)

	# A piece's material is the one its own unlock level names, whichever place it has in its kind's
	# list: what its power and the loot filter read.
	for type in LootTable.items():
		var row: Dictionary = LootTable.ITEMS[type]
		var levels: Array = LootTable.KINDS[row["kind"]].get("tier_levels", LootTable.TIER_MIN_LEVEL)
		_check(int(row["material"]) == LootTable.TIER_MIN_LEVEL.find(int(levels[row["tier"]])),
				"%s is the material found from level %d (%d)" % [type, levels[row["tier"]], row["material"]])

	# A material is more of every quantity and no more of a chance or a rate: a steel sword hits harder
	# than a wooden one and crits exactly as often. Read at level 20, where a dagger's
	# damage is big enough that a fifth of it survives the rounding to whole points.
	for kind: String in LootTable.KINDS:
		if LootTable.KINDS[kind].has("tier_stats"):
			continue   # the torch, which writes each material's Sight out rather than multiplying it
		var tiers: Array = LootTable.KINDS[kind]["tiers"]
		for tier in range(1, tiers.size()):
			var under := Item.scaled_stats(str(tiers[tier - 1]), 20)
			var over := Item.scaled_stats(str(tiers[tier]), 20)
			for stat: String in under:
				var held: bool = stat in LootTable.CHANCE_STATS or stat in LootTable.RATE_STATS
				if held:
					_check(is_equal_approx(float(over[stat]), float(under[stat])),
							"%s has the same %s as %s" % [tiers[tier], stat, tiers[tier - 1]])
				else:
					_check(float(over[stat]) > float(under[stat]),
							"%s is worth more %s than %s" % [tiers[tier], stat, tiers[tier - 1]])

	# The torch is the one kind a level says nothing to at all: it shows how far it lights the way,
	# and only the material moves that.
	for level in [1, 30]:
		_check(Item.scaled_stats("Wooden Torch", level) == {"sight": 1.0},
				"a level-%d Wooden Torch is 1 Sight (%s)"
						% [level, Item.scaled_stats("Wooden Torch", level)])
		_check(Item.scaled_stats("Blazing Torch", level) == {"sight": 2.0},
				"a level-%d Blazing Torch is 2 Sight (%s)"
						% [level, Item.scaled_stats("Blazing Torch", level)])

	# The pieces the game shipped with are the plainest of their kind and carry no power of their own,
	# so every one of them is worth exactly what it was before any of this. The torch is not among
	# them: it gave up what it showed before (energy shield and regen, both since retired, and crit damage) for Sight.
	for level in [1, 10, 30]:
		for type: String in ["Leather Boots", "Wooden Sword", "Wooden Shield", "Gold Ring", "Ruby Amulet"]:
			var stats := Item.scaled_stats(type, level)
			for stat: String in stats:
				var raw := LootTable.scale(stat, float(LootTable.stats_of(type)[stat]), level)
				var want := snappedf(raw, 0.1) if stat in LootTable.RATE_STATS else float(roundi(raw))
				_check(is_equal_approx(float(stats[stat]), want),
						"a level-%d %s has %s %s, not the %s the curve alone gives it"
								% [level, type, stats[stat], stat, want])

	# Item rarity is the jewellery's line and the shovel's (the user's, 2026-11-05).
	for type in LootTable.items():
		var jewel: bool = LootTable.slot_of(type) in ["ring", "amulet"] or type == "Intelligence Node" \
				or LootTable.kind_of(type) == "shovel"
		_check(("added_item_rarity" in ModifierTable.pool_for(type)) == jewel,
				"%s %s roll item rarity" % [type, "should" if jewel else "should not"])
	return true


## What the difference between two pieces comes to, with no scene to read it off. The union of both
## sides, the sign, and that a difference too small to print is left out rather than shown as zero.
func _test_deltas() -> bool:
	var better := Item.new()
	better.type = "Wooden Sword"
	better.rarity = ItemRarity.Rarity.RARE
	better.level = 1
	better.stats = {"damage": 20.0, "crit_chance": 6.0, "bleed": 5.0}
	var worse := Item.new()
	worse.type = "Wooden Sword"
	worse.rarity = ItemRarity.Rarity.COMMON
	worse.level = 1
	worse.stats = {"damage": 12.0, "crit_chance": 6.0, "first_blow": 30.0}

	# What the swap takes off is a list now, because a two-hander takes two pieces off for one going on.
	var off: Array[Item] = [worse]
	var change := ItemDetails.deltas(better, off)
	_check(change.get("damage") == 8.0, "a stat both have is the difference: %s" % change.get("damage"))
	_check(change.get("bleed") == 5.0, "a stat only the new piece has is the whole of it")
	_check(change.get("first_blow") == -30.0, "and one only the old piece has is the whole of it, lost")
	_check(not change.has("crit_chance"), "a stat that does not move is not mentioned at all")

	# Nothing rounds to zero on the line, either. An "+0 Damage" line says a stat changed and then
	# says it did not, so the pieces are compared as the numbers the player can actually see.
	var hair := Item.new()
	hair.type = "Wooden Sword"
	hair.rarity = ItemRarity.Rarity.COMMON
	hair.level = 1
	hair.stats = {"damage": 12.4, "attack_speed": 1.02}
	var hair_worse := Item.new()
	hair_worse.type = "Wooden Sword"
	hair_worse.rarity = ItemRarity.Rarity.COMMON
	hair_worse.level = 1
	hair_worse.stats = {"damage": 12.0, "attack_speed": 1.0}
	var hairs: Array[Item] = [hair_worse]
	_check(ItemDetails.deltas(hair, hairs).is_empty(),
			"a difference too small to print is left out")

	# And the spelling, which lives beside stat_line for the reason stat_line gives.
	_check(LootTable.stat_delta("damage", 8.0) == "+8 Damage", "a gain is written with its sign")
	_check(LootTable.stat_delta("damage", -30.0) == "-30 Damage", "and a loss with its own")
	_check(LootTable.stat_delta("fight_clock", 3.0) == "+0.3s Fight Clock", "and seconds say they are seconds")
	_check(LootTable.stat_line("fight_clock", 12.0) == "1.2s Fight Clock", "kept in tenths, written in seconds")
	_check(ModifierTable.line({"id": "added_fight_clock", "value": 20}) == "+2.0s Fight Clock", "a roll the same way")
	_check(LootTable.stat_delta("crit_chance", 3.0) == "+3% Crit Chance", "a percentage keeps its sign")
	_check(LootTable.stat_delta("attack_speed", 0.3) == "+0.3/s Attack Speed", "and so does a rate")
	_check(LootTable.stat_line("damage", 5.0) == "5 Damage", "a base stat leads with its number too")
	return true


## Selecting a piece: the doll stays, the worn piece is the hover card's to show under Alt, and a ring
## gets a Swap beside its Equip.
func _test_comparing() -> bool:
	_clear_save()
	var main: Node = load("res://Scenes/main_scene.tscn").instantiate()
	main.world_seed = WORLD_SEED
	main.map_seed = 1
	main.inventory_path = TEST_PATH
	main.map_path = TEST_MAP_PATH
	root.add_child(main)
	for i in 3:
		await process_frame

	var weak := _piece(ItemRarity.Rarity.COMMON, 1)
	var strong := _piece(ItemRarity.Rarity.RARE, 9)
	main.inventory.add(weak)
	main.inventory.equip(weak, Equipment.Socket.WEAPON)
	main.inventory.add(strong)
	main._on_bag_pressed()
	for i in 2:
		await process_frame
	_check(not _socket_squares(main).is_empty(), "with nothing selected the page is the doll")

	main.bag_page._select_item(main.inventory.items.find(strong))
	for i in 2:
		await process_frame
	_check(not _socket_squares(main).is_empty() and main.bag_page._worn_panel.visible,
			"selecting a sword leaves the doll standing")
	var block := _texts(main.bag_page)
	_check(not (weak.display_name() in block), "and writes nothing about the sword it would replace: %s" % block)
	# That is the hover card's to say, under Alt.
	var cards: Array[Node] = main._character.get_parent().get_children().filter(
			func(node: Node) -> bool: return node is ItemCard)
	_check(cards.size() == 1 and (cards[0] as ItemCard).worn_for(strong) == weak,
			"Alt on the card holds the sword up against the one worn")
	# Nothing on the page says what the swap would be worth in signed numbers either.
	var replaced: Array[Item] = [weak]
	var change := ItemDetails.deltas(strong, replaced)
	_check(change.has("damage") and change["damage"] > 0.0, "the better sword hits harder")
	for stat: String in change:
		_check(not (LootTable.stat_delta(stat, change[stat]) in block),
				"and the page says nothing about what %s would do: %s" % [stat, block])

	# Two rings worn and a third selected: Equip left over Equip right, each onto its own finger.
	var rings: Array[Item] = []
	for level in [2, 3, 4]:
		var ring := Item.new()
		ring.type = "Gold Ring"
		ring.rarity = ItemRarity.Rarity.COMMON
		ring.level = level
		ring.stats = Item.scaled_stats(ring.type, level)
		main.inventory.add(ring)
		rings.append(ring)
	main.inventory.equip(rings[0], Equipment.Socket.RING_LEFT)
	main.inventory.equip(rings[1], Equipment.Socket.RING_RIGHT)
	main.bag_page._select_item(main.inventory.items.find(rings[2]))
	var faces: Array = main.bag_page._action_box.get_children().map(func(button: Node) -> String:
			return (button as Button).text)
	_check(faces.slice(0, 2) == ["Equip left", "Equip right"] and not faces.has("Equip"),
			"a ring has Equip left over Equip right: %s" % [faces])
	var right: Button = main.bag_page.action("Equip right")
	_check(right != null and rings[1].display_name() in right.tooltip_text,
			"each naming the ring it takes off")
	main.bag_page._select_item(main.inventory.items.find(strong))
	_check(main.bag_page.action("Equip") != null and main.bag_page.action("Equip left") == null,
			"a sword has the one Equip")
	main.bag_page._select_item(main.inventory.items.find(rings[2]))
	main.bag_page.action("Equip right").pressed.emit()
	_check(main.inventory.equipment.item_at(Equipment.Socket.RING_RIGHT) == rings[2]
			and main.inventory.equipment.item_at(Equipment.Socket.RING_LEFT) == rings[0],
			"and Equip right replaces the right ring")
	# With the right finger bare, Shift-click takes it, though Equip left stands first.
	main.inventory.unequip(Equipment.Socket.RING_RIGHT)
	main.bag_page._select_item(main.inventory.items.find(rings[1]))
	main.bag_page._press_action(true)
	_check(main.inventory.equipment.item_at(Equipment.Socket.RING_RIGHT) == rings[1]
			and main.inventory.equipment.item_at(Equipment.Socket.RING_LEFT) == rings[0],
			"Shift-click puts a ring on the emptiest finger")

	main.bag_page._select_item(-1)
	await process_frame
	_check(_socket_squares(main).size() == Equipment.sockets().size(),
			"clearing the selection leaves the doll standing, with every socket on it")
	# The doll folds away by the same flag, so it stays put away when a piece is opened.
	main.bag_page._on_fold_pressed()
	_check(not main.bag_page._worn_panel.visible and main.bag_page._show_button.visible,
			"Hide takes the doll away too and leaves Show in its place")
	main.bag_page._select_item(0)
	_check(not main.bag_page._worn_panel.visible, "and the doll stays hidden with a piece selected")
	main.bag_page._on_fold_pressed()
	main.bag_page._select_item(-1)
	_check(main.bag_page._worn_panel.visible and not main.bag_page._show_button.visible,
			"Show brings the doll back")

	# A greatsword closes the offhand, and the doll says so: that socket is drawn wearing the weapon's
	# own icon faded rather than left looking like somewhere to fill, and a press on it opens the piece
	# that is actually in that hand.
	var heavy := _plain("Wooden Greatsword")
	main.inventory.add(heavy)
	main.inventory.equip(heavy, Equipment.Socket.WEAPON)
	main.bag_page._select_item(-1)
	await process_frame
	var offhand: Control = null
	for slot: Control in _socket_squares(main):
		if slot.get_meta("socket") == Equipment.Socket.OFFHAND:
			offhand = slot
	_check(offhand != null and offhand.get_child_count() > 0,
			"the offhand socket is drawn taken while a greatsword is worn")
	if offhand != null:
		_click_doll(main.bag_page, offhand.position + offhand.size / 2.0)
		_check(main.bag_page._worn_selected == Equipment.Socket.WEAPON,
				"and a click on it opens the greatsword")
	# A real click, through the viewport: the doll is redrawn under it, and a Control freed in its own
	# gui_input never marks the event handled, so the map behind it took the click.
	for slot: Control in _socket_squares(main):
		if slot.get_meta("socket") != Equipment.Socket.WEAPON:
			continue
		var at: Vector2 = slot.get_global_transform_with_canvas() * (slot.size / 2.0)
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = at
			click.global_position = at
			root.push_input(click, true)
			if down:
				_check(not main.map._pressing, "a press on the doll never reaches the map")
		_check(main.bag_page._worn_selected == -1, "and letting go closes the piece")
	main._on_left_page_closed()
	main.queue_free()
	_clear_save()
	return true


## The world's curses as the inventory keeps them: chosen for the world to come and the next world's
## only once it is transcended into, saved by name, paid in `stats()` and told to the fight by
## `effects()`. What each does to a fight is test_combat's.
func _test_curses() -> bool:
	_clear_save()
	var leaving := Inventory.new()
	leaving.curses = [Curses.IRON_FOES]
	leaving.pending_curses = [Curses.THICK_FOG, Curses.NO_SECOND_CHANCES, "one this build never had"]
	_check(Curses.effect(Curses.IRON_FOES) in leaving.effects()
			and not Curses.effect(Curses.THICK_FOG) in leaving.effects(),
			"the fight hears of the world's curses, and not of the ones only chosen")
	_check(float(leaving.stats().get("gold_find", 0.0)) == 0.0,
			"Iron Foes adds nothing to the stats: its gold multiplies the fight's purse")
	var next := leaving.transcended()
	_check(next.curses == [Curses.THICK_FOG, Curses.NO_SECOND_CHANCES] and next.pending_curses.is_empty(),
			"the chosen ones are the next world's, the old world's are left in it (%s)" % [next.curses])
	_check(float(next.stats().get("item_rarity", 0.0)) == 0.0 and float(next.stats().get("drop_rate", 0.0)) == 0.0,
			"and No Second Chances' loot is the fight's to multiply, never points in the stats")
	_check(next.total() == 1 and next.items[0].type == LootTable.BROKEN_TORCH
			and float(next.items[0].effective_stats().get("sight", 0.0)) == 1.0 and next.items[0].mods.is_empty(),
			"the Thick Fog's world begins with a Broken Torch: a ring of sight and nothing else")
	_check(next.equip(next.items[0], Equipment.Socket.OFFHAND) and float(next.stats().get("sight", 0.0)) == 1.0,
			"which goes in the offhand and sees")
	_check(leaving.transcended().total() == 1 and Inventory.new().transcended().total() == 0,
			"and a world under no fog begins with nothing")
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	for roll in 3000:
		var dropped := LootTable.roll("Goblin", rng, true, 30)
		_check(dropped.type != LootTable.BROKEN_TORCH, "no roll ever deals a Broken Torch")

	# Saved by name, and an older save is a world under none.
	next.save(TEST_PATH)
	_check(Inventory.load_from(TEST_PATH).curses == next.curses, "the curses come back off the save")
	var old_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_PATH))
	old_save["curses"] = ["thick_fog", "retired_curse", 7]
	SafeFile.write(TEST_PATH, JSON.stringify(old_save))
	_check(Inventory.load_from(TEST_PATH).curses == [Curses.THICK_FOG], "one this build does not know is dropped by name")
	old_save.erase("curses")
	old_save["version"] = 17
	SafeFile.write(TEST_PATH, JSON.stringify(old_save))
	var problem := []
	_check(Inventory.load_from(TEST_PATH, problem).curses.is_empty() and problem.is_empty(),
			"a version 17 save is a world under none")
	_clear_save()

	# Hard Lessons' pay: every skill point counts `LESSONS_WORTH` times over, flat and percent alike.
	var student := Inventory.new()
	student.level = 10
	student.skills.stones["0"] = _node("Strength Node", "added_damage")
	_check(student.skills.rank_up("0", student.level), "a point goes into a strength stone")
	var taught := float(student.stats().get("damage", 0.0))
	student.curses = [Curses.HARD_LESSONS]
	_check(taught > 0.0 and is_equal_approx(float(student.stats().get("damage", 0.0)), taught * Inventory.LESSONS_WORTH)
			and student.skill_worth() == Inventory.LESSONS_WORTH,
			"under Hard Lessons the point is worth more (%s against %s)" % [student.stats().get("damage", 0.0), taught])
	_check(Inventory.new().skill_worth() == 1, "and nothing doubles it without the curse")
	_check(student.effects().count(Curses.effect(Curses.HARD_LESSONS)) == 1, "the fight hears of it once")

	# The Long Winter's and the Ring of Walls' pay: the damage multiplied once for every wall down in this
	# world, compounding, and the two multiplying each other.
	var winter := Inventory.new()
	winter.equipment.equip(Equipment.Socket.WEAPON, _piece(ItemRarity.Rarity.COMMON, 1))
	var bare := float(winter.stats()["damage"])
	winter.curses = [Curses.LONG_WINTER]
	_check(is_equal_approx(float(winter.stats()["damage"]), bare), "with no wall down the Long Winter pays nothing")
	winter.credit_walls(2)
	_check(is_equal_approx(float(winter.stats()["damage"]), bare * pow(Curses.WINTER_WALL_TIMES, 2)),
			"two walls down are its factor twice over (%s)" % winter.stats()["damage"])
	winter.curses = [Curses.LONG_WINTER, Curses.RING_OF_WALLS]
	_check(is_equal_approx(float(winter.stats()["damage"]),
			bare * pow(Curses.WINTER_WALL_TIMES, 2) * pow(Curses.RING_WALL_TIMES, 2)),
			"and the Ring of Walls' multiplies it")
	_check(winter.transcended().walls_credited == 0, "a new world starts with none down")

	# An ascended find: one plus more, every modifier still in its place in the band.
	var piece := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 10)
	var before: Array = piece.mods.duplicate(true)
	var tiers: Array = piece.mods.map(piece.tier_of)
	_check(not before.is_empty(), "a rare has modifiers to move")
	piece.ascend()
	_check(piece.plus == 1 and piece.mod_level() == 10 + Item.PLUS_LEVELS, "ascending is one plus (%d)" % piece.plus)
	# In its own tier's band: a modifier rolled under the top moves from that tier to the same tier
	# of the lifted piece, not from the top band to the top band.
	for i in before.size():
		_check(int(piece.mods[i]["value"]) == ModifierTable.rescaled(str(before[i]["id"]), int(before[i]["value"]),
				int(tiers[i]), piece.tier_of(piece.mods[i])), "%s keeps its place in the band" % before[i]["id"])
	return true


## The second batch of curses as the inventory keeps them: what they do to the stats, the skills, the
## log, the heirlooms' doll and the walls' pay, and what two of them write into the save.
func _test_more_curses() -> bool:
	_clear_save()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED

	# Pacifist Hands: the hands swing for themselves, so even bare ones do, and a camp can be held.
	var pacifist := Inventory.new()
	_check(float(pacifist.stats().get("attack_speed", 0.0)) == 0.0, "bare hands swing at nothing of their own")
	pacifist.curses = [Curses.PACIFIST_HANDS]
	_check(is_equal_approx(float(pacifist.stats()["attack_speed"]), Inventory.PACIFIST_SWINGS),
			"under Pacifist Hands they swing (%s a second)" % pacifist.stats()["attack_speed"])

	# The Gucci Hobo: only uniques go on, on either doll; its world begins with the heirlooms that are none
	# taken off, and a loadout puts back only its uniques.
	var hobo := Inventory.new()
	var rag := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 1)
	var gem := Item.rolled_unique("metronome", rng, 1)
	hobo.items.append_array([rag, gem])
	var hand: Equipment.Socket = hobo.equipment.sockets_for(rag)[0]
	_check(hobo.why_not_equip(rag, hand).is_empty(), "without the curse any piece goes on")
	hobo.curses = [Curses.GUCCI_HOBO]
	_check("Gucci Hobo" in hobo.why_not_equip(rag, hand) and not hobo.equip(rag, hand),
			"under the Gucci Hobo a rare is refused (%s)" % hobo.why_not_equip(rag, hand))
	_check(hobo.equip(gem, hobo.equipment.sockets_for(gem)[0]), "and a unique goes on")
	var kept_rag := Item.rolled("Leather Boots", ItemRarity.Rarity.RARE, rng, 1)
	hobo.stash().items.append(kept_rag)
	_check("Gucci Hobo" in hobo.stash().why_not_equip(kept_rag, hobo.stash().equipment.sockets_for(kept_rag)[0]),
			"on the heirlooms' doll too")
	var heirs := Inventory.new()
	var plain_heir := Item.rolled("Leather Boots", ItemRarity.Rarity.RARE, rng, 1)
	var unique_heir := Item.rolled_unique("metronome", rng, 1)
	for piece: Item in [plain_heir, unique_heir]:
		heirs.stash().items.append(piece)
		_check(heirs.stash().equip(piece, heirs.stash().equipment.sockets_for(piece)[0]), "%s goes on" % piece.type)
	heirs.pending_curses = [Curses.GUCCI_HOBO]
	var hobo_world := heirs.transcended()
	var still_on: Array = hobo_world.stash().equipment.items()
	_check(still_on.size() == 1 and not (still_on[0] as Item).unique.is_empty() and hobo_world.stash().items.size() == 1,
			"its world begins with the unique heirloom still on and the other in the stash")
	var dresser := Inventory.new()
	var blade := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 1)
	dresser.items.append(blade)
	_check(dresser.equip(blade, hand) and dresser.switch_loadout(1), "a blade worn in one loadout, and another put on")
	dresser.curses = [Curses.GUCCI_HOBO]
	_check(dresser.switch_loadout(0) and dresser.equipment.worn.is_empty() and blade in dresser.items,
			"and back under the Gucci Hobo the rare is left off")

	# Forgotten: no damage off the log this world, and its new finds count twice from the next one on.
	var ids := UniqueTable.ids()
	var collector := Inventory.new()
	collector.note_unique(ids[0])
	var was := collector.collection_bonus()
	collector.curses = [Curses.FORGOTTEN]
	_check(was == UniqueTable.COLLECTION_DAMAGE and collector.collection_bonus() == 0, "the Forgotten's log adds nothing")
	_check(collector.note_unique(ids[1]) and collector.uniques_doubled == [ids[1]], "a find made under it is marked")
	var remembered := collector.transcended()
	_check(remembered.collection_bonus() == (1 + Curses.FORGOTTEN_TIMES) * UniqueTable.COLLECTION_DAMAGE,
			"and counts its times over in every world after (%d%%)" % remembered.collection_bonus())

	# Lone Heir: the world begins with the heirlooms' doll bare, one may go on, and the heirloom made
	# at its end is made +1.
	var heir := Inventory.new()
	var sword := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 5)
	var boots := Item.rolled("Leather Boots", ItemRarity.Rarity.RARE, rng, 5)
	for piece: Item in [sword, boots]:
		heir.stash().items.append(piece)
		_check(heir.stash().equip(piece, heir.stash().equipment.sockets_for(piece)[0]), "%s goes on" % piece.type)
	heir.pending_curses = [Curses.LONE_HEIR]
	var lone := heir.transcended()
	_check(lone.stash().equipment.worn.is_empty() and lone.stash().total() == 2, "the Lone Heir's doll begins bare")
	var one: Item = lone.stash().items[0]
	var other: Item = lone.stash().items[1]
	_check(lone.stash().equip(one, lone.stash().equipment.sockets_for(one)[0]), "one heirloom goes on")
	var socket: Equipment.Socket = lone.stash().equipment.sockets_for(other)[0]
	_check("Lone Heir" in lone.stash().why_not_equip(other, socket) and not lone.stash().equip(other, socket),
			"and a second is refused (%s)" % lone.stash().why_not_equip(other, socket))
	var same_socket := Item.rolled(one.type, ItemRarity.Rarity.COMMON, rng, 1)
	lone.stash().items.append(same_socket)
	_check(lone.stash().can_equip(same_socket, lone.stash().equipment.sockets_for(same_socket)[0]),
			"but the one worn can be swapped for another")
	_check(lone.most_worn == -1 and heir.stash().most_worn == -1,
			"the ordinary doll, and an uncursed world's heirlooms, wear what they like")
	var kept := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 8)
	lone.items.append(kept)
	_check(lone.make_heirloom(kept) and kept.plus == Curses.LONE_HEIR_PLUS,
			"the heirloom made at the end of that world is ascended (+%d)" % kept.plus)
	var plain_kept := Item.rolled("Wooden Sword", ItemRarity.Rarity.RARE, rng, 8)
	heir.items.append(plain_kept)
	_check(heir.make_heirloom(plain_kept) and plain_kept.plus == 0, "and no other world's is")

	# The skulls are Gollux's alone: walls broken and curses carried pay none, depth n pays n skulls,
	# and the depth and its skulls are kept through a transcension.
	var climber := Inventory.new()
	climber.walls_credited = 3
	climber.curses = [Curses.PAUPER, Curses.IRON_FOES]
	_check(climber.skull_allowance() == 0 and climber.free_skulls() == 0,
			"three walls and three skulls carried earn nothing, and an overspent world is no fewer than none")
	var delver := Inventory.new()
	delver.walls_credited = 1
	delver.dungeon_depth = 4
	_check(delver.skull_allowance() == 10 and delver.transcended().skull_allowance() == 10,
			"four depths won are 1 + 2 + 3 + 4 skulls, and again in the next world (%d)" % delver.skull_allowance())
	# Every skull this world's curses left unspent is more damage, one multiplier on the finished figure.
	delver.equipment.equip(Equipment.Socket.WEAPON, _piece(ItemRarity.Rarity.COMMON, 1))
	var unskulled := Inventory.new()
	unskulled.equipment.equip(Equipment.Socket.WEAPON, _piece(ItemRarity.Rarity.COMMON, 1))
	var plain := float(unskulled.stats()["damage"])
	_check(is_equal_approx(float(delver.stats()["damage"]), plain * (1.0 + 10.0 * Curses.SKULL_DAMAGE / 100.0)),
			"ten skulls unspent are ten times SKULL_DAMAGE more damage (%s)" % delver.stats()["damage"])
	delver.curses = [Curses.PAUPER, Curses.IRON_FOES, Curses.NO_SECOND_CHANCES]
	_check(delver.free_skulls() == 4
			and is_equal_approx(float(delver.stats()["damage"]), plain * (1.0 + 4.0 * Curses.SKULL_DAMAGE / 100.0)),
			"and the six spent on curses are not (%s)" % delver.stats()["damage"])
	_check(Curses.skulls_of([Curses.LONG_WINTER, Curses.IRON_FOES]) == 4
			and Curses.fits(Curses.IRON_FOES, [Curses.LONG_WINTER], 4)
			and not Curses.fits(Curses.PAUPER, [Curses.LONG_WINTER], 4)
			and not Curses.fits(Curses.BERSERKERS_WORLD, [Curses.PACIFIST_HANDS], 99),
			"a curse fits the skulls left, and still not beside one it cannot stand with")

	# The Homeland's lands reach the fight, and both new lists come back off the save.
	var settler := Inventory.new()
	settler.curses = [Curses.HOMELAND]
	settler.homeland = ["grass", "forest"]
	settler.uniques_found = [ids[0]]
	settler.uniques_doubled = [ids[0]]
	_check(Curses.HOME_PREFIX + "forest" in settler.effects() and Curses.effect(Curses.HOMELAND) in settler.effects(),
			"the fight is told which lands are home")
	settler.save(TEST_PATH)
	var back := Inventory.load_from(TEST_PATH)
	_check(back.homeland == settler.homeland and back.uniques_doubled == settler.uniques_doubled, "both lists are saved")
	var old_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_PATH))
	old_save["uniques_doubled"] = [ids[0], ids[0], "no such unique", 4]
	old_save.erase("homeland")
	old_save["version"] = 19
	SafeFile.write(TEST_PATH, JSON.stringify(old_save))
	var older := Inventory.load_from(TEST_PATH)
	_check(older.homeland.is_empty() and older.uniques_doubled == [ids[0]],
			"a version 19 save has no homeland, and junk is dropped")
	_check(settler.transcended().homeland.is_empty(), "the next world chooses its own")
	_clear_save()
	return true


## Loadouts (wall 5, the user's rulings, 2026-11-06): the worn doll is the loadout, a switch stores it and puts on
## the other's pieces still held, leaving a gone or unwearable one off; Sell all and the bin spare what one
## remembers; the player's reset with the world and the heirlooms' carry; the save holds it all.
func _test_loadouts() -> bool:
	_clear_save()
	var bag := Inventory.new()
	var sword := _plain("Wooden Sword")
	var ring := _plain("Gold Ring")
	var boots := _plain("Leather Boots")
	for piece: Item in [sword, ring, boots]:
		bag.add(piece)
	_check(bag.equip(sword, Equipment.Socket.WEAPON) and bag.equip(ring, Equipment.Socket.RING_LEFT),
			"loadout 1 is what is worn")
	_check(not bag.switch_loadout(0) and not bag.switch_loadout(Inventory.LOADOUTS), "no switch to itself or past 3")
	_check(bag.switch_loadout(1) and bag.loadout == 1, "loadout 2 goes on")
	_check(bag.equipment.worn.is_empty() and bag.total() == 3, "a loadout never used wears nothing")
	_check(sword.loadouts == {0: Equipment.Socket.WEAPON} and ring.loadouts == {0: Equipment.Socket.RING_LEFT},
			"and loadout 1 is remembered on its pieces")
	_check(bag.equip(boots, Equipment.Socket.BOOTS) and bag.equip(sword, Equipment.Socket.WEAPON),
			"loadout 2 is dressed, one piece shared with loadout 1")
	_check(bag.switch_loadout(0), "back to loadout 1")
	_check(bag.equipment.item_at(Equipment.Socket.WEAPON) == sword
			and bag.equipment.item_at(Equipment.Socket.RING_LEFT) == ring
			and bag.equipment.worn.size() == 2 and bag.items == [boots], "loadout 1 is back as it was")
	_check(sword.loadouts == {1: Equipment.Socket.WEAPON} and boots.loadouts == {1: Equipment.Socket.BOOTS}
			and ring.loadouts.is_empty(), "the worn loadout carries no tag, the others do")

	# Sell all and the bin pass a remembered piece by.
	var loose := _plain("Wooden Sword")
	bag.add(loose)
	var gone := bag.discard_level(1)
	_check(gone == [loose] and boots in bag.items, "a level's bin spares what a loadout remembers")

	# Saved and read back: the loadout worn and every piece's place.
	_check(bag.save(TEST_PATH), "loadouts save")
	var read := Inventory.load_from(TEST_PATH)
	_check(read.lost.is_empty() and read.loadout == 0 and read.items.size() == 1
			and read.items[0].loadouts == {1: Equipment.Socket.BOOTS}
			and read.equipment.item_at(Equipment.Socket.WEAPON).loadouts == {1: Equipment.Socket.WEAPON},
			"and come back as they were")
	var odd := Item.from_dict({"type": "Leather Boots", "rarity": "common", "loadouts": {"1": "weapon", "7": "boots",
			"x": "boots", "2": "nowhere", "0": "boots"}})
	_check(odd.loadouts == {0: Equipment.Socket.BOOTS}, "a hand-edited place that cannot be is forgotten")

	# A piece gone is left off; so is one short of its attribute over the new set.
	bag.items.erase(boots)
	var heavy := _plain("Iron Sword", LootTable.NEEDS_FROM + 20)
	bag.add(heavy)
	bag.items.erase(heavy)
	bag.items.append_array(bag.equipment.equip(Equipment.Socket.WEAPON, heavy))
	_check(bag.switch_loadout(2) and bag.switch_loadout(0), "through loadout 3 and back")
	_check(bag.equipment.item_at(Equipment.Socket.WEAPON) == null and heavy in bag.items and heavy.loadouts.is_empty(),
			"a piece short of its attribute stays off, and is forgotten")
	_check(bag.switch_loadout(1) and bag.equipment.item_at(Equipment.Socket.WEAPON) == sword
			and bag.equipment.item_at(Equipment.Socket.BOOTS) == null, "a piece no longer held leaves its socket empty")

	# A switch is never refused for room.
	var full := Inventory.new()
	for i in full.capacity():
		full.add(_plain("Wooden Sword"))
	full.items.append_array(full.equipment.equip(Equipment.Socket.BOOTS, _plain("Leather Boots")))
	_check(full.switch_loadout(1) and full.encumbered(), "a switch may leave the bag over its cap")

	# The heirlooms: their own loadouts, the Lone Heir's one piece, carried through a transcension.
	var heir := Inventory.new()
	var kept_sword := _plain("Wooden Sword")
	var kept_boots := _plain("Leather Boots")
	for piece: Item in [kept_sword, kept_boots]:
		heir.stash().items.append(piece)
		_check(heir.stash().equip(piece, heir.stash().equipment.sockets_for(piece)[0]), "an heirloom goes on")
	_check(heir.stash().switch_loadout(2) and heir.loadout == 0, "the heirlooms switch apart from the player")
	heir.curses = [Curses.LONE_HEIR]
	_check(heir.stash().switch_loadout(0) and heir.stash().equipment.worn.size() == 1
			and heir.stash().equipment.item_at(Equipment.Socket.WEAPON) == kept_sword,
			"under the Lone Heir only the first in socket order goes on")
	heir.curses = []
	heir.stash().switch_loadout(1)
	heir.stash().equip(kept_boots, Equipment.Socket.BOOTS)
	heir.items.append(_plain("Gold Ring"))
	heir.items[0].loadouts = {2: Equipment.Socket.RING_LEFT}
	heir.loadout = 1
	var next := heir.transcended()
	_check(next.loadout == 0 and next.items.is_empty(), "the player's loadouts end with the world")
	_check(next.stash().loadout == 1 and next.stash().items.size() == 1
			and next.stash().items[0].loadouts == {0: Equipment.Socket.WEAPON}, "the heirlooms' carry on")
	var made := _plain("Gold Ring")
	made.loadouts = {2: Equipment.Socket.RING_LEFT}
	heir.items.append(made)
	_check(heir.make_heirloom(made) and made.loadouts.is_empty(), "an heirloom made forgets the player's loadouts")

	# The page: no buttons before the fifth wall, 1 2 3 after, and the bookmark on a remembered square.
	var page := BagPage.new(bag, TEST_PATH, 2.0)
	root.add_child(page)
	await process_frame
	_check(page.loadout_button(0) == null, "no loadout buttons before the fifth wall")
	Settings.loadouts_now = true
	page.refresh()
	await process_frame
	_check(page.loadout_button(0) != null, "but the developer's tick stands them there")
	Settings.loadouts_now = false
	bag.farthest_land = MapBuilder.START_LAND_RADIUS + MapBuilder.WALL_STEP * WallUnlocks.WALL[WallUnlocks.LOADOUTS]
	page.refresh()
	await process_frame
	_check(page.loadout_button(2) != null and page.loadout_button(1).theme_type_variation == UITheme.GO_BUTTON,
			"1 2 3 over the doll once it is down, the one worn raised")
	var marked := page._sections.find_children(BagPage.KEPT_NAME, "", true, false)
	_check(marked.size() == bag.items.filter(func(i: Item) -> bool: return not i.loadouts.is_empty()).size()
			and not marked.is_empty(), "a remembered square wears the bookmark")
	page.loadout_button(0).pressed.emit()
	await process_frame
	_check(bag.loadout == 0 and BagPage.LOADOUT_SEEN in bag.tips, "a press switches, and the pulse is over")
	page.queue_free()
	_clear_save()
	return true
