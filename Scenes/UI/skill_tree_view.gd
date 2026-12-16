class_name SkillTreeView
extends VBoxContainer
## The skill tree as a list (the user's, 2026-12-10; the mock is `tools/qa/skill_list_m3.png`): a wood shelf a
## node, in the order a walk down the tree meets them, each stepped in a little past the one it hangs off. On a
## shelf, the node's stone with its points on a badge at its foot (the player's level badge), its lines beside it,
## and on the black screen alone, on its right, the grip that lifts it. A slot nothing stands in shows while a node
## is held, and always on the black screen, as a socket among the shelves (`fill`'s `fits`). Nothing in it takes
## the mouse, for the bag's reason: this Control hears every press and works out the shelf (`slot_pressed`, `grip_tapped`, `lift_asked`).

## A press on a shelf or a socket, by path (`SkillTree`), off its grip.
signal slot_pressed(path: String)
## A press on a node's grip let go where it went down: the bag picks the node up, for a tap to put down.
signal grip_tapped(path: String)
## A press on a node's grip travelled: the bag lifts the node onto the cursor.
signal lift_asked(path: String)
## A press held on a shelf has let go after spending at least once (`repeating`).
signal hold_ended

## How far in each step down the tree stands: `INDENT` until the deepest node's would pass `INDENT_ROOM`, then that
## room shared out, or a deep shelf has no width left for its words (`_step`; the user's, 2026-12-14).
const INDENT := 10
const INDENT_LEAST := 4
const INDENT_ROOM := 40
## The air between two shelves, and a shelf at its shortest.
const GAP := 3
## The elbow from a row's parent to it (`_draw`).
const LINK := Palette.INK
const LINK_WIDE := 2
const SHELF_LEAST := 46
## Where the stone stands on its shelf (the wood's own margins round it), and where the lines start.
const STONE_AT := Vector2i(5, 3)
const LINES_AT := 46
const WOOD_RIGHT := 3
## The grip: how wide its column answers a press, and its dots (`#`), in `GRIP_INK`.
const GRIP_ZONE := 12
const GRIP := ["#.#", "...", "#.#", "...", "#.#", "...", "#.#"]
const GRIP_INK := Palette.TEXT
const BADGE := preload("res://Assets/UI/ui_char_badge.png")
const BADGE_TALL := 14
## A free slot's socket: sunk into the panel, a dashed bone line inside its edge.
const SOCKET_TALL := 40
const SOCKET_FILL := Palette.TEXT_SOFT
const SOCKET_DASH := Palette.BONE
## The frame over a shelf's own edge, where what is held would replace it or it is the node carried: `RING_WIDE`
## of gold over an ink line inside it, solid, the mock's one-pixel dashes having been too faint (the user's,
## 2026-12-10); outside it, on the cream, gold was not seen.
const RING := Palette.GOLD
const RING_WIDE := 2
## An inert node's badge (the user's, 2026-11-05).
const INERT_MARK := "-"
## A press held still on a shelf presses again and again (the user's ask, 2026-10-09): the first after
## `HOLD_DELAY` seconds, each after that `HOLD_SPEEDUP` of the wait before, down to `HOLD_FASTEST`.
const HOLD_DELAY := 0.4
const HOLD_SPEEDUP := 0.85
const HOLD_FASTEST := 0.03
## The light behind a node's card as a point goes in (`glow_of`, `ItemCard.flash`): on the cream, so darker than
## the shelves' (the user's, 2026-10-10).
const GLOWS := {"strength": Palette.BRICK_LT, "dexterity": Palette.LEAF_LT, "intelligence": Palette.ICE}
const ROOT_GLOW := Color("858585")
## The light round a shelf a point can go into: its base's brightest (the mock of 2026-12-10).
const LIGHTS := {"strength": Palette.BRICK_LT, "dexterity": Palette.LEAF_LT, "intelligence": Color("0cf1ff")}
const ROOT_LIGHT := Color("c7cfdd")
## That light is a held orb's over the card it could go into (`ItemCard.lights`; the user's, 2026-12-11): the
## orb's shine at rest, reaching as far.
const GLOW_REACH := ItemCard.SHINE_REACH
## The root's light while `teaching`: further, and breathing but at `Anim.NONE`.
const TEACH_REACH := GLOW_REACH * 1.5
const TEACH_PULSE := 0.7
## How far past a shelf's edges its light reaches as a point goes in (`shine`), in its pixels, and how strong,
## of an orb's 0 to 1: past the card's `POINT_POWER`, so the shelf's own light reads (the user's, 2026-12-11).
const SHINE_REACH := 32.0
const SHINE_POWER := 0.5
## A drag held this near the scroll's top or foot scrolls the list, `EDGE_SPEED` of its pixels a second.
const EDGE_SCROLL := 24.0
const EDGE_SPEED := 240.0
const GREY := preload("res://Scenes/UI/grey.gdshader")

## Path -> the stone's square on its shelf (the root's too), or a free slot's socket: what the card reads and a
## first step lights.
var squares := {}
## Path -> the shelf, or a free slot's socket: what a press or a drop lands on.
var shelves := {}
## Whether the root's light is the tutorial's, until the player's first point ever is spent
## (`Inventory.FIRST_POINT`). Set before `fill`.
var teaching := false
## The black screen's: an inert node is about to wake there, and is drawn as any other, and a placed node wears
## its grip there alone (the user's, 2026-12-14). Set before `fill`.
var black := false
## Every free slot stands, held node or not, as on the black screen (`Settings.tree_slots`). Set before `fill`.
var all_slots := false
## Every row flush left, no indents and no elbows (`Settings.tree_flat`; the user's ask, 2026-12-11). Set before `fill`.
var flat := false
## The placed node picked up by its grip, or "": ringed, as the mock drew it. Set before `fill`.
var carried := ""
## Whether the press held down has pressed already, so letting go presses nothing more.
var repeating := false
## The paths something can go into: lit where a point can, or ringed where what is held fits.
var _rings: Array[String] = []
var _skills: Skills
var _ranked := true
var _fits := Callable()
var _points := 0
## Attribute -> points more each node of that base takes (`Inventory.node_points`).
var _more := {}
## Path -> its light (Polygon2D), its badge's number (Label) and its lines (VBoxContainer).
var _lights := {}
var _badges := {}
var _words := {}
## What the rows were built for: the root's slots, each stone's look (`_look`), the free slots, `carried` (`fill`).
var _shape := []
## A placed node's row by its look (`_look`), kept from the last build for the next: {row, shelf, square, badge,
## words, light}. A build makes only the rows whose node is new or changed (2026-12-16: a node lifted or placed built
## all sixty shelves of a grown tree again, a second on a phone).
var _kept := {}
## The indent a step down the tree, as the rows were built (`_step_for`).
var _step := INDENT
## A press: where it went down, how far it has moved, and the grip it went down on (a path, or null).
var _press_at := Vector2.INF
var _dragged := 0.0
var _grip: Variant = null
## Seconds until a held press presses again, INF while none is held, and the wait it was last given.
var _hold_left := INF
var _hold_every := HOLD_DELAY
## The shelf a press asked about (`tell`) and the words `_get_tooltip` says for it until the mouse leaves it.
var _told := ""
var _told_words := ""
static var _grip_art: ImageTexture
static var _grey: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", GAP)
	mouse_exited.connect(_forget_told)
	sort_children.connect(queue_redraw)


## An elbow from each row's parent to it, node or free slot alike (the user's sketch, 2026-12-11): down the
## parent's indent from its foot, then across into the row's middle. Under the rows, in the air the indents leave.
func _draw() -> void:
	if flat:
		return
	for path: String in shelves:
		if path.is_empty():
			continue
		var parent: Control = shelves.get(SkillTree.parent_of(path))
		if parent == null:
			continue
		var from := _rect_of(parent)
		var to := _rect_of(shelves[path])
		# Whole pixels, the step being odd at some depths.
		var x := from.position.x + floorf((_step - LINK_WIDE) / 2.0)
		var mid := to.get_center().y
		draw_rect(Rect2(x, from.end.y, LINK_WIDE, mid - from.end.y + LINK_WIDE / 2.0), LINK)
		draw_rect(Rect2(x, mid - LINK_WIDE / 2.0, to.position.x - x, LINK_WIDE), LINK)


## Draws `skills`' tree: `ranked` for spending `points` (a light where one can go), else for placing. While a node
## is held, `fits` is `func(path) -> bool`, where it may go: the free slots it fits stand as sockets, and the
## shelves it would replace are ringed. `more` is `SkillTree.most_ranks`'.
func fill(skills: Skills, ranked := true, fits := Callable(), points := 0, more := {}) -> void:
	_skills = skills
	_ranked = ranked
	_fits = fits
	_points = points
	_more = more
	# On the black screen every free slot stands, held node or not (the user's, 2026-12-10), those a node held
	# cannot go into dimmed; elsewhere only those it can go into.
	var free: Array[String] = []
	var fitting: Array[String] = []
	if fits.is_valid():
		fitting.assign(_empty(skills.stones).filter(func(path: String) -> bool: return fits.call(path)))
	if black or all_slots:
		free.assign(_empty(skills.stones))
	else:
		free = fitting
	# Built only when the rows change; a point spent only re-dresses them, or a held press crawls.
	var looks := {}
	for path: String in skills.stones:
		looks[path] = _look(skills.stones[path])
	var shape := [SkillTree.root_slots, looks, free, carried, flat, Settings.item_details]
	if shape != _shape:
		_shape = shape
		_build(free)
	_rings = fitting.duplicate()
	for path: String in shelves:
		if path in free:
			shelves[path].modulate = OrbSlot.DIM if fits.is_valid() and path not in fitting else Color.WHITE
		else:
			_dress(path)


## Every slot nothing stands in, under the root or a placed node.
static func _empty(stones: Dictionary) -> Array:
	var out := []
	for parent: String in [""] + stones.keys():
		for i in SkillTree.connectors_of(parent, stones):
			var child := SkillTree.child_of(parent, i)
			if not stones.has(child):
				out.append(child)
	return out


## The rows in the list's order: the root, then each node followed by all that hangs off it, a free slot
## (`free`) where it stands.
func _rows(path: String, free: Array[String], out: Array[String]) -> Array[String]:
	out.append(path)
	for i in SkillTree.connectors_of(path, _skills.stones):
		var child := SkillTree.child_of(path, i)
		if _skills.stones.has(child):
			_rows(child, free, out)
		elif child in free:
			out.append(child)
	return out


func _build(free: Array[String]) -> void:
	var old := _kept
	_kept = {}
	squares = {}
	shelves = {}
	_lights = {}
	_badges = {}
	_words = {}
	_step = _step_for(_skills.stones)
	var order: Array[Control] = []
	for path: String in _rows("", free, []):
		var indent := 0 if flat else SkillTree.depth_of(path) * _step
		if path in free:
			var socket := _socket()
			order.append(_row(socket, indent))
			shelves[path] = socket
			squares[path] = socket
			continue
		var look: Variant = _look(_skills.stones.get(path))
		var made: Dictionary = old.get(look, {})
		old.erase(look)
		if made.is_empty():
			var shelf := _shelf(path)
			made = {"row": _row(shelf, indent), "shelf": shelf, "square": squares[path], "badge": _badges[path],
					"words": _words[path]}
			add_child(made.row)
			made.light = _light(shelf)
		else:
			((made.row as Control).get_child(0) as Control).custom_minimum_size.x = indent
		_kept[look] = made
		order.append(made.row)
		shelves[path] = made.shelf
		squares[path] = made.square
		_badges[path] = made.badge
		_words[path] = made.words
		_lights[path] = made.light
	# What stands on is moved into place, never taken out and put back: entering the tree again runs the theme down
	# every shelf, half the cost of building it.
	var keep := {}
	for row in order:
		keep[row] = true
	for light: Polygon2D in _lights.values():
		keep[light] = true
	UITheme.clear(self, keep)
	for i in order.size():
		if order[i].get_parent() == null:
			add_child(order[i])
		move_child(order[i], i)
	# After every row, so each light draws over the shelves round it.
	for light: Polygon2D in _lights.values():
		if light.get_parent() == null:
			add_child(light)
		else:
			move_child(light, -1)


## One row of the list: `shelf` `indent` in, air before the scroll's bar.
func _row(shelf: Control, indent: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	row.add_child(_air(indent))
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(shelf)
	row.add_child(_air(GAP))
	return row


## What a placed node's shelf shows of it, as a key: the stone, and what an orb can change of its lines, its square
## and its name. The root's is "root"; its lines are written at every dress.
static func _look(stone: Item) -> Variant:
	if stone == null:
		return "root"
	return [stone, stone.mods.hash(), stone.stats.hash(), stone.rarity, stone.plus, stone.nickname, stone.level,
			stone.stone_tier, stone.connectors]


## The indent a tree of `stones` stands at. The stones' depth, never a free slot's: lifting a node shows the slots,
## and must not shift the rows.
static func _step_for(stones: Dictionary) -> int:
	var deepest := 1
	for path: String in stones:
		deepest = maxi(deepest, SkillTree.depth_of(path))
	return clampi(INDENT_ROOM / deepest, INDENT_LEAST, INDENT)


static func _air(wide: float) -> Control:
	var air := Control.new()
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.custom_minimum_size.x = wide
	return air


## A placed node's shelf (or the root's): the stone over its light, the badge at its foot, the lines, and on the
## black screen the grip.
func _shelf(path: String) -> PanelContainer:
	var stone: Item = _skills.stones.get(path)
	var shelf := PanelContainer.new()
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.custom_minimum_size.y = SHELF_LEAST
	shelf.add_theme_stylebox_override("panel", _wood())
	shelf.draw.connect(_ring.bind(shelf))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 0)
	shelf.add_child(line)
	var holder := _air(LINES_AT - STONE_AT.x)
	# The shelf's least height, so the badge stays at the stone's foot however tall the lines make the shelf.
	holder.custom_minimum_size.y = SHELF_LEAST - 2 * STONE_AT.y
	holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(holder)
	var mark: Texture2D = SkillTree.icon("root") if stone == null else stone.icon()
	# The root has no card (the user's, 2026-12-11): its shelf already writes what its points add up to.
	var square := ItemSlot.bare(stone, mark)
	holder.add_child(square)
	squares[path] = square
	holder.add_child(_badge(path))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	_words[path] = words
	_write(path)
	if stone != null and black:
		line.add_child(_grip_mark())
	return shelf


## The wood under a shelf, its margins round the stone (`STONE_AT`).
static func _wood() -> StyleBox:
	var box := UITheme.theme().get_stylebox("panel", "WoodPanel").duplicate() as StyleBox
	box.content_margin_left = STONE_AT.x
	box.content_margin_top = STONE_AT.y
	box.content_margin_bottom = STONE_AT.y
	box.content_margin_right = WOOD_RIGHT
	return box


## The light round `shelf`, hidden until `_dress` says a point can go in: the orb's shine a card wears while the
## orb in hand could go into it (`ItemCard.lights`), round the whole shelf (the user's, 2026-12-11). A child of the
## list added after the rows and hollow over the shelf, as `shine`'s, since behind it the next shelf would cover
## its lower half; kept on the shelf as the rows lay out or the list scrolls.
func _light(shelf: Control) -> Polygon2D:
	var glow := ShaderMaterial.new()
	glow.shader = ItemCard.ORB_SHINE
	glow.set_shader_parameter("hollow", true)
	glow.set_shader_parameter("life", ItemCard.HOVER_LIFE)
	glow.set_shader_parameter("reach", GLOW_REACH)
	var light := Polygon2D.new()
	light.material = glow
	light.hide()
	var fit := func() -> void:
		if not is_instance_valid(shelf) or not shelf.is_inside_tree():
			return
		var reach := float(glow.get_shader_parameter("reach"))
		var box := Rect2(Vector2.ZERO, shelf.size).grow(reach)
		light.position = _rect_of(shelf).position
		light.polygon = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
				Vector2(box.position.x, box.end.y)])
		glow.set_shader_parameter("card", shelf.size)
	light.set_meta("fit", fit)
	shelf.item_rect_changed.connect(fit)
	shelf.get_parent().item_rect_changed.connect(fit)
	return light


## The player's level badge under the stone, widened to its number, centred on the stone and standing on the
## shelf's foot.
func _badge(path: String) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxTexture.new()
	box.texture = BADGE
	box.set_texture_margin_all(2)
	box.content_margin_left = 3
	box.content_margin_right = 3
	badge.add_theme_stylebox_override("panel", box)
	badge.custom_minimum_size = Vector2(BADGE.get_width(), BADGE_TALL)
	var count := UITheme.label("", Palette.GOLD, true)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(count)
	_badges[path] = count
	# A zero rect grown to the badge's least size, both ways about the stone's middle and up off the foot.
	badge.anchor_top = 1.0
	badge.anchor_bottom = 1.0
	badge.offset_left = ItemSlot.ICON / 2.0
	badge.offset_right = ItemSlot.ICON / 2.0
	badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return badge


## The lines on the shelf at `path`: a capstone's effect, the node's stats and its lines; the root's what its
## points add up to. The detailed lines (`Settings.item_details`) only on the black screen (the user's, 2026-12-11).
func _write(path: String) -> void:
	var words: VBoxContainer = _words[path]
	UITheme.clear(words)
	var lines := PackedStringArray()
	var stone: Item = _skills.stones.get(path)
	if stone == null:
		var counted := _skills.root_points()
		lines = ["+%d Damage" % roundi(SkillTree.ROOT_DAMAGE * counted),
				"+%d%% increased Damage" % roundi(SkillTree.ROOT_PERCENT * counted)]
	else:
		if not stone.effect_text().is_empty():
			lines.append(stone.effect_text())
		lines.append_array(stone.stat_lines())
		lines.append_array(stone.mod_lines(Settings.item_details and black))
	for text: String in lines:
		var label := UITheme.label(text, Palette.BONE, true)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(label)


## The grip's dots, standing in its column on the shelf's right.
static func _grip_mark() -> TextureRect:
	if _grip_art == null:
		var image := Image.create(GRIP[0].length(), GRIP.size(), false, Image.FORMAT_RGBA8)
		for y in GRIP.size():
			for x in GRIP[y].length():
				if GRIP[y][x] == "#":
					image.set_pixel(x, y, GRIP_INK)
		_grip_art = ImageTexture.create_from_image(image)
	var grip := TextureRect.new()
	grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grip.texture = _grip_art
	grip.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	grip.custom_minimum_size.x = GRIP_ZONE
	return grip


## A free slot: a sunk socket with a dashed line inside its edge.
func _socket() -> Control:
	var socket := Control.new()
	socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	socket.custom_minimum_size.y = SOCKET_TALL
	socket.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, socket.size)
		socket.draw_rect(box, SOCKET_FILL)
		socket.draw_rect(box.grow(-0.5), Palette.INK, false, 1.0)
		_dashes(socket, box.grow(-3), SOCKET_DASH))
	return socket


## A shelf's look for what a press on it does now, and into `_rings` where something can go: lit where a point
## can, ringed where what is held would replace it, grey and `INERT_MARK` while inert but on the black screen.
func _dress(path: String) -> void:
	var shelf: Control = shelves[path]
	var stone: Item = _skills.stones.get(path)
	var asleep := stone != null and stone.inert and not black
	_greyed(shelf, asleep)
	# One question for both: `why_not` asks ABOVE before the points, so the free points never hide it.
	var why := SkillTree.why_not(path, _skills.stones, _skills.ranks, _points, _more) if _ranked and not asleep else "-"
	var lit := why.is_empty()
	# Dimmed while a node above it is short of full, so no point can go in yet (the user's, 2026-12-10).
	var waiting := why == SkillTree.ABOVE
	shelf.modulate = OrbSlot.DIM if waiting else Color.WHITE
	var ringed := _fits.is_valid() and not path.is_empty() and bool(_fits.call(path))
	if lit or ringed:
		_rings.append(path)
	shelf.set_meta("ringed", ringed or not carried.is_empty() and path == carried)
	shelf.queue_redraw()
	var light: Polygon2D = _lights[path]
	light.visible = lit
	if lit:
		var teach := teaching and path.is_empty()
		var glow := light.material as ShaderMaterial
		glow.set_shader_parameter("colour", ROOT_LIGHT if stone == null else LIGHTS[SkillTree.base_of(stone)])
		glow.set_shader_parameter("reach", TEACH_REACH if teach else GLOW_REACH)
		glow.set_shader_parameter("pulse", TEACH_PULSE if teach and Settings.animations != Settings.Anim.NONE else 0.0)
		(light.get_meta("fit") as Callable).call()
	var rank := _skills.rank_of(path)
	(_badges[path] as Label).text = INERT_MARK if asleep else str(rank) if stone == null \
			else "%d/%d" % [rank, SkillTree.most_ranks(stone, _more)]
	if stone == null:
		_write(path)
	# A press here is a point, read on the card it is under; an inert node's is `tell`'s tooltip, which would
	# stand where the card does, so that card goes.
	var square: Control = squares[path]
	if _ranked and not asleep:
		square.set_meta(ItemCard.STAYS, true)
	elif square.has_meta(ItemCard.STAYS):
		square.remove_meta(ItemCard.STAYS)


## Drains the whole shelf of its colour, the wood and the words with the stone (`GREY`), or gives it back.
static func _greyed(shelf: Control, on: bool) -> void:
	if _grey == null:
		_grey = ShaderMaterial.new()
		_grey.shader = GREY
	shelf.material = _grey if on else null
	for child: Node in shelf.find_children("*", "CanvasItem", true, false):
		(child as CanvasItem).use_parent_material = on


func _ring(shelf: Control) -> void:
	if shelf.get_meta("ringed", false):
		var box := Rect2(Vector2.ZERO, shelf.size)
		shelf.draw_rect(box.grow(-RING_WIDE / 2.0), RING, false, RING_WIDE)
		shelf.draw_rect(box.grow(-RING_WIDE - 0.5), Palette.INK, false, 1.0)


## A dashed line round `box`, a pixel thick: three on and two off, as the mock drew it.
static func _dashes(on: CanvasItem, box: Rect2, colour: Color) -> void:
	var low := Vector2i(box.position.round())
	var high := Vector2i(box.end.round()) - Vector2i.ONE
	for x in range(low.x + 1, high.x, 5):
		var long := mini(3, high.x - x)
		on.draw_rect(Rect2(x, low.y, long, 1), colour)
		on.draw_rect(Rect2(x, high.y, long, 1), colour)
	for y in range(low.y + 1, high.y, 5):
		var long := mini(3, high.y - y)
		on.draw_rect(Rect2(low.x, y, 1, long), colour)
		on.draw_rect(Rect2(high.x, y, 1, long), colour)


## A point has just gone into `path`: a small light round its shelf in its light's colour, as `ItemCard.flash`
## lights a card an orb went into (the user's ask, 2026-12-11). A child of the list drawn over the rows, hollow
## over the shelf, since behind it the next shelf would cover its lower half; a second swells on from where the
## last had got to, so a held press holds it up. A rebuild frees it with the rows; ranking never rebuilds.
func shine(path: String) -> void:
	var shelf: Control = shelves.get(path)
	if shelf == null or Settings.animations == Settings.Anim.NONE:
		return
	var from := 0.0
	var old := get_node_or_null(ItemCard.SHINE_NAME) as Node2D
	if old != null:
		from = float((old.material as ShaderMaterial).get_shader_parameter("life"))
		remove_child(old)
		old.queue_free()
	var stone: Item = _skills.stones.get(path)
	var glow := ShaderMaterial.new()
	glow.shader = ItemCard.ORB_SHINE
	glow.set_shader_parameter("colour", ROOT_LIGHT if stone == null else LIGHTS[SkillTree.base_of(stone)])
	glow.set_shader_parameter("power", SHINE_POWER)
	glow.set_shader_parameter("reach", SHINE_REACH)
	glow.set_shader_parameter("hollow", true)
	glow.set_shader_parameter("life", from)
	var light := Node2D.new()
	light.name = ItemCard.SHINE_NAME
	light.material = glow
	light.draw.connect(func() -> void:
		light.draw_rect(Rect2(-Vector2.ONE * SHINE_REACH, shelf.size + Vector2.ONE * SHINE_REACH * 2.0), Color.WHITE))
	add_child(light)
	# Read off the shelf each step: the list may still be laying out, or scroll under it.
	var lit := func(life: float) -> void:
		light.position = _rect_of(shelf).position
		glow.set_shader_parameter("life", life)
		glow.set_shader_parameter("card", shelf.size)
		light.queue_redraw()
	var fade := light.create_tween()
	fade.tween_method(lit, from, 1.0, ItemCard.SHINE_RISE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var dies := lerpf(ItemCard.SHINE_TIME.x, ItemCard.SHINE_TIME.y, SHINE_POWER)
	fade.tween_method(lit, 1.0, 0.0, dies).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(light.queue_free)


## The colour a node's card flashes as a point goes in; null is the root, which is no stone.
static func glow_of(stone: Item) -> Color:
	return ROOT_GLOW if stone == null else GLOWS[SkillTree.base_of(stone)]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not _told.is_empty() and slot_at(event.position) != _told:
			_forget_told()
		var path: Variant = slot_at(event.position)
		Cursors.wear(self, Cursors.ARROW if path == null or Cursors.holding()
				else Cursors.GRAB if _grip_at(event.position) != null else Cursors.HAND)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Before anything redraws: a shelf freed under its own press would let it through to the map behind.
		accept_event()
		if event.pressed:
			_press_at = event.position
			_dragged = 0.0
			_grip = _grip_at(event.position)
			# Only a point is pressed again: elsewhere a press places a node or spends an orb.
			_hold_left = HOLD_DELAY if _ranked and _grip == null else INF
			_hold_every = HOLD_DELAY
		else:
			if _press_at != Vector2.INF and _dragged < _slop() and not repeating:
				if _grip != null:
					grip_tapped.emit(_grip)
				else:
					_press(_press_at)
			_press_at = Vector2.INF
			_grip = null
			_end_hold()
	elif event is InputEventMouseMotion and _press_at != Vector2.INF \
			and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		accept_event()
		_dragged += event.relative.length()
		if _dragged < _slop():
			return
		_hold_left = INF
		if _grip != null:
			var lifted: String = _grip
			_press_at = Vector2.INF
			_grip = null
			lift_asked.emit(lifted)
			return
		var box := get_parent() as ScrollContainer
		if box != null:
			box.scroll_vertical -= roundi(event.relative.y)


## A press held still presses again each time its wait runs out, one press a frame at most; a drag held near the
## scroll's top or foot scrolls it, a finger having no wheel.
func _process(delta: float) -> void:
	_scroll_at_edge(delta)
	if _hold_left == INF:
		return
	if not is_visible_in_tree():
		_end_hold()
		return
	_hold_left -= delta
	if _hold_left <= 0.0:
		repeating = true
		_hold_every = maxf(_hold_every * HOLD_SPEEDUP, HOLD_FASTEST)
		_hold_left = _hold_every
		_press(_press_at)


func _scroll_at_edge(delta: float) -> void:
	var box := get_parent() as ScrollContainer
	if box == null or not get_viewport().gui_is_dragging() or not is_visible_in_tree():
		return
	var at := box.get_local_mouse_position()
	if at.x < 0.0 or at.x > box.size.x or at.y < 0.0 or at.y > box.size.y:
		return
	var way := -1.0 if at.y < EDGE_SCROLL else 1.0 if at.y > box.size.y - EDGE_SCROLL else 0.0
	box.scroll_vertical += roundi(way * EDGE_SPEED * delta)


func _end_hold() -> void:
	_hold_left = INF
	if repeating:
		repeating = false
		hold_ended.emit()


## How far a press may travel and still be one: a finger's slop, or the bag's threshold.
func _slop() -> float:
	return Cursors.TOUCH_SLOP if Cursors.touched else BagPage.DRAG_THRESHOLD


func _press(at: Vector2) -> void:
	var path: Variant = slot_at(at)
	if path != null:
		slot_pressed.emit(path)


## An inert node was pressed: says why nothing happened, at once, until the mouse leaves it.
func tell(path: String, words := SkillTree.INERT) -> void:
	_told = path
	_told_words = words
	set_meta(TipCard.NOW, true)


func _forget_told() -> void:
	_told = ""
	remove_meta(TipCard.NOW)


## The words of an inert node just pressed, for `TipCard`: a shelf takes no mouse, so the view answers for it.
func _get_tooltip(at: Vector2) -> String:
	var path: Variant = slot_at(at)
	return _told_words if path != null and path == _told else ""


## Where `TipCard` stands its card: beside the shelf under `at`, not the whole list.
func tip_rect(at: Vector2) -> Rect2:
	var path: Variant = slot_at(at)
	if path == null:
		return get_global_rect()
	var shelf: Control = shelves[path]
	return shelf.get_global_transform() * Rect2(Vector2.ZERO, shelf.size)


## The path of the shelf or socket under `at` (this Control's own pixels), or null. The bag's too, for a node
## dropped on the list.
func slot_at(at: Vector2) -> Variant:
	for path: String in shelves:
		if _rect_of(shelves[path]).has_point(at):
			return path
	return null


## The placed node whose grip is under `at`, or null: the shelf's right `GRIP_ZONE`, its margin and all. Only the
## black screen has grips (`black`).
func _grip_at(at: Vector2) -> Variant:
	var path: Variant = slot_at(at) if black else null
	if path == null or not _skills.stones.has(path):
		return null
	return path if at.x >= _rect_of(shelves[path]).end.x - GRIP_ZONE - WOOD_RIGHT else null


func _rect_of(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_transform() * Rect2(Vector2.ZERO, control.size)

