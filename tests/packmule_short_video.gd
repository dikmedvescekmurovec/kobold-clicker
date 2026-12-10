extends "res://tests/short.gd"
## Short: never sell anything (`shorts-scenarios.md` #38), Packmule's Harness: more damage for every item in the
## bag. The harness worn in the bag socket and the bag empty, open over a fight the sword fights alone; pieces put
## in one by one (rolled as the land's bodies drop them), the fight armed again each time so the corner's damage
## climbs. The payoff counts the pieces and the harness's total.

const ENV := "dirt"
const LEVEL := 30
## The sword alone: held upright a tap on the fight beside the open bag only shuts the bag.
const SWINGS := {"crit_chance": 0.0, "spawn_speed": 50.0, "attack_speed": 2.0}
const PIECES := 40


func _run() -> void:
	var inventory: Inventory = await _open_main("packmule")
	inventory.level = LEVEL
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.equip(Equipment.Socket.WEAPON, Item.rolled("Iron Mace", ItemRarity.Rarity.RARE, rng, LEVEL))
	inventory.equipment.equip(Equipment.Socket.BAG, Item.rolled_unique("packmule", rng, LEVEL))
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := Encounter.for_tile(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	fight.drop_rate = 0.0
	_armed(fight, SWINGS)
	for i in fight.health.size():
		fight.health[i] = fight.average_blow(true) * 40.0
	fight.hp = fight.health[0]
	_fight(fight, ENV, "plain", 1, "golden")
	main._let_bag_over()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.2
	await _standing(fight)
	_away()

	_start()
	_say("the shop wants my\nstuff. no", "")
	await create_timer(2.0).timeout
	_say("every sock makes\nme hit harder", "")
	var body := fight.lineup[0]
	for piece in mini(PIECES, inventory.capacity()):
		inventory.add(LootTable.roll(body, rng, true, LEVEL))
		main.bag_page.refresh()
		_armed(fight, SWINGS)
		main._show_damage()
		await create_timer(0.16).timeout
		if piece == PIECES / 2:
			_say("", "")
	await create_timer(0.6).timeout
	var more := UniqueTable.dial("packmule", "more", 1) * inventory.items.size()
	_say("%d items carried. +%d%%\ndamage. my back hurts" % [inventory.items.size(), roundi(more)], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
