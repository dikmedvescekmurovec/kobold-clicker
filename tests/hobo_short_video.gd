extends "res://tests/short.gd"
## Short: uniques only (`shorts-scenarios.md` #7), the Gucci Hobo curse. The bare doll under the curse, then a
## farm run under it where nothing but uniques fall (the curse's ten times the rarity, no ordinary gear), then
## the doll filling a socket a cut with the uniques that fell and, for a socket none fitted, one more of the
## same pool; the payoff the count worn.

const ENV := "forest"
## Uniques the run is clicked on until.
const FINDS := 3
## Finders heavy enough that a unique falls every few bodies.
const HERO := {"drop_rate": 4000.0, "item_rarity": 3000.0, "spawn_speed": 60.0, "attack_speed": 0.3}
const LEVEL := 40
## How long each socket's cut stands, the doll filling.
const FILL_CUT := 0.45

var finds: Array[Item] = []


func _run() -> void:
	var inventory: Inventory = await _open_main("hobo")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = LEVEL
	inventory.curses = [Curses.GUCCI_HOBO]
	main._sync_character()
	_earn_quietly()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.12
	await create_timer(0.3).timeout

	_start()
	_say("fancy clothes only.\nit's a curse", "")
	await create_timer(1.8).timeout
	main._close_left_pages()
	_fights_only()
	var fight := Encounter.farm(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.unlocked = UniqueTable.pool_for(UniqueTable.UNIQUES.keys())
	fight.uniques_after = 0
	fight.stone_drops = false
	# A click that fells a body and carries into the next few, so the run is the uniques and little between.
	var over := HERO.duplicate()
	over["damage"] = fight.hp * 3.0
	over["crit_chance"] = 0.0
	_armed(fight, over)
	fight.loot_dropped.connect(func(_index: int, item: Item) -> void: finds.append(item))
	_fight(fight, ENV, "plain", 2, "golden")
	caption_middle = 0.26
	_say("plain gear is\nbeneath me now", "")
	await _standing(fight)
	await _glide(_enemy_spot(), 0.3)
	await _click_until(fight, func() -> bool: return finds.size() >= FINDS, 80)
	print("Uniques fallen: ", finds.map(func(item: Item) -> String: return item.display_name()))
	_say("", "")
	# Seconds of the Short, not of a unique's slowed-down game.
	await create_timer(1.2, true, false, true).timeout
	_away()

	# Back on the doll, a socket a cut.
	_leave_fight()
	main._show_corner(true)
	await _open_bag()
	# A close-up on the doll, the captions in the rows over it.
	var doll: Rect2 = main.bag_page._worn_panel.get_global_rect()
	var view := Rect2(Vector2(doll.get_center().x - CLOSEUP.x / 2.0, doll.position.y - 90.0).round(), CLOSEUP)
	view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
	_close_up(view)
	caption_middle = 0.14
	var worn := _dress(inventory)
	var equipment: Equipment = inventory.equipment
	for socket: Equipment.Socket in worn:
		equipment.worn[socket] = worn[socket]
		main.bag_page.refresh()
		main._show_damage()
		await create_timer(FILL_CUT).timeout
	_say("%d uniques at once.\nnever looked better" % equipment.worn.size(), "")
	await create_timer(2.6).timeout
	await _end_card(view)
	await _end()


## A unique for every socket: those that fell first, the rest from the pool, never a two-hander (it would close
## the offhand). Socket -> piece, in the doll's order.
func _dress(inventory: Inventory) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var pool: Array = finds.duplicate()
	for id: String in UniqueTable.pool_for(UniqueTable.UNIQUES.keys()):
		pool.append(Item.rolled_unique(id, rng, LEVEL))
	var worn := {}
	for socket: Equipment.Socket in Equipment.sockets():
		for piece: Item in pool:
			if Equipment.fits(socket, piece) and not LootTable.two_handed(piece.type) \
					and not worn.values().has(piece) and inventory.equipment.item_at(socket) == null:
				worn[socket] = piece
				break
	return worn
