extends "res://tests/tree_short.gd"
## Short: 94 points (`shorts-scenarios.md` #67). A grown tree with every node empty and the points to fill it, then a point a press, shallowest node first, the damage a second the panel reads told over each
## press, faster as it goes; the last point, then the logo and the link.

const NODES := 15
## The pause after a press, the first node's and the last's, the ones between eased from one to the other.
const FIRST_TAP := 0.08
const LAST_TAP := 0.02


func _run() -> void:
	var inventory: Inventory = await _open_main("spend")
	var paths := _paths(NODES)
	_grow(paths)
	# Every achievement the full tree reaches earned now, quietly: a press's save would raise them over the Short.
	_stage(paths)
	_earn_quietly()
	_stage(paths, false)
	# Every point the nodes take and none for the root: the tree ends full and the points at nothing.
	inventory.level = 1 + _most(paths)
	main._character.set_state(inventory.level, 0)
	main._show_damage()
	var points := inventory.skills.points(inventory.level)
	await _open_tree()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.3).timeout

	_start()
	var was := _dps()
	_say("%d points to spend.\nhold me back" % points, "")
	await create_timer(1.8).timeout
	for i in paths.size():
		var path := paths[i]
		await _glide(_square_spot(path), 0.08)
		if i == 3:
			_say("ok one more.\nok one more", "")
		elif i == paths.size() - 5:
			_say("", "")
		var pause := lerpf(FIRST_TAP, LAST_TAP, i / float(paths.size() - 1))
		while inventory.skills.rank_of(path) < SkillTree.most_ranks(inventory.skills.stones[path]):
			var before := inventory.skills.rank_of(path)
			await _click(0.02, pause)
			if inventory.skills.rank_of(path) == before:
				push_error("A press on %s spent nothing" % path)
				break
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.3).timeout
	_say("%s to %s.\nno notes" % [BigNumber.format(was), BigNumber.format(_dps())], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


func _square_spot(path: String) -> Vector2:
	return (main.bag_page._tree.squares[path] as Control).get_global_rect().get_center()
