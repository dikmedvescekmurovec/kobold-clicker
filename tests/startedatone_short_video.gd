extends "res://tests/short.gd"
## Short: this started at one (`shorts-scenarios.md` #28). One cut a stage, the hero clicking a body on the land
## past that many walls broken (0, 1, 3, 5, 7 and 10), dressed for it: a level, a sword of that land's item level
## and a rarity a step up, armed past the first cut to fell that land's body in three clicks, and the character
## panel in the corner saying the damage. The first cut is the Broken Sword as it is; the payoff is the last cut's
## damage a second.

const WALLS := [0, 1, 3, 5, 7, 10]
const LEVELS := [1, 12, 30, 48, 66, 90]
const SWORDS := ["Broken Sword", "Wooden Sword", "Iron Sword", "Steel Sword", "Golden Sword", "Masterwork Sword"]
const RARITIES := [ItemRarity.Rarity.COMMON, ItemRarity.Rarity.UNCOMMON, ItemRarity.Rarity.RARE,
		ItemRarity.Rarity.RARE, ItemRarity.Rarity.ELITE, ItemRarity.Rarity.ELITE]
const CUT := 1.7


func _run() -> void:
	var inventory: Inventory = await _open_main("startedatone")
	inventory.first_sword_taken = true
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	var fight := _stage(inventory, 0)
	await _standing(fight)
	_pointer = _enemy_spot()
	var start := BigNumber.format(main._character._per_click)

	_start()
	_say("this used to be\n%s damage" % start, "")
	var last := 0.0
	for stage in WALLS.size():
		if stage > 0:
			fight = _stage(inventory, stage)
			await _standing(fight)
		if stage == 1:
			_say("one wall\nat a time", "")
		elif stage == 3:
			_say("", "")
		var until := Time.get_ticks_msec() + int(CUT * 1000.0)
		while Time.get_ticks_msec() < until:
			if fight.phase == Encounter.Phase.WAITING:
				_pointer = _enemy_spot()
			await _click(0.04, 0.09)
		last = _dps()
	_say("%s a second at wall %d.\nnot done" % [BigNumber.format(last), WALLS[-1]], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


## The hero as they stand after `WALLS[stage]` walls, on a fight of the land past the last of them.
func _stage(inventory: Inventory, stage: int) -> Encounter:
	var walls: int = WALLS[stage]
	var radius := 6 if walls == 0 else MapBuilder.START_LAND_RADIUS + 1 + (walls - 1) * MapBuilder.WALL_STEP + 3
	var cell := Vector2i(radius * Chart.CELL_TILES, 0)
	var env: String = main.view.env_at(cell)
	if env not in ["grass", "forest", "dirt", "desert", "ice", "mountains"]:
		env = "grass"
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED + stage
	inventory.level = LEVELS[stage]
	var sword := Item.rolled(SWORDS[stage], RARITIES[stage], rng, maxi(MapBuilder.item_level_of(cell), 1))
	inventory.equipment.equip(Equipment.Socket.WEAPON, sword)
	main._sync_character()
	_earn_quietly()
	var fight := Encounter.for_tile(cell, env)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	# Past the first cut the hero is the land's match, a body three clicks: the walls' own health curve is what
	# the number climbs on.
	_armed(fight, {"crit_chance": 0.0} if stage == 0 else
			{"crit_chance": 0.0, "damage": fight.hp / 3.0, "attack_speed": 1.5})
	_fight(fight, env, "plain", 1 + stage % 3, ["noon", "golden", "alpine", "noon", "golden", "noon"][stage], \
			Characters.FIRST, cell)
	print("Wall %d: %s on %s, %s a click, %s a second" % [walls, sword.display_name(), env,
			BigNumber.format(main._character._per_click), BigNumber.format(_dps())])
	return fight
