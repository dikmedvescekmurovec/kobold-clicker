extends "res://tests/short.gd"
## Short: one click, ten kills (`shorts-scenarios.md` #2, its cards in the kobold's voice of `shorts-guidelines.md`).
## A farm run, one click sized to the first `KILLS` bodies' health and one point over, and the overkill every
## killing blow carries into the next body (`Encounter._take_carried`) felling them down the line, told nothing
## (the reveal); the body after them stands, taking the one point, under the payoff card: what the last of the
## ten died to, read off the fight as it fell.

const KILLS := 10
const ENV := "forest"
## Land past the fifth wall, where a click that fells ten is a number worth the hook.
const SPOT := Vector2i((MapBuilder.START_LAND_RADIUS + 3 + 5 * MapBuilder.WALL_STEP) * Chart.CELL_TILES, 0)
## Bodies walking in quickly, so the chain runs in seconds; no swing of the hero's own and no crit.
const HERO := {"spawn_speed": 60.0}
const ROSTERS := 300


func _run() -> void:
	var inventory: Inventory = await _open_main("overkill")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	# Deep enough that ten bodies' experience raises no "Level up" over the captions.
	inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_fights_only()
	var fight := Encounter.farm(SPOT, ENV)
	# A run's every tenth body is an elite: the ten all commons, so the last of them falls to a scrap.
	fight.elite_every = KILLS + 1
	# Every body drawn up front on a seeded generator, so the click's size is known before it lands; the seed
	# the one whose tenth body is the least of the ten's health, so the payoff's leftover is a scrap.
	var best := 0
	var least := INF
	for seed in ROSTERS:
		_draw_lineup(fight, seed)
		var share: float = fight.health[KILLS - 1] / _sum(fight.health.slice(0, KILLS))
		if share < least:
			least = share
			best = seed
	_draw_lineup(fight, best)
	print("Roster seed %d: the tenth body %.1f%% of the click" % [best, least * 100.0])
	fight.stone_drops = false
	var stats := HERO.duplicate()
	# `arm` adds the bare hand's damage to the gear's.
	stats["damage"] = _sum(fight.health.slice(0, KILLS)) + 1.0 - Encounter.BARE_DAMAGE
	fight.arm(stats)
	print("One click: %s" % BigNumber.format(fight.damage))
	fight.loot_rng.seed = WORLD_SEED
	fight.orb_rng.seed = WORLD_SEED
	var last := [0.0]
	fight.enemy_died.connect(func(index: int) -> void:
		if index == KILLS - 1:
			last[0] = fight.health[index] - fight.hp)
	_fight(fight, ENV, "plain", 2, "golden", Characters.FIRST, SPOT)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await _standing(fight)
	var home := _enemy_spot()
	_pointer = home + Vector2(30, 40)
	# In the sky over the fighters' heads: the default stands on them.
	caption_middle = 0.26

	_start()
	_say("i'm clicking once.\nONCE", "")
	await _glide(home, 0.5)
	await create_timer(0.3).timeout
	await _click(0.06, 0.1)
	_say("", "")
	_pointer = Vector2(root.size) + Vector2(40, 40)
	while fight.kills() < KILLS or fight.phase != Encounter.Phase.WAITING:
		if fight.kills() > KILLS:
			push_error("The click felled more than %d: the leftover was not one point" % KILLS)
			break
		await process_frame
	if fight.kills() != KILLS:
		push_error("The click felled %d, not %d" % [fight.kills(), KILLS])
	print("The last of the ten died to %s" % BigNumber.format(last[0]))
	_say("killed by leftovers.\n%s of them" % BigNumber.format(last[0]), "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


func _draw_lineup(fight: Encounter, seed: int) -> void:
	fight.roster_rng.seed = seed
	fight.lineup.clear()
	fight.health.clear()
	while fight.lineup.size() < KILLS + 2:
		fight._append_enemy(fight.roster_rng)
	fight.hp = fight.health[0]


func _sum(values: PackedFloat64Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total
