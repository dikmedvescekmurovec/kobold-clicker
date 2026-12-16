extends "res://tools/build_search.gd"
## The bench (the user's ask, 2026-12-14): builds bred once at the game's breakpoints and kept, so each round of
## balancing the nodes' numbers (`ModifierTable.NODES`) is judged on the same builds without breeding again. Run
## through `tools/build_bench.py`, which splits the work over the cores and writes the report; the why is
## DESIGN.md, "build_bench".
##
## `--make=<n> --point=<i> --seed=<s>` breeds n builds for `POINTS[i]`, one JSON a line, into
## bench/<point>/<seed>.jsonl. `--evaluate=<file>` scores such a file at today's numbers and writes what every
## node line is worth in each of its builds to bench/eval/.

## The breakpoints, the user's (2026-12-14), and the uniques' rank at each.
const POINTS := [
	{"level": 40, "depth": 24, "rank": 1},
	{"level": 100, "depth": 60, "rank": 2},
	{"level": 180, "depth": 100, "rank": 3},
	{"level": 250, "depth": 140, "rank": 4},
]
const BENCH := OUT + "bench/"
## A build's own breeding: the random builds it starts from, how many of the best go on, and the generations it
## stops after, taken in turn, so the bench holds middling builds as well as strong ones.
const START := 100
const POPULATION := 40
const STOPS := [10, 30, 60]
## The share of the uniques (3/4, the user's, 2026-12-15; a half until then) and of the weapon kinds a build may be
## bred from, drawn anew for each: without it every bred build wears the same few.
const UNIQUE_CHOICE := 0.75
const CHOICE := 0.5
## A connector no node has, so the probe (`_line_worths`) never lands on a placed node.
const PROBE_SLOT := 9


func _run() -> void:
	var given := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not parts[0] in ["make", "point", "seed", "evaluate"]:
			printerr("Not a flag: %s (run tools/build_bench.py)" % argument)
			quit(1)
			return
		given[parts[0]] = parts[1]
	if given.has("evaluate"):
		_evaluate(given["evaluate"])
	elif given.has_all(["make", "point", "seed"]):
		_make(int(given["make"]), POINTS[int(given["point"])], int(given["seed"]))
	else:
		printerr("Needs --make=, --point= and --seed=, or --evaluate= (run tools/build_bench.py)")
		quit(1)
		return
	quit()


static func point_name(point: Dictionary) -> String:
	return "L%d_D%d_R%d" % [point["level"], point["depth"], point["rank"]]


func _stand_at(point: Dictionary) -> void:
	level = int(point["level"])
	depth = int(point["depth"])
	rank = int(point["rank"])
	_stand()


func _make(count: int, point: Dictionary, from_seed: int) -> void:
	var folder := BENCH + point_name(point) + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var file := FileAccess.open(folder + "%d.jsonl" % from_seed, FileAccess.WRITE)
	var lands := _lands()
	population = POPULATION
	for at in count:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([from_seed, at])
		_stand_at(point)
		env = lands[rng.randi_range(0, lands.size() - 1)]
		_narrow(rng)
		generations = STOPS[at % STOPS.size()]
		var rows := []
		for i in START:
			var genome := _random_build(rng)
			rows.append({"genome": genome, "swing": _scored(genome)["swing"]})
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["swing"] > b["swing"])
		var bred := _evolve(rows, "swing", rng)
		file.store_line(JSON.stringify(_kept(bred["genome"], bred["value"])))
		file.flush()
		print("made %d / %d" % [at + 1, count])


## Leaves this build's breeding `UNIQUE_CHOICE` of the uniques and `CHOICE` of the weapon kinds, one kind at the least.
func _narrow(rng: RandomNumberGenerator) -> void:
	for slot: String in _uniques:
		_uniques[slot] = _uniques[slot].filter(func(_id: String) -> bool: return rng.randf() < UNIQUE_CHOICE)
	var arms: Array = _kinds["weapon"]
	var sure: String = arms[rng.randi_range(0, arms.size() - 1)]
	_kinds["weapon"] = arms.filter(func(kind: String) -> bool: return kind == sure or rng.randf() < CHOICE)


## A build as it is kept. A node's line keeps how far up its band it rolled (`"place"`, 0 to 1), not only its
## number, so moving the band in `NODES` moves the build with it. Gear keeps its numbers.
func _kept(genome: Dictionary, score: float) -> Dictionary:
	var gear := {}
	for socket: Equipment.Socket in genome["gear"]:
		gear[Equipment.NAMES[socket]] = (genome["gear"][socket] as Item).to_dict()
	var tree := {}
	for path: String in genome["tree"]:
		var node: Item = genome["tree"][path]
		tree[path] = node.to_dict()
		for i in node.mods.size():
			var band := ModifierTable.band_for(node.mods[i]["id"], node.tier_of(node.mods[i]), true)
			var span := float(band[1] - band[0])
			tree[path]["mods"][i]["place"] = (node.mods[i]["value"] - band[0]) / span if span > 0.0 else 1.0
	return {"env": env, "generations": generations, "swing": score, "gear": gear, "tree": tree,
			"ranks": genome["ranks"]}


## The build back, its nodes' numbers read off today's bands; {} where this build of the game has not got
## something it wears or holds, which `lost` then names.
func _genome_of(kept: Dictionary, lost: Array) -> Dictionary:
	var gear := {}
	for name: String in kept["gear"]:
		gear[Equipment.NAMES.find_key(name)] = Item.from_dict(kept["gear"][name], lost)
	var tree := {}
	for path: String in kept["tree"]:
		var saved: Dictionary = kept["tree"][path]
		var node := Item.from_dict(saved, lost)
		if not lost.is_empty():
			return {}
		for i in node.mods.size():
			var mod := node.mods[i]
			# The tier it rolled, not the one `from_dict` fits an old number to once a band has moved.
			mod.erase("under")
			if saved["mods"][i].has("under"):
				mod["under"] = int(saved["mods"][i]["under"])
			var band := ModifierTable.band_for(mod["id"], node.tier_of(mod), true)
			mod["value"] = roundi(lerpf(band[0], band[1], saved["mods"][i]["place"]))
		tree[path] = node
	var ranks := {}
	for path: String in kept["ranks"]:
		ranks[path] = int(kept["ranks"][path])
	return {"gear": gear, "tree": tree, "ranks": ranks} if lost.is_empty() else {}


func _evaluate(path: String) -> void:
	var folder := path.get_base_dir().get_file()
	var found := POINTS.filter(func(point: Dictionary) -> bool: return point_name(point) == folder)
	if found.is_empty() or not FileAccess.file_exists(path):
		printerr("No breakpoint's builds: %s" % path)
		quit(1)
		return
	_stand_at(found[0])
	var builds_out := []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var kept: Dictionary = JSON.parse_string(line)
		env = kept["env"]
		var lost := []
		var genome := _genome_of(kept, lost)
		if genome.is_empty():
			printerr("Left out a build that holds %s" % ", ".join(lost))
			continue
		var row := _scored(genome)
		builds_out.append({"swing": row["swing"], "made": kept["swing"], "generations": kept["generations"],
				"features": row["features"], "worth": _line_worths(genome)})
	var lines := {}
	for base: String in SkillTree.BASES:
		for id in SkillTree.lines_for(base, item_level):
			lines[id] = {"says": ModifierTable.band_line(id, item_level, true), "roll": _mean_roll(id)}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BENCH + "eval/"))
	_write(BENCH + "eval/%s_%s.json" % [folder, path.get_file().get_basename()],
			JSON.stringify({"point": folder, "lines": lines, "builds": builds_out}))


## What each node line is worth in this build: damage with one more node carrying it alone, over damage with that
## node bare. The probe is the deepest tier the land gives, as full as its tier alone takes, and beside the build's
## fullest node of its own base (so a sibling line has one sibling); it costs no point, and stands on both sides of
## the ratio, so every line of every base is asked the same thing. Left out: the ranks line and the tier-deeper
## one, which are worth the points and the places they open, not damage.
func _line_worths(genome: Dictionary) -> Dictionary:
	var hero := _hero(genome)
	var skills := hero.skills
	var held := skills.ranks.keys().filter(func(path: String) -> bool: return not path.is_empty())
	held.sort_custom(func(a: String, b: String) -> bool:
		return skills.rank_of(a) > skills.rank_of(b) or (skills.rank_of(a) == skills.rank_of(b) and a < b))
	var out := {}
	for base: String in SkillTree.BASES:
		var own := held.filter(func(path: String) -> bool: return (skills.stones[path] as Item).type == base)
		var beside: String = own[0] if not own.is_empty() else "" if held.is_empty() else held[0]
		var at := SkillTree.child_of(SkillTree.parent_of(beside), PROBE_SLOT)
		var probe := Item.new()
		probe.type = base
		probe.level = item_level
		probe.stone_tier = SkillTree.deepest(item_level)
		probe.stats = Item.scaled_stats(base, item_level)
		skills.stones[at] = probe
		skills.ranks[at] = SkillTree.base_ranks(probe)
		var bare := _swing(hero)
		for id in SkillTree.lines_for(base, item_level):
			if bare <= 0.0 or ModifierTable.MODS[id]["stat"] in [SkillTree.RANKS_STAT, SkillTree.DEEPER_STAT]:
				continue
			probe.mods.assign([{"id": id, "value": _mean_roll(id)}])
			# A line on all three bases is asked on each, and its middle answer kept.
			out[id] = out.get(id, []) + [_swing(hero) / bare]
		skills.stones.erase(at)
		skills.ranks.erase(at)
	for id: String in out:
		out[id].sort()
		out[id] = out[id][out[id].size() / 2]
	return out


## What a line rolls on average on a node of this land, in its written unit: each tier's middle, at the odds
## `roll_under` draws it.
func _mean_roll(id: String) -> float:
	var sum := 0.0
	var weights := 0.0
	var tiers := ModifierTable.tiers_at(id, item_level, true)
	for under in (tiers if ModifierTable.tiered(id, true) else 1):
		var band := ModifierTable.band_for(id, tiers - under, true)
		var weight := pow(ModifierTable.TIER_FALLOFF, under)
		sum += weight * (band[0] + band[1]) / 2.0
		weights += weight
	return sum / weights / ModifierTable.unit_of(id, true)
