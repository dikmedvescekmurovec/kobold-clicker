class_name LeaderboardPage
extends Control
## The leaderboards on the left edge: a tab a board (`BOARDS`) over a line saying what it counts, the top
## three on a podium on a dark stage, and the rest of the top `Cloud.TOP` in a table under it, which anyone
## may read. The player's row is lit where it stands, or pinned under the scroll when the server places
## them below the board; Sign in, or a name to choose, stand under the line until they have one.
## Everything it shows is the `Cloud`'s, and it redraws whenever that says something changed.

signal closed

const WIDTH := 180.0
const ROW_GAP := 6
## The player's own row on the board: its words, and the frame round its bone fill (`_place_row`).
const ME_COLOUR := Palette.ICE_DK
## The top three's cups over their steps, cut by `tools/ui_kit.py`.
const TROPHIES: Array[String] = ["res://Assets/UI/ui_icon_trophy_gold.png",
		"res://Assets/UI/ui_icon_trophy_silver.png", "res://Assets/UI/ui_icon_trophy_bronze.png"]
## A place's column, room for four figures: a pinned row may stand far down the board.
const PLACE_WIDTH := 20
## The beta tester's mark beside a name (the user's, 2026-11-05), and how far it pushes the name in. A stand-in.
const BETA_MARK := "res://Assets/UI/ui_icon_star.png"
const BETA_NAME := "BetaMark"
const BETA_WIDTH := 14
## A score's columns (Gollux's depth and floor), each wide enough for its heading.
const NUMBER_WIDTH := 28
## Each of `Cloud.BOARDS`: its tab; the line under the tabs saying what it counts, the one line on the page
## that explains (the user's ask, 2026-12-09: the names alone do not say); and its columns' heads, the
## first also the word under a podium's figure, but on Gollux's, where that is the floor.
const BOARDS := {
	"gollux": ["Gollux", "Deepest Gollux descent", ["Depth", "Floor"]],
	"walls": ["Icebreaker", "Ice walls broken, in every world", ["Walls"]],
	"deepest": ["Pathfinder", "Deepest tile charted, in any world", ["Level"]],
}
## A tab's width: three and their two `TownPage.TAB_GAP`s stand in `WIDTH`.
const TAB_WIDTH := 58
const NOTE_NAME := "BoardNote"
const PINNED_NAME := "PinnedRow"
## The podium's columns: three and their two gaps in `WIDTH` less the stage's frame, (180 - 2 - 2 * 6) / 3.
const COLUMN := 55.0
const PODIUM_GAP := 6
## The stage under the podium, the wood's darkest brown: gold, its glint and its sparks never read on the
## cream (the user's pick of three, 2026-12-09).
const STAGE := Color("391f21")
## Each place's step: its face, its lit top edge (its figure's colour too), its shaded foot, its height.
const STEPS := {
	1: [Palette.GOLD, Color("ffeb57"), Palette.FRAME_GOLD, 30.0],
	2: [Color("c7cfdd"), Color("ffffff"), Color("92a1b9"), 23.0],
	3: [Palette.BUTTON_BROWN_LT, Palette.SLOT_TAN, Palette.SLOT_TAN_DK, 18.0],
}
const SHINE := preload("res://Scenes/UI/shine.gdshader")
## The podium's motion (`_cheer`): a step's rise and the wait before the next, bronze first; when the gold
## cup's sparks fly; how many of the table's rows pop in after the cups; and the gold's glint, its wait and
## its period (the band crosses in the first third).
const RISE_TIME := 0.28
const RISE_STEP := 0.12
const SPARK_AT := 0.9
const REVEALED := 8
const GLINT_EVERY := 2.4
const GLINT_TIME := 2.0

var area := Rect2()
var _board: Cloud
var _ui_scale: float
var _panel: VBoxContainer
var _rows: VBoxContainer
var _refresh: Button
## The name field and the button under it. **The field outlives every redraw while a name is asked for**
## (`_naming`): the cloud says `changed` at every call it makes -- its tick, a burst after a sign-in --
## and a field built again mid-word would drop the cursor, the next letters landing on the corner's
## hotkeys and closing the page.
var _field: LineEdit
var _join: Button
## The board whose tab is open.
var _open: String = Cloud.BOARDS[0]
## The player's row under the scroll, over Refresh, while the server places them below the board.
var _pinned: PanelContainer
## The read of the open board last cheered: a fresh read rises once, and every redraw of it after stands
## still -- the cloud says `changed` at every call, its tick's too.
var _cheered: Dictionary
## What `_cheer` moves, from the last redraw: each place's [step, cups, figure label, figure]; the table's
## rows; the gold cup and step, which glint.
var _podium_parts := {}
var _lines: Array[Control] = []
var _gold: Array[CanvasItem] = []


## A podium step, drawn rather than a panel so that it can rise from its foot (`grow`), its place on it.
class Step extends Control:
	## How far Pixellari's figures stand over their baseline at 16 px.
	const FIGURE_TALL := 11.0
	## Its face, lit top edge and shaded foot.
	var colours: Array
	var numeral := ""
	var grow := 1.0:
		set(value):
			grow = value
			queue_redraw()

	func _draw() -> void:
		var tall := roundf(size.y * grow)
		if tall < 3.0:
			return
		var box := Rect2(0.0, size.y - tall, size.x, tall)
		draw_rect(box, Palette.INK)
		var face := box.grow(-1.0)
		draw_rect(face, colours[0])
		draw_rect(Rect2(face.position, Vector2(face.size.x, 2.0)), colours[1])
		draw_rect(Rect2(face.position.x, face.end.y - 2.0, face.size.x, 2.0), colours[2])
		if grow < 0.95:
			return
		var font := get_theme_font("font", "PanelLabel")
		var font_size := get_theme_font_size("font_size", "PanelLabel")
		var across := font.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(roundf((size.x - across) / 2.0),
				face.position.y + roundf((face.size.y + FIGURE_TALL) / 2.0)), numeral,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.INK)


## `_best` is no longer read: the page draws only what the `Cloud` holds.
func _init(board: Cloud, _best: Callable, ui_scale: float) -> void:
	_board = board
	_ui_scale = ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel("Leaderboard", "Close the leaderboard", closed.emit)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	var scroll := UITheme.scroll()
	UITheme.body_of(_panel).add_child(scroll)
	_rows = UITheme.vbox(ROW_GAP, WIDTH)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	# Pinned under the scroll, so a long board never pushes it out of reach.
	_refresh = UITheme.button("Refresh", "LightButton", "Read the board again")
	_refresh.pressed.connect(func() -> void: _board.refresh(_open))
	UITheme.body_of(_panel).add_child(_refresh)
	# Docked again after every redraw: held upright the sheet is as tall as what it holds, and the board
	# arrives after the page has opened on "Asking the board...".
	_board.changed.connect(func() -> void:
		if visible:
			_redraw()
			layout())
	_redraw()


## Redraws it and reads the board again, once the save has been sent if it has moved since the cloud
## last took it: a board read before the upload lands is a board without the descent just made.
func open() -> void:
	_redraw()
	await _board.sync(true)
	_board.refresh(_open)


## Whether the page is asking for a board name: signed in, with none yet.
func _naming() -> bool:
	return _board.enabled() and _board.signing_check.is_empty() and _board.signed_in() \
			and _board.player_name.is_empty()


## Not `_draw`, which Godot calls at every repaint of the page: this one builds it.
func _redraw() -> void:
	# Everything but the name field, which is put back where it stood (`_draw_join`).
	if not _naming():
		_field = null
	UITheme.clear(_rows, _field)
	if _pinned != null:
		_pinned.get_parent().remove_child(_pinned)
		_pinned.queue_free()
		_pinned = null
	_podium_parts = {}
	_lines = []
	_gold = []
	_refresh.visible = _board.enabled()
	_refresh.disabled = _board.busy()
	if not _board.enabled():
		_rows.add_child(BountyList.wrapped("The leaderboard is not set up in this build.", WIDTH))
		return
	_rows.add_child(_tabs())
	var note := BountyList.wrapped(BOARDS[_open][1], WIDTH, Palette.TEXT_SOFT)
	note.name = NOTE_NAME
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(note)
	if not _board.signing_check.is_empty():
		_rows.add_child(check_letters(_board.signing_check))
		var cancel := UITheme.button("Cancel", "LightButton", "Stop signing in")
		cancel.pressed.connect(_board.cancel_sign_in)
		_rows.add_child(cancel)
	elif not _board.signed_in():
		var sign_in := UITheme.button("Sign in", UITheme.GO_BUTTON, "Put your descents on the board: your save"
				+ " goes to the cloud. You sign in with Google or Discord, in your browser")
		sign_in.disabled = _board.busy()
		sign_in.pressed.connect(func() -> void: _board.sign_in())
		_rows.add_child(sign_in)
	elif _naming():
		_draw_join()
	_draw_board()
	if not _board.problem.is_empty():
		_rows.add_child(BountyList.wrapped(_board.problem, WIDTH, Palette.BRICK))
	_cheer()


## A name and Choose. The server says whether it will have it; the field only stops what it never would.
## The field is made once and moved back under the note by every redraw after; the button is made again.
func _draw_join() -> void:
	if _field == null:
		_field = UITheme.text_field("Your name", 16, WIDTH)
		_field.text_changed.connect(func(_now: String) -> void: _ready_to_join())
		_field.text_submitted.connect(func(_text: String) -> void: _send_name())
		_rows.add_child(_field)
	else:
		_rows.move_child(_field, -1)
	_join = UITheme.button("Choose name", UITheme.GO_BUTTON, "Put this name on the board")
	_join.pressed.connect(_send_name)
	_ready_to_join()
	_rows.add_child(_join)


func _ready_to_join() -> void:
	_join.disabled = _board.busy() or _field.text.strip_edges().length() < 3


func _send_name() -> void:
	if _join.disabled:
		return
	await _board.choose_name(_field.text)
	if not _board.player_name.is_empty():
		open()


## The boards' folder tabs, the bag's filter tabs in words. Opening one reads that board again.
func _tabs() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for key: String in Cloud.BOARDS:
		if row.get_child_count() > 0:
			row.add_child(TownPage.tab_line(TownPage.TAB_GAP))
		var tab := UITheme.button(BOARDS[key][0], UITheme.BARE_BUTTON, "")
		tab.add_theme_font_override("font", theme.get_font("font", "SmallLabel"))
		tab.add_theme_font_size_override("font_size", UITheme.small_size())
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
				"font_hover_pressed_color"]:
			tab.add_theme_color_override(state, Palette.TEXT if key == _open else Palette.TEXT_SOFT)
		TownPage.tab_faces(tab, key == _open, TAB_WIDTH)
		tab.pressed.connect(func() -> void:
			_open = key
			# The read says `changed` as it goes out, which draws the tab. Drawn here first, its podium
			# would start to rise and be cut short by that.
			_board.refresh(key))
		row.add_child(tab)
	var rest := TownPage.tab_line(0)
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rest)
	return row


## The open board as last read: `{top, me}` (`Cloud.boards`), empty until read.
func _read() -> Dictionary:
	return _board.boards.get(_open, {})


## The open board: the top three on the podium, the rest in the table, and the player's own row pinned
## under the scroll when the server places them below it.
func _draw_board() -> void:
	var read := _read()
	var top: Array = read.get("top", [])
	if top.is_empty():
		_rows.add_child(UITheme.label("Asking the board..." if _board.busy()
				else "Nobody is on this board yet.", Palette.TEXT_SOFT, true))
		return
	_rows.add_child(_podium(top.slice(0, TROPHIES.size())))
	if top.size() > TROPHIES.size():
		var table := _table()
		table.add_child(_heads())
		for at in range(TROPHIES.size(), top.size()):
			var row: Dictionary = top[at]
			var line := _place_row(int(row.get("rank", at + 1)), str(row.get("name", "")),
					int(row.get("score", 0)), at % 2 == 0, _is_me(row), _is_beta(row))
			line.tooltip_text = _reached(row)
			table.add_child(line)
			_lines.append(line)
	var mine: Dictionary = read.get("me", {})
	var rank: Variant = mine.get("rank")
	if _board.player_name.is_empty() or typeof(rank) not in [TYPE_INT, TYPE_FLOAT] or int(rank) <= top.size():
		return
	_pinned = _place_row(int(rank), _board.player_name, int(mine.get("score", 0)), false, true, _is_beta(mine))
	_pinned.name = PINNED_NAME
	var body := UITheme.body_of(_panel)
	body.add_child(_pinned)
	body.move_child(_pinned, _refresh.get_index())


## The top three on the stage, silver, gold and bronze from the left; their steps share a floor.
func _podium(three: Array) -> PanelContainer:
	var stage := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = STAGE
	box.set_border_width_all(1)
	box.border_color = Palette.INK
	box.set_content_margin_all(1)
	box.content_margin_top = 4
	stage.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", PODIUM_GAP)
	stage.add_child(row)
	for place: int in [2, 1, 3]:
		if place <= three.size():
			row.add_child(_column(place, three[place - 1]))
	return stage


## One place on the podium: its cup, the name, the figure and the word under it, on its step.
func _column(place: int, row: Dictionary) -> VBoxContainer:
	var column := UITheme.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.custom_minimum_size.x = COLUMN
	column.tooltip_text = _reached(row)
	var cups := HBoxContainer.new()
	cups.alignment = BoxContainer.ALIGNMENT_CENTER
	cups.add_theme_constant_override("separation", 1)
	var cup := TextureRect.new()
	cup.texture = load(TROPHIES[place - 1])
	cup.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	cups.add_child(cup)
	if _is_beta(row):
		cups.add_child(_beta_mark())
	column.add_child(cups)
	var who := UITheme.label(str(row.get("name", "")), Palette.ICE if _is_me(row) else Palette.BONE, true)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.custom_minimum_size.x = COLUMN
	column.add_child(who)
	var colours: Array = STEPS[place]
	var score := int(row.get("score", 0))
	var at := Cloud.depth_and_floor(score)
	var figure := float(at.x if _open == "gollux" else score)
	var big := UITheme.label(BigNumber.format(figure), colours[1])
	# `Juice.count_up` right-aligns the figure in its own final width; the holder centres that.
	var holder := CenterContainer.new()
	holder.add_child(big)
	column.add_child(holder)
	var under := UITheme.label("Floor %d" % at.y if _open == "gollux" else str(BOARDS[_open][2][0]),
			Palette.STONE_LT, true)
	under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(under)
	var breath := Control.new()
	breath.custom_minimum_size.y = 2
	column.add_child(breath)
	var step := Step.new()
	step.colours = colours
	step.numeral = str(place)
	step.custom_minimum_size = Vector2(COLUMN, colours[3])
	column.add_child(step)
	_podium_parts[place] = [step, cups, big, figure]
	if place == 1:
		for glinting: CanvasItem in [cup, step]:
			var shine := ShaderMaterial.new()
			shine.shader = SHINE
			shine.set_shader_parameter("side", float(cup.texture.get_width()) if glinting == cup else COLUMN)
			glinting.material = shine
			_gold.append(glinting)
	return column


## The podium's motion, none at `Anim.NONE`: the gold glints now and then, and a fresh read of the open
## board -- one not cheered yet, drawn with no other call out to build the page again mid-way -- rises
## bronze, silver, gold, the cups and the first rows popping in, the figures counting up, sparks off the
## gold cup at `Anim.DEFAULT`.
func _cheer() -> void:
	if Settings.animations == Settings.Anim.NONE or _gold.is_empty():
		return
	var gold := _gold
	var glint := gold[1].create_tween().set_loops()
	glint.tween_interval(GLINT_EVERY)
	glint.tween_method(func(at: float) -> void:
		for glinting: CanvasItem in gold:
			(glinting.material as ShaderMaterial).set_shader_parameter("progress", at), 0.0, 1.0, GLINT_TIME)
	var read := _read()
	if _board.busy() or is_same(read, _cheered):
		return
	_cheered = read
	var wait := 0.0
	var pops: Array = []
	for place: int in [3, 2, 1]:
		if not _podium_parts.has(place):
			continue
		var parts: Array = _podium_parts[place]
		var step: Step = parts[0]
		step.grow = 0.0
		step.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(step, "grow", 1.0,
				RISE_TIME).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		wait += RISE_STEP
		pops.append(parts[1])
		Juice.count_up(parts[2], parts[3])
	Juice.reveal(pops + _lines.slice(0, REVEALED))
	if Settings.animations == Settings.Anim.DEFAULT:
		var cup: Control = gold[0]
		cup.create_tween().tween_callback(func() -> void:
			Juice.burst(cup, cup.size / 2.0, Palette.GOLD, 18, 80.0, 3.0, 0.8, 60.0)).set_delay(SPARK_AT)


## A framed table added to the page; returns the column its lines go in.
func _table() -> VBoxContainer:
	var body := BountyList.framed()
	_rows.add_child(body.get_parent())
	return body


## One line of the table: the place, the name, then the score in the open board's columns. Gollux's is
## the depth and the floor of it in two: one figure, "3.14", read as a decimal: is 3.9 more or less? The
## player's own is lit: their colour, on a bone fill in a frame of it.
func _place_row(place: int, player: String, score: int, striped: bool, mine: bool,
		beta := false) -> PanelContainer:
	var colour: Variant = ME_COLOUR if mine else null
	var number := UITheme.label(str(place), colour, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var numbers := [str(score)]
	if _open == "gollux":
		var at := Cloud.depth_and_floor(score)
		numbers = [str(at.x), str(at.y)]
	var row := _columns(number, player, numbers, striped, colour, beta)
	if mine:
		var lit := row.get_theme_stylebox("panel") as StyleBoxFlat
		lit.bg_color = Palette.BONE
		lit.set_border_width_all(1)
		lit.border_color = ME_COLOUR
	return row


func _is_me(row: Dictionary) -> bool:
	return not _board.player_name.is_empty() and str(row.get("name")) == _board.player_name


## Whether a board's row says its player has the badge; a build of the server before it says nothing.
static func _is_beta(row: Dictionary) -> bool:
	var beta: Variant = row.get("beta", 0)
	return typeof(beta) in [TYPE_INT, TYPE_FLOAT] and beta == 1


static func _beta_mark() -> TextureRect:
	var mark := TextureRect.new()
	mark.name = BETA_NAME
	mark.texture = load(BETA_MARK)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.custom_minimum_size.x = BETA_WIDTH
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.tooltip_text = "Beta tester"
	return mark


static func _reached(row: Dictionary) -> String:
	return "Reached %s" % Time.get_datetime_string_from_unix_time(int(row.get("reached_at", 0)) / 1000, true)


## The open board's column heads, over its first line.
func _heads() -> PanelContainer:
	return _columns(Control.new(), "", BOARDS[_open][2], false, Palette.TEXT_SOFT)


## `UITheme.table_row` laid out as the board's columns: `place` first, the name taking what is left, and
## each of `numbers` right-aligned at `NUMBER_WIDTH`, so they stand in columns down the board.
func _columns(place: Control, player: String, numbers: Array, striped: bool,
		colour: Variant, beta := false) -> PanelContainer:
	var row := UITheme.table_row(player, numbers[0], striped, WIDTH - 2, colour, colour)
	var cells := row.get_child(0)
	place.custom_minimum_size.x = PLACE_WIDTH
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cells.add_child(place)
	cells.move_child(place, 0)
	var columns: Array[Label] = [cells.get_node(UITheme.TABLE_VALUE) as Label]
	for more: String in numbers.slice(1):
		var extra := UITheme.label(more, colour, true)
		extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cells.add_child(extra)
		columns.append(extra)
	for number: Label in columns:
		number.custom_minimum_size.x = NUMBER_WIDTH
	# The name wraps in what the columns leave it.
	(cells.get_child(1) as Label).custom_minimum_size.x = maxf(WIDTH - 2 - 2 * UITheme.TABLE_PAD.x
			- PLACE_WIDTH - numbers.size() * NUMBER_WIDTH - (numbers.size() + 1) * UITheme.TABLE_GAP
			- (BETA_WIDTH + UITheme.TABLE_GAP if beta else 0), 0.0)
	if beta:
		var mark := _beta_mark()
		cells.add_child(mark)
		cells.move_child(mark, 2)
	return row


## The four letters a sign-in under way shows, big and centred: the sign-in page in the browser shows
## them too, and says to stop if they differ. What they are for is in the tooltip.
static func check_letters(check: String) -> Label:
	var letters := UITheme.label(check)
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.mouse_filter = Control.MOUSE_FILTER_PASS
	letters.tooltip_text = "Signing in, in your browser. It shows these letters too: if they differ, close it"
	return letters


func layout() -> void:
	UITheme.dock(_panel, area, _ui_scale, UITheme.Dock.LEFT, layout)
