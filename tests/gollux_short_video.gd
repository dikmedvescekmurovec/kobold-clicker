extends "res://tests/short.gd"
## Short: Gollux (`shorts-scenarios.md` #31). Down the Descent a floor a click, the floors counted, then Gollux at the foot of the depth,
## his real health under his name, clicked down; the depth won. The hero has three depths won already, so the
## depth on screen is the fourth.

const WON := 3
## How many clicks Gollux takes.
const GOLLUX_CLICKS := 16


func _run() -> void:
	await _open_main("gollux")
	main.inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_fights_only()
	var fight := Encounter.for_dungeon(WON)
	fight.roster_rng.seed = WORLD_SEED
	# Every floor's body falls to one click; Gollux, the last of the depth, is re-armed for his own.
	# Ten times the first floor's health: the fourteen floors grow under eightfold, and a believable number
	# floats off each blow.
	fight.arm({"damage": fight.hp * 10.0, "attack_speed": 0.1, "spawn_speed": 60.0})
	_fight(fight, Encounter.DUNGEON_ENV, "plain", 1, "night", Characters.FIRST, Vector2i.ZERO, "The Descent")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await _standing(fight)
	var spot := _enemy_spot()
	_pointer = spot + Vector2(30, 40)

	_start()
	caption_middle = 0.26
	_say("whatever shrank me\nlives down here", "")
	await _glide(spot, 0.3)
	await create_timer(0.9).timeout
	var floors := fight.enemies - 1
	while fight.index < floors:
		await _standing(fight)
		_pointer = _enemy_spot()
		var at := fight.index
		# Each floor's body to the point and a tenth over: more would carry through the floors after it.
		fight.arm({"damage": fight.hp * 1.1, "attack_speed": 0.1, "spawn_speed": 60.0})
		await _hit(fight, 0.05)
		if at == 3:
			_say("deeper.\nit's getting cold", "")
		elif at == 8:
			_say("", "")
		while fight.index == at:
			await process_frame
	await _standing(fight)
	var health := fight.enemy_max_hp()
	fight.arm({"damage": health / GOLLUX_CLICKS * 1.02, "attack_speed": 0.1, "spawn_speed": 60.0})
	_pointer = _enemy_spot()
	_say("", "")
	await create_timer(1.2).timeout
	var jitter := RandomNumberGenerator.new()
	jitter.seed = WORLD_SEED
	var home := _pointer
	var tries := 0
	while fight.index < fight.enemies and fight.cleared() == 0 and tries < GOLLUX_CLICKS * 3:
		tries += 1
		_pointer = home + Vector2(jitter.randf_range(-5, 5), jitter.randf_range(-5, 5)).round()
		await _hit(fight, 0.09)
	# Depth n won pays n skulls (`Inventory.skull_allowance`).
	_say("depth %d won. +%d skulls.\nwho's short now" % [WON + 1, WON + 1], "")
	await create_timer(2.6).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(whole)
	await _end()


## A click on the fight, and where the pushed press was not counted, the fight clicked as the scene's own
## handler would.
func _hit(fight: Encounter, after: float) -> void:
	var before := int(fight.tally.get("clicks", 0))
	await _click(0.04, after)
	if int(fight.tally.get("clicks", 0)) == before:
		combat._swing()
		fight.click()
		combat.hud.refresh()
