extends "res://tests/short.gd"
## Short: every monster in my game (`shorts-scenarios.md` #13). Every body in `EnemyRoster` but the ice wall, a cut
## each on a land of its own, felled by one click: the commons first, then the elites and the bosses, the cave's
## after them, and Gollux last, held for the payoff.

const SKIES := ["morning", "noon", "golden", "alpine", "twilight", "night"]
const CUT := 0.24
## Where the Headless Horseman's line is said: no head, an easier click.
const HORSEMAN := "Headless Horseman"


func _run() -> void:
	var inventory: Inventory = await _open_main("monsters")
	inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var order := _order()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	for i in order.size():
		var name: String = order[i]
		var cave := EnemyRoster.environments_of(name).has(Encounter.DUNGEON_ENV)
		var lands := EnemyRoster.environments_of(name)
		var env: String = Encounter.DUNGEON_ENV if cave else (lands[i % lands.size()] if lands.size() > 0 else "grass")
		var fight := Encounter.for_tile(CELL, env, "plain")
		fight.lineup[0] = name
		# The cave's own look: a descent's fight draws its rock.
		fight.dungeon = cave
		# One click to its health and a little over: a believable number floats off it.
		fight.arm({"damage": fight.health[0] * 1.3, "attack_speed": 0.1, "crit_chance": 0.0})
		_fight(fight, env, "plain", 1 + i % CombatScene.AREA_LAYOUTS, "night" if cave else SKIES[i % SKIES.size()])
		while fight.phase != Encounter.Phase.WAITING:
			fight.advance(0.05)
		await process_frame
		_pointer = _enemy_spot()
		if i == 0:
			_start()
			_say("everyone here\ngets one click", "")
			await create_timer(0.8).timeout
		elif i == 4:
			_say("", "")
		elif name == HORSEMAN:
			_say("the horseman had\nno head. made it easier", "")
		elif i == order.find(HORSEMAN) + 4:
			_say("", "")
		var last := i == order.size() - 1
		await create_timer(0.6 if last else 0.03).timeout
		await _click(0.04, 0.0)
		await create_timer(0.4 if last else CUT).timeout
	# Held on Gollux going down: the next body would walk in under the payoff.
	combat.process_mode = Node.PROCESS_MODE_DISABLED
	_away()
	_say("%d monsters. not one\ngot a second click" % order.size(), "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


## Every body but the wall: commons, elites, bosses, then the cave's, Gollux last.
func _order() -> Array[String]:
	var land: Array[String] = []
	var cave: Array[String] = []
	for name in EnemyRoster.names():
		if name == Encounter.WALL_NAME or name == "Gollux":
			continue
		(cave if EnemyRoster.environments_of(name).has(Encounter.DUNGEON_ENV) else land).append(name)
	land.sort_custom(func(a: String, b: String) -> bool: return EnemyRoster.tier_of(a) < EnemyRoster.tier_of(b))
	cave.sort_custom(func(a: String, b: String) -> bool: return EnemyRoster.tier_of(a) < EnemyRoster.tier_of(b))
	land.append_array(cave)
	land.append("Gollux")
	return land
