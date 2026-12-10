extends "res://tests/short.gd"
## Short: no clicking, whole wall (`shorts-scenarios.md` #11), the Hands Off achievement. The first ice wall, the
## cursor gliding off the picture, the sword alone chipping the wall down on its own swings; the wall falls and
## Hands Off's banner comes up, the payoff under it.

## The first wall, and the swings the sword takes to bring it down.
const WALL := 0
const SWINGS := 14
const ACHIEVEMENT := "metronome"


func _run() -> void:
	var inventory: Inventory = await _open_main("handsoff")
	inventory.level = 30
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var cell := Vector2i((MapBuilder.START_LAND_RADIUS + 1 + WALL * MapBuilder.WALL_STEP) * Chart.CELL_TILES, 0)
	var fight := Encounter.for_wall(cell)
	fight.arm({"damage": fight.hp / SWINGS * 1.02, "attack_speed": 2.0, "crit_chance": 0.0})
	_fight(fight, "ice", "plain", 1, "alpine", Characters.FIRST, cell)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await _standing(fight)
	_pointer = _enemy_spot() + Vector2(10, 20)
	caption_middle = 0.26

	_start()
	_say("not clicking.\nnot even once", "")
	await create_timer(0.6).timeout
	await _glide(Vector2(root.size) + Vector2(40, 60), 0.7)
	await create_timer(1.2).timeout
	_say("paws off.\nthis is torture", "")
	while fight.kills() == 0:
		await process_frame
	_say("", "")
	print("Clicks: %d" % int(fight.tally.get("clicks", 0)))
	inventory.achievements[ACHIEVEMENT] = 1
	main.banner.achievements([ACHIEVEMENT] as Array[String], inventory)
	await create_timer(1.0).timeout
	# Under the banner and the verdict, on the rock.
	caption_middle = 0.74
	_say("wall down. zero clicks.\npaws still clean", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
