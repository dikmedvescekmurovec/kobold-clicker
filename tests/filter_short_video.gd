extends "res://tests/short.gd"
## Short: the ruthless loot filter (`shorts-scenarios.md` #85), the sixth wall's: drops under the filter's rarity
## are left on the floor. A farm run at a high drop rate, a body a click, the drops spraying into the fight's
## pouch; then the filter set to Rare and up (`Settings.filter_rarity`, read by `Inventory.leaves_behind`, which the
## fight is handed as `main._open_fight` hands it) and the kills go on with nothing kept until a piece passes. The
## hero's farthest land is six walls out, so the filter is his.

const ENV := "forest"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 90.0,
		"drop_rate": 400.0}
const SPRAY := 6
const MOST := 60


func _run() -> void:
	var inventory: Inventory = await _open_main("filter")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.farthest_land = MapBuilder.START_LAND_RADIUS + 6 * MapBuilder.WALL_STEP
	var rarity := Settings.filter_rarity
	Settings.filter_rarity = 0
	_earn_quietly()
	_no_banners()
	_fights_only()
	var run := Encounter.farm(CELL, ENV)
	run.roster_rng.seed = WORLD_SEED
	for extra in MOST + SPRAY + 5:
		run._append_enemy(run.roster_rng)
	var fight := _showcase(ENV, [], STATS, 0.9, 2, "morning", run)
	fight.loot_rng.seed = WORLD_SEED
	combat.autodiscard = inventory.leaves_behind.bind(fight.item_level())
	var kept: Array[Item] = []
	fight.loot_dropped.connect(func(_index: int, item: Item) -> void:
		if not inventory.leaves_behind(item, fight.item_level()):
			kept.append(item))
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("junk every\nfive seconds", "")
	await _click_out(fight, 0.35, func() -> bool: return fight.kills() >= SPRAY)
	Settings.filter_rarity = ItemRarity.Rarity.RARE
	kept.clear()
	var from := fight.kills()
	_say("now the junk stays\non the floor", "")
	await _click_out(fight, 0.3, func() -> bool: return not kept.is_empty() or fight.kills() >= from + MOST)
	_away()
	Settings.filter_rarity = rarity
	if kept.is_empty():
		push_error("Nothing passed the filter in %d kills" % MOST)
		await _end()
		return
	await create_timer(1.6).timeout
	_say("%d kills, one drop kept:\n%s. only the best" % [fight.kills() - from, kept[0].display_name().to_lower()],
			"")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
