extends "res://tests/short.gd"
## Short: built for one job (`shorts-scenarios.md` #77), Mason's Chisel: triple damage against the ice wall alone.
## The same hand on ordinary bodies, ordinary numbers; then the first ice wall, every number three times over, and
## the clock read as it falls. The hand's damage is the wall's own health over the clicks it should take.

const ENV := "forest"
const CLICKS := 30
const WALL := 0


func _run() -> void:
	await _open_main("chisel")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var cell := Vector2i((MapBuilder.START_LAND_RADIUS + 1 + WALL * MapBuilder.WALL_STEP) * Chart.CELL_TILES, 0)
	var wall := Encounter.for_wall(cell)
	var stats := {"damage": ceilf(wall.hp / (CLICKS * Encounter.CHISEL_TIMES)), "attack_speed": 0.0,
			"crit_chance": 0.0, "spawn_speed": 80.0}
	var fight := _showcase(ENV, ["chisel"], stats, 3.0, 2, "morning")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("this chisel is useless.\non monsters", "")
	await _click_out(fight, 0.25, func() -> bool: return fight.kills() >= 3)
	_say("", "")
	wall.wear(["chisel"])
	wall.arm(stats)
	_fight(wall, "ice", "plain", 1, "alpine", Characters.FIRST, cell)
	await _standing(wall)
	var began := wall.time_left
	await _glide(_enemy_spot(), 0.2)
	await _click_out(wall, 0.07)
	var took := began - wall.time_left
	_away()
	caption_middle = 0.74
	_say("x%d on walls. down in %.1fs.\none job, done" % [roundi(Encounter.CHISEL_TIMES), took], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
