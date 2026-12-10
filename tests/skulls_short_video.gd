extends "res://tests/short.gd"
## Short: every skull, +10% (`shorts-scenarios.md` #93). Depth n of the cave pays n skulls and each unspent skull is
## `Curses.SKULL_DAMAGE`% more damage. Four cuts, Gollux at the foot of depths 1 to 4 (each cut opens on his floor),
## his health the same each time; after each the depth is counted won and the hero armed again from the save, so
## the numbers off his blows climb with the pile: 1, 3, 6, 10 skulls.

const DEPTHS := 4
const LEVEL := 30
const CLICKS := 8.0


func _run() -> void:
	var inventory: Inventory = await _open_main("skulls")
	inventory.level = LEVEL
	inventory.dungeon_depth = 0
	inventory.curses = []
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	inventory.equipment.equip(Equipment.Socket.WEAPON, Item.rolled("Iron Sword", ItemRarity.Rarity.RARE, rng, LEVEL))
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	var health := 0.0
	for depth in range(1, DEPTHS + 1):
		var fight := Encounter.for_dungeon(depth - 1)
		fight.roster_rng.seed = WORLD_SEED
		# His floor, the last of the depth, made the first the fight has.
		fight.first_floor = depth * fight.enemies - 1
		fight.lineup.clear()
		fight.health.clear()
		fight._append_enemy(fight.roster_rng)
		fight.stone_drops = false
		_armed(fight, {"attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 60.0})
		if health == 0.0:
			health = fight.average_blow(false) * CLICKS
		fight.health[0] = health
		fight.hp = health
		_fight(fight, Encounter.DUNGEON_ENV, "plain", 1, "night", Characters.FIRST, Vector2i.ZERO, "The Descent")
		await _standing(fight)
		_pointer = _enemy_spot()
		if depth == 1:
			_start()
			_say("the cave pays\nin skulls", "")
		if depth == 2:
			_say("1, 3, 6, 10...\ncounting is hard", "")
		await _click_out(fight, 0.12, func() -> bool: return fight.kills() > 0)
		inventory.dungeon_depth = depth
		print("Depth %d won: %d skulls, +%d%%" % [depth, inventory.free_skulls(), roundi(inventory.skull_damage())])
		await create_timer(0.6).timeout
	_away()
	_say("%d skulls: +%d%% damage.\nspicy gold" % [inventory.free_skulls(), roundi(inventory.skull_damage())], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
