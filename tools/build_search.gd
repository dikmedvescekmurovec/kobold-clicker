extends "res://tests/harness.gd"
## Build search (the user's ask, 2026-12-09, an exception to balance by hand: it reports and pins nothing).
## Rolls random builds -- a piece a socket, uniques among them, a skill tree and its points spent at random --
## for a hero of `--level` on land `--depth` deep, scores each on the game's own code, breeds the best (`_evolve`)
## and writes which lines, uniques and capstones crowd the top. How to run it: COMMANDS.md.
## Every run appends its random builds (never the bred ones, which are picked) to its folder's builds.csv, a
## store `tools/build_weights.py` fits each line's weight over; the seed is new each run unless given.
##
## Scores idle (`Encounter.per_second`) and click (`average_blow(false)`) alone, the user's (2026-12-09: gold,
## experience and finds an hour went, and the fight that played for them). Both are read off the armed fight with
## no dice, so a build scores the same every time. They leave out what `average_blow` does: elite and first-blow
## damage, after-click damage, streaks. No heirloom doll, curses, collection log or tile modifiers.
##
## A genome is {gear: socket -> Item, tree: path -> Item, ranks: path -> points}; the root's points are not in
## it, the root takes whatever the nodes leave (`_hero`).

const METRICS := ["idle", "click"]
## A socket's chance of a unique in a random build: this tool's dial, not the game's.
const UNIQUE_SHARE := 0.25
## The share of builds a metric's "top" is, for the lift tables.
const TOP_SHARE := 0.02
## A run writes under it in L<level>_D<depth>_R<rank>/, so runs side by side keep their own and no store mixes
## two ranks, whose builds are not alike (the Abacus is worth far more at IV).
const OUT := "res://build/build_search/"
## The breeding's dials: the best of a generation carried over unchanged, how many a tournament draws, and the
## most points one mutation moves.
const ELITES := 2
const TOURNAMENT := 3
const MOVE_MOST := 3
## Every flag and what it does, for `--help`; the defaults are the vars'.
const FLAGS := {
	"level": "the hero's level; skill points are level - 1",
	"depth": "how deep the land is: item level, walls down",
	"rank": "every unique's achievement rank, 1 to 4 (the Sage's Abacus is worth far more at 4)",
	"env": "the land: grass, forest, desert, ice, mountains or dirt (each has a home unique)",
	"builds": "random builds scored and added to builds.csv",
	"population": "builds bred a generation",
	"generations": "generations bred a metric",
	"swaps": "random builds each unique is swapped into; 0 skips the swap and pair tables",
	"pairs": "of those, builds every two uniques are worn together in; 0 skips the pairs",
	"seed": "the run's seed",
}
## The pairs the report shows a metric, and the fewest builds a pair must have been worn together in to be among
## them (the file holds every pair).
const PAIRS_SHOWN := 25
const PAIRS_LEAST := 5

var level := 30
var depth := 20
var builds := 1000
var population := 40
var generations := 300
var rank := 1
var env := "grass"
var seed_of := 0
## How many of the random builds each unique is swapped into (`_swap_table`); 0 leaves the table out.
var swaps := 200
## How many of those each two uniques are worn together in (`_pair_tables`); 0 leaves the pairs out. ponytail:
## every pair in every build, ~1,100 pairs a build at 52 uniques; past a few minutes, try only the best singles' pairs.
var pairs := 30

var cell: Vector2i
var item_level: int
var walls: int
var points: int
var _ranks := {}
var _kinds := {}  ## slot -> gear kinds that drop
var _uniques := {}  ## slot -> unique ids


func _run() -> void:
	if "--help" in OS.get_cmdline_user_args() or "-h" in OS.get_cmdline_user_args():
		print(_usage())
		quit()
		return
	if not _read_args():
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	var started := Time.get_ticks_msec()
	var rows: Array[Dictionary] = []
	for i in builds:
		var genome := _random_build(rng)
		var row := _scored(genome)
		row["genome"] = genome
		rows.append(row)
		if (i + 1) % 100 == 0:
			print("%d / %d builds, %d s" % [i + 1, builds, (Time.get_ticks_msec() - started) / 1000])
	var report := PackedStringArray([
		"Build search: hero level %d (%d points), depth %d (item level %d, %d walls down), %s, unique rank %d"
				% [level, points, depth, item_level, walls, env, rank],
		"%d random builds; bred %d a generation for %d generations a metric; seed %d"
				% [builds, population, generations, seed_of],
	])
	# Minutes of silence on big trees otherwise (`_pair_counts`' ceiling); build/build_search/watch.ps1 reads it.
	print("Counting feature pairs over %d builds" % rows.size())
	var pairs_all := _pair_counts(rows, rows.size())
	for metric: String in METRICS:
		report.append_array(_section(metric, rows, pairs_all, rng))
	var every_pair := PackedStringArray()
	if swaps > 0:
		var bases := rows.slice(0, swaps)
		var singles := _singles(bases, rng)
		report.append_array(_swap_table(singles))
		if pairs > 0:
			var tables := _pair_tables(bases, singles)
			report.append_array(tables[0])
			every_pair = tables[1]
	report.append("Took %d s" % ((Time.get_ticks_msec() - started) / 1000))
	var folder := OUT + "L%d_D%d_R%d/" % [level, depth, rank]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_write(folder + "report_%d.txt" % seed_of, "\n".join(report))
	if not every_pair.is_empty():
		_write(folder + "pairs_%d.txt" % seed_of, "\n".join(every_pair))
	_append(folder + "builds.csv", rows)
	print("\n".join(report))
	print("Written to %s" % ProjectSettings.globalize_path(folder))
	quit()


## What `--help` says: each flag (`FLAGS`) with what it does and its default, read off its var before any argument
## is.
func _usage() -> String:
	var lines := PackedStringArray(["Usage: <godot> --headless --path . -s res://tools/build_search.gd -- [flags]", ""])
	for flag: String in FLAGS:
		var default: Variant = "new each run" if flag == "seed" else get(flag)
		lines.append("  --%-13s %s (default %s)" % [flag + "=", FLAGS[flag], default])
	return "\n".join(lines)


## The lands a fight can stand on: the six a home unique names.
func _lands() -> Array:
	return UniqueTable.UNIQUES.values().map(func(unique: Dictionary) -> String: return str(unique.get("home", ""))) \
			.filter(func(home: String) -> bool: return not home.is_empty())


## The flags (`FLAGS`) after the script's `--`. Anything else stops it with the usage, and so does a land no
## fight stands on: a typo must not run a long search on the defaults.
func _read_args() -> bool:
	var given := {}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() != 2 or not pair[0] in FLAGS:
			printerr("Not a flag: %s\n%s" % [argument, _usage()])
			return false
		given[pair[0]] = pair[1]
	if not str(given.get("env", env)) in _lands():
		printerr("No land called %s: %s" % [given["env"], ", ".join(_lands())])
		return false
	level = int(given.get("level", level))
	depth = int(given.get("depth", depth))
	builds = int(given.get("builds", builds))
	population = int(given.get("population", population))
	generations = int(given.get("generations", generations))
	rank = int(given.get("rank", rank))
	env = str(given.get("env", env))
	seed_of = int(given.get("seed", randi()))
	swaps = int(given.get("swaps", swaps))
	pairs = int(given.get("pairs", pairs))
	if builds < 1 or population <= ELITES or generations < 1:
		printerr("Needs --builds= of 1 or more, --population= over %d and --generations= of 1 or more" % ELITES)
		return false
	cell = Vector2i(depth * Chart.CELL_TILES, 0)
	item_level = MapBuilder.item_level_of(cell)
	walls = Encounter.walls_inside(cell)
	points = Skills.earned(level)
	SkillTree.root_slots = WallUnlocks.root_branches(walls)
	for id: String in UniqueTable.ids():
		_ranks[id] = rank
		var slot := LootTable.slot_of(UniqueTable.UNIQUES[id]["base"])
		_uniques[slot] = _uniques.get(slot, []) + [id]
	for kind: String in LootTable.KINDS:
		var row: Dictionary = LootTable.KINDS[kind]
		if int(row["weight"]) > 0:
			_kinds[row["slot"]] = _kinds.get(row["slot"], []) + [kind]
	return true


## A piece a socket, a tree of random size and its points spent one at a time on any slot that may take one, the
## root's included, as a player clicking about would. Books are not worn yet, so no node takes their points
## here; a mutation may give it them (`_hero` spends up to the most with the book).
func _random_build(rng: RandomNumberGenerator) -> Dictionary:
	var gear := {}
	for socket: Equipment.Socket in Equipment.sockets():
		gear[socket] = _piece(socket, rng)
	var skills := Skills.new()
	var size := rng.randi_range(1, maxi(1, points / 2))
	for attempt in size * 3:
		var empty := _slots(skills.stones).filter(func(path: String) -> bool: return not skills.stones.has(path))
		if skills.stones.size() >= size or empty.is_empty():
			break
		var path: String = empty[rng.randi_range(0, empty.size() - 1)]
		var node := _node(SkillTree.depth_of(path), rng)
		if node != null:
			skills.place(node, path)
	while skills.points(level) > 0:
		var open := ([""] + skills.stones.keys()).filter(func(path: String) -> bool:
				return skills.why_not(path, level).is_empty())
		skills.rank_up(open[rng.randi_range(0, open.size() - 1)], level)
	skills.ranks.erase("")
	return {"gear": gear, "tree": skills.stones, "ranks": skills.ranks}


## One thing changed: a socket's piece, a node put in (over one or in an empty slot) with a few points, a node
## and all under it taken out, or a few points moved between two nodes or a node and the root.
func _mutated(genome: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var gear: Dictionary = genome["gear"].duplicate()
	var skills := Skills.new()
	skills.stones = genome["tree"].duplicate()
	skills.ranks = genome["ranks"].duplicate()
	match rng.randi_range(0, 3):
		0:
			var sockets := Equipment.sockets()
			var socket: Equipment.Socket = sockets[rng.randi_range(0, sockets.size() - 1)]
			gear[socket] = _piece(socket, rng)
		1:
			var slots := _slots(skills.stones)
			var path: String = slots[rng.randi_range(0, slots.size() - 1)]
			var node := _node(SkillTree.depth_of(path), rng)
			if node != null:
				skills.place(node, path)
				if skills.stones.get(path) == node:
					skills.ranks[path] = rng.randi_range(1, SkillTree.most_ranks(node))
		2:
			var paths := skills.stones.keys()
			if not paths.is_empty():
				var cut: String = paths[rng.randi_range(0, paths.size() - 1)]
				for path: String in paths:
					if _under(path, cut):
						skills.stones.erase(path)
						skills.ranks.erase(path)
		3:
			# "" is the root, which holds what the nodes leave: a point taken from it is one put in a node.
			var paths := [""] + skills.stones.keys()
			var from: String = paths[rng.randi_range(0, paths.size() - 1)]
			var to: String = paths[rng.randi_range(0, paths.size() - 1)]
			var moved := rng.randi_range(1, MOVE_MOST)
			if not from.is_empty():
				skills.ranks[from] = maxi(0, skills.rank_of(from) - moved)
			if not to.is_empty():
				skills.ranks[to] = skills.rank_of(to) + moved
	return {"gear": gear, "tree": skills.stones, "ranks": skills.ranks}


## A child of `a` and `b`: each socket's piece from either, and `a`'s tree with one of `b`'s subtrees grafted
## at a slot `a` has, whole with its points. A graft keeps every path valid: its parent is `a`'s, which opens
## that slot, and everything under it hangs off `b`'s stones as it did there.
func _crossed(a: Dictionary, b: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var gear := {}
	for socket: Equipment.Socket in a["gear"]:
		gear[socket] = (a if rng.randf() < 0.5 else b)["gear"][socket]
	var tree: Dictionary = a["tree"].duplicate()
	var ranks: Dictionary = a["ranks"].duplicate()
	var from: Dictionary = b["tree"]
	var grafts := from.keys().filter(func(path: String) -> bool: return SkillTree.exists(path, tree))
	if not grafts.is_empty():
		var at: String = grafts[rng.randi_range(0, grafts.size() - 1)]
		for path: String in tree.keys():
			if _under(path, at):
				tree.erase(path)
				ranks.erase(path)
		for path: String in from:
			if _under(path, at):
				tree[path] = from[path]
				ranks[path] = b["ranks"].get(path, 0)
	assert(tree.keys().all(func(path: String) -> bool: return SkillTree.can_place(tree[path], path, tree)))
	return {"gear": gear, "tree": tree, "ranks": ranks}


func _under(path: String, top: String) -> bool:
	return path == top or path.begins_with(top + ".")


## Every slot of the tree: the placed ones and the empty ones a connector opens.
func _slots(stones: Dictionary) -> Array:
	var out := stones.keys()
	for parent: String in [""] + stones.keys():
		for index in SkillTree.connectors_of(parent, stones):
			var child := SkillTree.child_of(parent, index)
			if not stones.has(child):
				out.append(child)
	return out


func _piece(socket: Equipment.Socket, rng: RandomNumberGenerator) -> Item:
	var slot: String = Equipment.TAKES[socket]
	var uniques: Array = _uniques.get(slot, [])
	if not uniques.is_empty() and rng.randf() < UNIQUE_SHARE:
		return Item.rolled_unique(uniques[rng.randi_range(0, uniques.size() - 1)], rng, item_level)
	var kinds: Array = _kinds[slot]
	var type := LootTable.tier_at(kinds[rng.randi_range(0, kinds.size() - 1)], item_level, rng)
	return Item.rolled(type, _rarity(rng), rng, item_level)


## A node that may sit `at` deep, or null where the land's deepest tier cannot reach.
func _node(at: int, rng: RandomNumberGenerator) -> Item:
	var deepest := SkillTree.deepest(item_level)
	if at > deepest:
		return null
	var tier := rng.randi_range(at, deepest)
	if rng.randf() < SkillTree.CAPSTONE_SHARE:
		var ids := SkillTree.CAPSTONES.keys()
		return Item.rolled_capstone(ids[rng.randi_range(0, ids.size() - 1)], tier, rng, item_level)
	return Item.rolled(SkillTree.BASES[rng.randi_range(0, SkillTree.BASES.size() - 1)], _rarity(rng), rng,
			item_level, tier, LootTable.weighted_index(SkillTree.CONNECTOR_WEIGHTS, rng))


func _rarity(rng: RandomNumberGenerator) -> ItemRarity.Rarity:
	return rng.randi_range(ItemRarity.Rarity.COMMON, ItemRarity.Rarity.ELITE) as ItemRarity.Rarity


## The build as a hero: gear on (a piece short of its attribute tried again once the points are in), the tree
## placed and the genome's points spent shallowest first, so a parent holds its point before its children ask,
## each node as far as it takes them and the points go; the root takes the rest. What was spent is written back
## to the genome, so a mutation moves the points the build holds, not ones it asked for and could not have.
func _hero(genome: Dictionary) -> Inventory:
	var hero := Inventory.new()
	hero.level = level
	hero.achievements = _ranks
	hero.skills.stones = genome["tree"].duplicate()
	var waiting: Dictionary = genome["gear"].duplicate()
	# Equipment.equip would take a two-hander off for the offhand that follows it in socket order.
	if LootTable.two_handed((waiting[Equipment.Socket.WEAPON] as Item).type):
		waiting.erase(Equipment.Socket.OFFHAND)
	_equip(hero, waiting)
	_equip(hero, waiting)
	var more := hero.node_points()
	var wanted: Dictionary = genome["ranks"]
	var paths := wanted.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return SkillTree.depth_of(a) < SkillTree.depth_of(b))
	for path: String in paths:
		for point in int(wanted[path]):
			if not hero.skills.rank_up(path, level, more):
				break
	while hero.skills.rank_up("", level, more):
		pass
	var spent := hero.skills.ranks.duplicate()
	spent.erase("")
	genome["ranks"] = spent
	_equip(hero, waiting)
	return hero


func _equip(hero: Inventory, waiting: Dictionary) -> void:
	for socket: Equipment.Socket in waiting.keys():
		var piece: Item = waiting[socket]
		hero.items.append(piece)
		if hero.equip(piece, socket):
			waiting.erase(socket)
		else:
			hero.items.erase(piece)


## The metrics and the build's features.
func _scored(genome: Dictionary) -> Dictionary:
	var hero := _hero(genome)
	var fight := Encounter.farm(cell, env)
	fight.wear(hero.effects(), Achievements.ranks(hero))
	fight.arm(hero.stats())
	return {"idle": fight.per_second(), "click": fight.average_blow(false), "features": _features(hero)}


## What the lift tables count: each worn unique, the weapon's kind, each gear line, each line of a node holding
## a point (apart from the gear's: they stack apart) and each capstone holding one.
func _features(hero: Inventory) -> PackedStringArray:
	var out := {}
	for piece: Item in hero.equipment.items():
		if not piece.unique.is_empty():
			out["unique " + piece.unique] = true
			continue
		if LootTable.slot_of(piece.type) == "weapon":
			out["weapon " + LootTable.kind_of(piece.type)] = true
		for mod: Dictionary in piece.mods:
			out["gear " + mod["id"]] = true
	for path: String in hero.skills.ranks:
		if path.is_empty():
			continue
		var node: Item = hero.skills.stones[path]
		if not node.capstone.is_empty():
			out["capstone " + node.capstone] = true
			continue
		for mod: Dictionary in node.mods:
			out["node " + mod["id"]] = true
	var keys := PackedStringArray(out.keys())
	keys.sort()
	return keys


## A metric's part of the report: the spread, the features and pairs that crowd its top, and the bred build.
func _section(metric: String, rows: Array[Dictionary], pairs_all: Dictionary, rng: RandomNumberGenerator
		) -> PackedStringArray:
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[metric] > b[metric])
	var median := float(sorted[sorted.size() / 2][metric])
	var top := sorted.slice(0, maxi(10, roundi(rows.size() * TOP_SHARE)))
	var bred := _evolve(sorted, metric, rng)
	var out := PackedStringArray(["", "== %s ==" % metric,
		"median %s, best random %s (%sx), bred %s (%sx)" % [BigNumber.format(median),
				BigNumber.format(sorted[0][metric]), _times(sorted[0][metric], median),
				BigNumber.format(bred["value"]), _times(bred["value"], median)],
		"", "In the top %d of %d (lift = share in the top / share in all):" % [top.size(), rows.size()],
	])
	var singles := _lifts(_counts(top), _counts(rows), top.size(), rows.size())
	for feature: String in _best(singles, 15):
		out.append("  %5.1fx  %s" % [singles[feature], feature])
	out.append("Pairs at the top more than either alone (pair lift, then each alone):")
	var pairs := _lifts(_pair_counts(top, top.size()), pairs_all, top.size(), rows.size())
	var synergy := {}
	for pair: String in pairs:
		var halves := pair.split(" + ")
		synergy[pair] = pairs[pair] / maxf(singles.get(halves[0], 1.0), singles.get(halves[1], 1.0))
	for pair: String in _best(synergy, 10).filter(func(pair: String) -> bool: return synergy[pair] > 1.0):
		var halves := pair.split(" + ")
		out.append("  %5.1fx  (%.1fx, %.1fx)  %s" % [pairs[pair], singles.get(halves[0], 0.0),
				singles.get(halves[1], 0.0), pair])
	out.append("The bred build:")
	out.append_array(_described(bred["genome"]))
	return out


## Breeds builds for `metric`, starting from the survey's best `population` (`sorted`, best first). Each
## generation keeps its `ELITES` best unchanged and fills the rest with children of two tournament winners
## (`_picked`), crossed and mutated once. Returns the last generation's best: {genome, value}.
func _evolve(sorted: Array, metric: String, rng: RandomNumberGenerator) -> Dictionary:
	var genomes: Array = sorted.slice(0, population).map(func(row: Dictionary) -> Dictionary: return row["genome"])
	var scores: Array = sorted.slice(0, population).map(func(row: Dictionary) -> float: return float(row[metric]))
	for generation in generations:
		var next := genomes.slice(0, ELITES)
		var known := scores.slice(0, ELITES)
		while next.size() < population:
			var child := _mutated(_crossed(_picked(genomes, rng), _picked(genomes, rng), rng), rng)
			next.append(child)
			known.append(float(_scored(child)[metric]))
		var order := range(next.size())
		order.sort_custom(func(a: int, b: int) -> bool: return known[a] > known[b])
		genomes = order.map(func(at: int) -> Dictionary: return next[at])
		scores = order.map(func(at: int) -> float: return known[at])
		if (generation + 1) % 10 == 0 or generation == generations - 1:
			print("%s: generation %d / %d, best %s" % [metric, generation + 1, generations,
					BigNumber.format(scores[0])])
	return {"genome": genomes[0], "value": scores[0]}


## Each unique rolled once for each of `bases` and put on there in place of its slot's piece (the left ring's, for a
## ring): a list a build of id -> {item, socket, ratios: metric -> after / before}, holding only the uniques that
## end up worn (a two-hander takes an offhand off, an attribute short keeps a piece off). Not in the bred builds:
## there it measured the piece it took off, which the build was bred around.
func _singles(bases: Array, rng: RandomNumberGenerator) -> Array:
	var out := []
	for row: Dictionary in bases:
		var worn := {}
		for id: String in UniqueTable.ids():
			var socket: Equipment.Socket = Equipment.TAKES.find_key(LootTable.slot_of(UniqueTable.UNIQUES[id]["base"]))
			var item := Item.rolled_unique(id, rng, item_level)
			var ratios := _worn_with(row, {socket: item}, [id])
			if not ratios.is_empty():
				worn[id] = {"item": item, "socket": socket, "ratios": ratios}
		out.append(worn)
		if out.size() % 10 == 0 or out.size() == bases.size():
			print("swaps: build %d / %d" % [out.size(), bases.size()])
	return out


## What wearing each unique does (`singles`, over `bases`): the median, 90th percentile and best of after / before,
## over the builds it was worn in and the metric was above 0 before.
func _swap_table(singles: Array) -> PackedStringArray:
	var lines := []
	for id: String in UniqueTable.ids():
		var ratios := {}
		for metric: String in METRICS:
			ratios[metric] = []
		var worn := 0
		for alone: Dictionary in singles:
			if alone.has(id):
				worn += 1
				for metric: String in alone[id]["ratios"]:
					ratios[metric].append(alone[id]["ratios"][metric])
		var cells := PackedStringArray()
		for metric: String in METRICS:
			var list: Array = ratios[metric]
			list.sort()
			var spread := ["-", "-", "-"]
			if not list.is_empty():
				spread = [_x(list[list.size() / 2]), _x(list[list.size() * 9 / 10]), _x(list[-1])]
			cells.append("%9s %9s %9s" % spread)
		var first: Array = ratios[METRICS[0]]
		var sort_by: float = first[first.size() / 2] if not first.is_empty() else 0.0
		lines.append([sort_by, "%-24s %5d  %s" % [id, worn, "   ".join(cells)]])
	lines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var head := "   ".join(METRICS.map(func(metric: String) -> String:
			return "%9s %9s %9s" % [metric + " med", "90th", "best"]))
	return PackedStringArray(["", "== Wearing each unique in place of its slot's piece ==",
		"Damage after / before: median, 90th percentile and best over the random builds it was worn in (worn, of %d)."
				% singles.size(),
		"%-24s %5s  %s" % ["unique", "worn", head]] + lines.map(func(line: Array) -> String: return line[1]))


## Every two uniques worn together, the same rolls as alone (`singles`), in the first `pairs` of `bases`: both
## on, after / before, and the synergy, that over each alone multiplied (over 1: more together than apart). Two
## of one slot only as two rings. Returns [the report's part: the `PAIRS_SHOWN` best by each metric's synergy,
## of pairs worn together in `PAIRS_LEAST` builds or more; every pair, by the first metric's synergy, for its own
## file].
func _pair_tables(bases: Array, singles: Array) -> Array:
	var ids := UniqueTable.ids()
	var found := {}  ## "a + b" -> metric -> [[both, synergy], ...]
	var started := Time.get_ticks_msec()
	var tried := mini(pairs, bases.size())
	for at in tried:
		var alone: Dictionary = singles[at]
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var a: String = ids[i]
				var b: String = ids[j]
				if not alone.has(a) or not alone.has(b):
					continue
				var socket_b: Equipment.Socket = alone[b]["socket"]
				if alone[a]["socket"] == socket_b:
					if socket_b != Equipment.Socket.RING_LEFT:
						continue
					socket_b = Equipment.Socket.RING_RIGHT
				var both := _worn_with(bases[at], {alone[a]["socket"]: alone[a]["item"], socket_b: alone[b]["item"]},
						[a, b])
				var pair := "%s + %s" % [a, b]
				for metric: String in both:
					var apart := float(alone[a]["ratios"][metric]) * float(alone[b]["ratios"][metric])
					if apart > 0.0:
						found[pair] = found.get(pair, {})
						found[pair][metric] = found[pair].get(metric, []) + [[both[metric], both[metric] / apart]]
		print("pairs: build %d / %d, %d s" % [at + 1, tried, (Time.get_ticks_msec() - started) / 1000])
	var rows := []  ## [pair, worn, metric -> [both median, synergy median]]
	for pair: String in found:
		var medians := {}
		var worn := 0
		for metric: String in found[pair]:
			var list: Array = found[pair][metric]
			worn = maxi(worn, list.size())
			var boths := list.map(func(got: Array) -> float: return got[0])
			var synergies := list.map(func(got: Array) -> float: return got[1])
			boths.sort()
			synergies.sort()
			medians[metric] = [boths[boths.size() / 2], synergies[synergies.size() / 2]]
		rows.append([pair, worn, medians])
	var head := "%-48s %5s  %s" % ["pair", "worn", "   ".join(METRICS.map(func(metric: String) -> String:
			return "%10s %9s" % [metric + " both", "synergy"]))]
	var line := func(row: Array) -> String:
		return "%-48s %5d  %s" % [row[0], row[1], "   ".join(METRICS.map(func(metric: String) -> String:
				var got: Array = row[2].get(metric, [])
				return "%10s %9s" % ([_x(got[0]), _x(got[1])] if not got.is_empty() else ["-", "-"])))]
	var report := PackedStringArray(["", "== Wearing two uniques together ==",
		"Medians over the first %d random builds, where both were worn (worn): damage after / before with both on,"
				% tried,
		"and synergy = that / (each alone, multiplied). Over x1.00 they do more together than apart."])
	for metric: String in METRICS:
		var ranked := rows.filter(func(row: Array) -> bool:
				return row[2].has(metric) and row[1] >= PAIRS_LEAST)
		ranked.sort_custom(func(x: Array, y: Array) -> bool: return x[2][metric][1] > y[2][metric][1])
		report.append_array(["", "Best %d by %s synergy, worn together in %d builds or more:"
				% [PAIRS_SHOWN, metric, PAIRS_LEAST], head])
		report.append_array(ranked.slice(0, PAIRS_SHOWN).map(line))
	rows.sort_custom(func(x: Array, y: Array) -> bool:
		return x[2].get(METRICS[0], [0.0, 0.0])[1] > y[2].get(METRICS[0], [0.0, 0.0])[1])
	return [report, PackedStringArray([report[1], report[2], report[3], head]) + PackedStringArray(rows.map(line))]


## `row`'s build with `pieces` (socket -> Item) put on: metric -> after / before (`row`: its scores), for each
## metric above 0 before; or nothing where one of `ids` does not end up worn.
func _worn_with(row: Dictionary, pieces: Dictionary, ids: Array) -> Dictionary:
	var genome: Dictionary = row["genome"]
	var trial := genome.duplicate()
	trial["gear"] = (genome["gear"] as Dictionary).duplicate()
	trial["gear"].merge(pieces, true)
	var after := _scored(trial)
	if ids.any(func(id: String) -> bool: return not ("unique " + id) in after["features"]):
		return {}
	var out := {}
	for metric: String in METRICS:
		if float(row[metric]) > 0.0:
			out[metric] = float(after[metric]) / float(row[metric])
	return out


## A multiplier as the table writes it: two decimals, `BigNumber` past 100.
func _x(value: float) -> String:
	if value < 0.01:
		return "x<0.01"
	return "x%.2f" % value if value < 100.0 else "x" + BigNumber.format(value)


## A tournament: the best of `TOURNAMENT` drawn from `ranked` (best first). Only the order counts, so a build a
## thousand times the median does not take every ticket, as it would on a wheel weighted by score.
func _picked(ranked: Array, rng: RandomNumberGenerator) -> Dictionary:
	var best := ranked.size() - 1
	for draw in TOURNAMENT:
		best = mini(best, rng.randi_range(0, ranked.size() - 1))
	return ranked[best]


## Feature -> how many of `rows` have it.
func _counts(rows: Array) -> Dictionary:
	var out := {}
	for row: Dictionary in rows:
		for feature: String in row["features"]:
			out[feature] = int(out.get(feature, 0)) + 1
	return out


## "a + b" -> how many of `rows` have both. ponytail: every pair of every build, O(features^2) a build; fine to
## a few thousand builds, sample the pairs if it drags.
func _pair_counts(rows: Array, _size: int) -> Dictionary:
	var out := {}
	for row: Dictionary in rows:
		var features: PackedStringArray = row["features"]
		for i in features.size():
			for j in range(i + 1, features.size()):
				var pair := features[i] + " + " + features[j]
				out[pair] = int(out.get(pair, 0)) + 1
	return out


## Feature -> (share in the top) / (share in all), for features in at least 1% of all and 3 of the top.
func _lifts(top: Dictionary, all: Dictionary, top_size: int, all_size: int) -> Dictionary:
	var out := {}
	for feature: String in top:
		var everywhere := int(all.get(feature, 0))
		if int(top[feature]) >= 3 and everywhere >= maxi(3, all_size / 100):
			out[feature] = (float(top[feature]) / top_size) / (float(everywhere) / all_size)
	return out


func _best(scores: Dictionary, count: int) -> Array:
	var keys := scores.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return scores[a] > scores[b])
	return keys.slice(0, count)


func _times(value: float, median: float) -> String:
	return "%.1f" % (value / median) if median > 0.0 else "inf"


## The build written out: both metrics, each worn piece and its lines, the root's points and each node.
func _described(genome: Dictionary) -> PackedStringArray:
	var row := _scored(genome)
	var out := PackedStringArray(["  " + ", ".join(METRICS.map(func(metric: String) -> String:
			return "%s %s" % [metric, BigNumber.format(row[metric])]))])
	var hero := _hero(genome)
	for socket: Equipment.Socket in Equipment.sockets():
		var piece: Item = hero.equipment.worn.get(socket)
		if piece != null:
			out.append("  %s: %s (%s)  %s" % [Equipment.LABELS[socket], piece.display_name(), piece.rarity_name(),
					"; ".join(piece.mods.map(ModifierTable.line))])
	out.append("  Root: %d points" % hero.skills.rank_of(""))
	var paths := hero.skills.stones.keys()
	paths.sort()
	for path: String in paths:
		var node: Item = hero.skills.stones[path]
		out.append("  %s %s, tier %d, %d/%d points  %s" % [path, node.display_name(), node.stone_tier,
				hero.skills.rank_of(path), SkillTree.most_ranks(node, hero.node_points()),
				"; ".join(node.mods.map(ModifierTable.line))])
	return out


## Adds `rows` to the store at `path`, the header first in a new one. A store begun before the idle-and-click cut
## (2026-12-09) keeps its header, gold, experience and finds among it, and a new row leaves those empty, so its
## old rows still count. Lines are joined, never ended, as the first runs wrote them, so an append starts with the
## newline.
func _append(path: String, rows: Array[Dictionary]) -> void:
	var fresh := not FileAccess.file_exists(path)
	var columns: Array = METRICS + ["features"]
	if not fresh:
		columns = Array(FileAccess.open(path, FileAccess.READ).get_line().strip_edges().split(","))
	var lines := PackedStringArray([",".join(columns)] if fresh else [""])
	for row: Dictionary in rows:
		lines.append(",".join(columns.map(func(column: String) -> String:
				return ";".join(row["features"]) if column == "features" else str(row.get(column, "")))))
	var file := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("\n".join(lines))


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
