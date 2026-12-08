extends "res://tests/tree_short.gd"
## Short: the skill tree, root to monster. It opens on the grown tree ("I BUILT THIS."), cuts back to the
## grey root alone, then a node a cut, shallowest first, each full of points, the hero's level the points the
## tree holds and the damage a second climbing with it; back on the grown tree, then the logo and the link.

const NODES := 15
## How long a node's cut runs, the first and the last, the ones between eased from one to the other.
const FIRST_CUT := 0.7
const LAST_CUT := 0.35


func _run() -> void:
	await _open_main("grow")
	var paths := _paths(NODES)
	_grow(paths)
	var dps: Array[float] = []
	for count in NODES + 1:
		_stage(paths.slice(0, count))
		dps.append(_dps())
	print("Damage a second, node by node: ", dps)
	await _open_tree()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.3).timeout

	_start()
	_say("I BUILT THIS.", "%s DPS" % BigNumber.format(dps[NODES]))
	await create_timer(1.8).timeout
	_stage([])
	_redraw_tree()
	_say("IT STARTED AS\nONE ROCK.", "%s DPS" % BigNumber.format(dps[0]))
	await create_timer(1.5).timeout
	for count in range(1, NODES + 1):
		_stage(paths.slice(0, count))
		_redraw_tree()
		_say("%s DPS" % BigNumber.format(dps[count]), "NODE %d" % count)
		await create_timer(lerpf(FIRST_CUT, LAST_CUT, (count - 1) / float(NODES - 1))).timeout
	_say("%s DPS" % BigNumber.format(dps[NODES]), "FROM ONE ROCK")
	await create_timer(1.8).timeout
	await _end_card(whole)
	await _end()

