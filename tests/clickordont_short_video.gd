extends "res://tests/short.gd"
## Short: click or don't? (`shorts-scenarios.md` #20), the Metronome against the Berserker's Band on the same land,
## the same lineup and the same hero. Under the Metronome the cursor's clicks land as nothing while the sword's
## swings hit three times over (played fast); under the Band the sword hangs still and the clicking turns frantic.
## The payoff is the two fights' clocks.

const ENV := "grass"
const BLOW := 100.0
## A body's health in blows, the hero's swings a second, and how fast the Metronome's fight plays.
const BLOWS := 8.0
const SWING := 1.5
const FAST := 4.0


func _run() -> void:
	var inventory: Inventory = await _open_main("clickordont")
	inventory.level = 20
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	var swung := _staged("metronome")
	await _standing(swung)

	_start()
	_say("click or\ndon't click?", "")
	await create_timer(1.2).timeout
	_say("this sword hates\nmy clicks", "")
	_play_at(FAST)
	var a := await _clear(swung, 0.25)
	_play_at(1.0)
	_full_speed()
	_say("", "")
	await create_timer(0.5).timeout
	var clicked := _staged("berserk")
	await _standing(clicked)
	_say("this ring hates\nmy sword", "")
	var b := await _clear(clicked, 0.03)
	_away()
	print("Metronome %.1f s, Berserker's Band %.1f s" % [a, b])
	_say("%.1fs vs %.1fs.\nmy fingers have opinions" % [a, b], "")
	await create_timer(3.0).timeout
	await _end_card(whole)
	await _end()


## The same tile fight under one unique's `effect`, on screen.
func _staged(effect: String) -> Encounter:
	var fight := Encounter.for_tile(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	for i in fight.health.size():
		fight.health[i] = BLOW * BLOWS
	fight.hp = BLOW * BLOWS
	fight.effects = [effect]
	fight.arm({"damage": BLOW, "attack_speed": SWING, "crit_chance": 0.0, "spawn_speed": 60.0})
	_fight(fight, ENV, "plain", 1, "noon")
	return fight


## Clicks every `after` seconds until the fight is over; the fight clock's seconds it took.
func _clear(fight: Encounter, after: float) -> float:
	var jitter := RandomNumberGenerator.new()
	jitter.seed = WORLD_SEED
	while not fight.finished:
		if fight.phase == Encounter.Phase.WAITING:
			_pointer = _enemy_spot() + Vector2(jitter.randf_range(-4, 4), jitter.randf_range(-4, 4)).round()
			await _click(0.03, after)
		else:
			await process_frame
	return fight.seconds - fight.time_left
