extends "res://tests/short.gd"
## Short: the chest got hungry (`shorts-scenarios.md` #70), the Hungry Mimics curse: a mimic has three times the
## health and leaves six pieces, not four. A mimic as it is, a moment; then the same chest under the curse, its bar
## three times the number, clicked down hard; the payoff counts the pieces it left.

const ENV := "forest"
## Clicks the mimic as it is would take: the cursed one takes three times as many.
const CLICKS := 13


func _run() -> void:
	await _open_main("mimics")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var plain := Encounter.for_tile(CELL, ENV, "", true)
	var stats := {"damage": ceilf(plain.hp / CLICKS), "attack_speed": 0.0, "crit_chance": 0.0}
	plain = _showcase(ENV, [], stats, 0.0, 3, "morning", plain)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(plain)

	_start()
	_say("i made the chests\nangrier. on purpose", "")
	await create_timer(2.0).timeout
	var fight := _showcase(ENV, [Curses.effect(Curses.HUNGRY_MIMICS)], stats, 0.0, 3, "morning",
			Encounter.for_tile(CELL, ENV, "", true))
	var pieces := [0]
	fight.loot_dropped.connect(func(_index: int, _item: Item) -> void: pieces[0] += 1)
	await _standing(fight)
	_say("three times the\nhealth. why", "")
	await create_timer(1.2).timeout
	await _glide(_enemy_spot(), 0.2)
	await _click_out(fight, 0.06)
	_away()
	await create_timer(1.0).timeout
	_say("%d pieces, not %d.\nthe bites were fine" % [pieces[0], Encounter.MIMIC_ROLLS], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
