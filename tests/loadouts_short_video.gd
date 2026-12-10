extends "res://tests/short.gd"
## Short: three builds, one button (`shorts-scenarios.md` #97), loadouts. Three sets remembered (`Item.loadouts`):
## 1 a greatsword, 2 a dagger and its off-hand, 3 the Hoardheart and The Tithe on a plain sword. The bag open over a
## lair boss's last life (held upright a tap on the fight would shut it, so the sword fights alone, and every build
## is a swinging one); the loadout buttons pressed in turn, the fight armed again each time so the corner's numbers
## move; the last press is the one that finishes him. The payoff reads the damage a second either side of it.

const ENV := "desert"
const LEVEL := 40
const SETS := [
	[[Equipment.Socket.WEAPON, "Golden Greatsword", ItemRarity.Rarity.ELITE]],
	[[Equipment.Socket.WEAPON, "Golden Kris", ItemRarity.Rarity.ELITE],
			[Equipment.Socket.OFFHAND, "Steel Main-Gauche", ItemRarity.Rarity.RARE]],
	[[Equipment.Socket.WEAPON, "Iron Sword", ItemRarity.Rarity.COMMON]],
]
const SWINGS := {"spawn_speed": 60.0}
## Loadouts pressed in turn, as 0-based numbers, the first worn as the Short opens.
const PRESSES := [0, 1, 2, 0]


func _run() -> void:
	var inventory: Inventory = await _open_main("loadouts")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	inventory.items.clear()
	for socket: Equipment.Socket in Equipment.Socket.values():
		inventory.equipment.unequip(socket)
	Settings.loadouts_now = true
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	for n in SETS.size():
		for spec: Array in SETS[n]:
			var piece := Item.rolled(spec[1], spec[2], rng, LEVEL)
			piece.loadouts[n] = spec[0]
			inventory.add(piece)
	for spec: Array in [[Equipment.Socket.RING_LEFT, "hoardheart"], [Equipment.Socket.RING_RIGHT, "the_tithe"]]:
		var ring := Item.rolled_unique(spec[1], rng, LEVEL)
		ring.loadouts[2] = spec[0]
		inventory.add(ring)
	inventory.gold = 1e9
	inventory.loadout = 2
	inventory.switch_loadout(PRESSES[0])
	_earn_quietly()
	_no_banners()
	main._sync_character()
	_fights_only()
	var fight := Encounter.for_lair(CELL, ENV, EnemyRoster.LAIRS[ENV], MapBuilder.LAIR_LIVES - 1)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	_armed(fight, SWINGS)
	var blow := fight.average_blow(true) * fight.attack_speed
	fight.health[0] = blow * 9.0
	fight.hp = fight.health[0]
	_fight(fight, ENV, "plain", 2, "golden")
	main._let_bag_over()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.2
	await _standing(fight)
	_away()
	var before := 0.0
	var after := 0.0

	_start()
	_say("three builds.\ncan't pick one", "")
	for at in range(1, PRESSES.size()):
		await create_timer(2.0).timeout
		if at == 1:
			_say("swords. daggers. gold.\nwhy choose", "")
		if at == PRESSES.size() - 1:
			_say("", "")
			before = _dps()
		var button: Button = main.bag_page.loadout_button(PRESSES[at])
		await _glide(button.get_global_rect().get_center(), 0.35)
		await _click(0.06, 0.1)
		_armed(fight, SWINGS)
		after = _dps()
		_away()
	while not fight.finished:
		await process_frame
	print("Swapped %s -> %s a second" % [before, after])
	_say("swapped mid-fight: %s to %s\na second. indecision wins" % [BigNumber.format(before), BigNumber.format(after)],
			"")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
