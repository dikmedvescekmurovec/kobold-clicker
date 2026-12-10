extends "res://tests/short.gd"
## Short: click faster, hit harder (`shorts-scenarios.md` #83), the Knucklebone Ring: each click within a second
## of the last adds to the clicks, up to its most. Slow clicks first, the streak broken each time; then a burst,
## the numbers growing click by click; once the bonus is whole a body falls to one click.

const ENV := "grass"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 80.0}
const BLOWS := 1.4


func _run() -> void:
	await _open_main("knucklebone")
	_earn_quietly()
	_no_banners()
	_fights_only()
	# A farm rolls each body as the last dies, at its own few points: rolled up front, the showcase's health
	# covers them all, and a click's overkill cannot chain through a row of fresh ones.
	var run := Encounter.farm(CELL, ENV)
	run.roster_rng.seed = WORLD_SEED
	for extra in 80:
		run._append_enemy(run.roster_rng)
	var fight := _showcase(ENV, ["knucklebone"], STATS, BLOWS, 2, "noon", run)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()
	var most := UniqueTable.dial("knucklebone_ring", "most", 1)
	var step := UniqueTable.dial("knucklebone_ring", "step", 1)

	_start()
	_say("slow clicks are\nsad clicks", "")
	for slow in 4:
		await _poke(fight, 1.3)
	_say("faster.\nmy paw hurts", "")
	# Every click counts towards the streak, landed or not, so the beat keeps on through the walk-ins.
	for click in ceili(most / step) + 2:
		await _poke(fight, 0.14)
	_say("+%d%% click damage.\npaw retired" % roundi(most), "")
	for last in 24:
		await _poke(fight, 0.14)
	await _end_card(whole)
	await _end()


## One click on the body standing, or on where it will stand.
func _poke(fight: Encounter, after: float) -> void:
	if fight.phase == Encounter.Phase.WAITING:
		_pointer = _enemy_spot()
	await _click(0.03, after)
