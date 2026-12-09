class_name Changelog
extends RefCounted
## `CHANGELOG.md` read into versions and laid out as the page the web build's start-up shows
## (`main_scene._show_changelog`).

## Packed into the web build only by `export_presets.cfg`'s include filter: it is no resource.
const PATH := "res://CHANGELOG.md"
const TITLE := "What's new"
## Between one version and the next, and within one between its heading and each section; a section's
## rows are `BagPage.SLOT_GAP` apart.
const VERSION_GAP := 16
const SECTION_GAP := 8
## A change's square bullet, and how far its words stand in from the edge.
const BULLET := 2.0
const INDENT := 7.0
## What a bold run is spaced wider by, and how far right its second strike stands (`rich`).
const BOLD := 1
## The bold letters a second strike would blot, their one-pixel gaps filled: drawn bold by hand instead, by the
## body font's size, off its own glyphs (Ark Pixel 10 and 12) with the stems doubled and the gaps kept. Every
## row stands on the baseline (none has a descender); `rich` strikes them once.
const DRAWN := {
	10: {
		"m": ["####.##.", "##.##.##", "##.##.##", "##.##.##", "##.##.##"],
		"w": ["##.##.##", "##.##.##", "##.##.##", "..##.##.", "..##.##."],
		"M": ["##.....##", "###...###", "###...###", "##.#.#.##", "##.#.#.##", "##..#..##", "##..#..##"],
		"W": ["##..#..##", "##..#..##", "##..#..##", "##.#.#.##", "##.#.#.##", ".##...##.", ".##...##."],
	},
	12: {
		"m": ["#####.###.", "##..##..##", "##..##..##", "##..##..##", "##..##..##", "##..##..##"],
		"w": ["##..#..##", "##..#..##", "##.#.#.##", "##.#.#.##", ".##...##.", ".##...##."],
		"M": ["##.....##", "##.....##", "###...###", "###...###", "##.#.#.##", "##.#.#.##", "##..#..##",
				"##..#..##", "##..#..##"],
		"W": ["##...#...##", "##...#...##", "##...#...##", ".##.#.#.##.", ".##.#.#.##.", ".##.#.#.##.",
				"..##...##..", "..##...##..", "..##...##.."],
	},
}

## The body font's bold, by the face under it (`Settings.large_text` swaps that): `_bold_of`.
static var _bold := {}


## Every version, newest first: `{version, date, sections}`, a section `[heading, [item, ...]]` (heading
## "" for items before any `### `), an item a change's line as written ("- ...") or a table row's cells (an
## Array; the first of a run is the header, the `|---|` row dropped). Empty with no file.
static func versions() -> Array:
	var found: Array = []
	for raw in FileAccess.get_file_as_string(PATH).split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("## "):
			found.append({"version": line.get_slice(" ", 1),
					"date": line.get_slice("(", 1).get_slice(")", 0), "sections": []})
			continue
		if found.is_empty():
			continue
		var sections: Array = found[-1]["sections"]
		if line.begins_with("### "):
			sections.append([line.trim_prefix("### "), []])
		elif line.begins_with("- ") or line.begins_with("|"):
			if sections.is_empty():
				sections.append(["", []])
			if line.begins_with("- "):
				sections[-1][1].append(line)
			elif not line.replace("|", "").replace("-", "").replace(":", "").strip_edges().is_empty():
				var cells: Array = Array(line.trim_prefix("|").trim_suffix("|").split("|")).map(
						func(cell: String) -> String: return cell.strip_edges())
				sections[-1][1].append(cells)
	return found


## The versions newer than `seen`, newest first.
static func since(seen: String) -> Array:
	var unseen: Array = []
	for version: Dictionary in versions():
		if version["version"] == seen:
			break
		unseen.append(version)
	return unseen


static func page(shown: Array, width: float) -> VBoxContainer:
	var column := UITheme.vbox(VERSION_GAP, width)
	for version: Dictionary in shown:
		column.add_child(_version(version, width))
	return column


## One version: its name with the date small beside it, then each section (`markdown`).
static func _version(version: Dictionary, width: float) -> VBoxContainer:
	var column := UITheme.vbox(SECTION_GAP, width)
	var head := HBoxContainer.new()
	head.add_child(UITheme.label(version["version"]))
	var date := UITheme.label(version["date"], Palette.TEXT_SOFT, true)
	date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(date)
	column.add_child(head)
	for section: Array in version["sections"]:
		var heading: Array = [] if str(section[0]).is_empty() else ["### " + section[0]]
		column.add_child(markdown(heading + section[1], width))
	return column


## Lines of Markdown as the game draws them, the changelog's and the guide's (`GuidePage.SECTIONS`):
## "### " a counter's heading (`UITheme.section`, in ink), "- " a bullet with its wrapped lines hanging
## clear of it, an Array a table's row as the game's own (`UITheme.table_row`; the first of a run is the
## header, soft over a rule, the rest striped), anything else a paragraph. `**` sets words bold and a
## letter in backticks is its key's picture (`rich`), in a table's value too. A row of three cells is
## [picture, name, value], the picture `picture.call(cells[0])`'s Control before the name.
static func markdown(lines: Array, width: float, picture := Callable()) -> VBoxContainer:
	var block := UITheme.vbox(BagPage.SLOT_GAP)
	# On the first line's middle, whatever the body font's height.
	var line_height := UITheme.theme().get_font("font", "SmallLabel").get_height(UITheme.small_size())
	var bullet_top := floorf((line_height - BULLET) / 2.0)
	var table: VBoxContainer = null
	for item: Variant in lines:
		if item is Array:
			var cells: Array = item
			if table == null:
				table = UITheme.vbox(0)
				block.add_child(table)
				table.add_child(UITheme.table_row(cells[0], cells[-1], false, width,
						Palette.TEXT_SOFT, Palette.TEXT_SOFT, false))
				table.add_child(UITheme.rule(width))
			else:
				table.add_child(_row(cells, table.get_child_count() % 2 == 0, width, picture))
			continue
		table = null
		var line: String = item
		if line.begins_with("### "):
			# Under a line already written, as far below it as a version's sections stand apart.
			var heading := MarginContainer.new()
			heading.add_theme_constant_override("margin_top",
					0 if block.get_child_count() == 0 else SECTION_GAP - BagPage.SLOT_GAP)
			heading.add_child(UITheme.section(line.trim_prefix("### "), Palette.TEXT))
			block.add_child(heading)
			continue
		if not line.begins_with("- "):
			block.add_child(rich(line, width))
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		var hang := Control.new()
		hang.custom_minimum_size.x = INDENT
		var bullet := ColorRect.new()
		bullet.color = Palette.SLOT_TAN_DK
		bullet.position = Vector2(1, bullet_top)
		bullet.size = Vector2(BULLET, BULLET)
		hang.add_child(bullet)
		row.add_child(hang)
		row.add_child(rich(line.trim_prefix("- "), width - INDENT))
		block.add_child(row)
	return block


## A table's row from its cells: a key's picture in place of a value written as one (`` `I` ``), and a
## third cell's picture before the name, each taken out of what the name may wrap in.
static func _row(cells: Array, striped: bool, width: float, picture: Callable) -> PanelContainer:
	var value: String = cells[-1]
	var key := value.length() > 2 and value.begins_with("`") and value.ends_with("`")
	var row := UITheme.table_row(cells[-2], "" if key else value, striped, width, null, null, false)
	var line := row.get_child(0) as BoxContainer
	var name_cell := line.get_child(0) as Control
	if key:
		var value_cell := line.get_node(UITheme.TABLE_VALUE)
		line.remove_child(value_cell)
		value_cell.queue_free()
		var cap := TextureRect.new()
		cap.texture = load(TipCard.KEY_PICTURE % value.substr(1, value.length() - 2).to_lower())
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(cap)
		name_cell.custom_minimum_size.x -= cap.texture.get_width()
	if cells.size() > 2 and picture.is_valid():
		var mark: Control = picture.call(cells[0])
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mark)
		line.move_child(mark, 0)
		name_cell.custom_minimum_size.x -= mark.get_combined_minimum_size().x + UITheme.TABLE_GAP
		# On the picture's middle, which stands taller than a line.
		for cell: Control in line.get_children():
			cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row


## `text`'s keys in backticks as their pictures (`TipCard.KEY_PICTURE`), on the text's middle; anything
## else in backticks is left as written. `shown` false draws each clear, for the bold strike's copy,
## which must wrap as the line does.
static func _keys(text: String, shown := true) -> String:
	var parts := text.split("`")
	var out := parts[0]
	for i in range(1, parts.size()):
		var picture := TipCard.KEY_PICTURE % parts[i].to_lower()
		if i % 2 == 0:
			out += parts[i]
		elif ResourceLoader.exists(picture):
			out += "[img=center%s]%s[/img]" % ["" if shown else " color=#00000000", picture]
		else:
			out += "`%s`" % parts[i]
	return out


## A wrapped line in the body font, `width` wide, its `**` runs bold and its `` `I` `` keys drawn
## (`_keys`); a plain Label where it has neither.
## The body font has no bold face, so a bold run is spaced `BOLD` wider and struck twice: a copy of the
## line laid over it `BOLD` to the right, every other word in it clear, wraps exactly as the line does.
## The letters of `DRAWN` come bold already (`_bold_of`), so the copy leaves them clear.
static func rich(text: String, width: float, color := Palette.TEXT) -> Control:
	if not text.contains("**") and not text.contains("`"):
		return BountyList.wrapped(text, width)
	var runs := text.split("**")
	var ink := color.to_html()
	var clear := Color.TRANSPARENT.to_html()
	var once := ""
	var twice := ""
	for i in runs.size():
		if i % 2 == 0:
			once += _keys(runs[i])
			twice += _keys(runs[i], false)
			continue
		var again := runs[i]
		for letter: String in DRAWN[10]:
			again = again.replace(letter, "[color=#%s]%s[/color]" % [clear, letter])
		once += "[b]%s[/b]" % runs[i]
		twice += "[b][color=#%s]%s[/color][/b]" % [ink, again]
	var line := _rich_label(once, width)
	line.add_theme_color_override("default_color", color)
	var fit := MarginContainer.new()
	# A RichTextLabel keeps its line gap under its last line too, which a Label does not: take it back.
	fit.add_theme_constant_override("margin_bottom", -line.get_theme_constant("line_separation"))
	fit.add_child(line)
	if runs.size() < 2:
		return fit
	var strike := _rich_label(twice, width)
	strike.add_theme_color_override("default_color", Color.TRANSPARENT)
	strike.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strike.offset_left = BOLD
	strike.offset_right = BOLD
	line.add_child(strike)
	return fit


static func _rich_label(bbcode: String, width: float) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.x = width
	var font := UITheme.theme().get_font("font", "SmallLabel") as FontVariation
	label.add_theme_font_override("normal_font", font)
	label.add_theme_font_override("bold_font", _bold_of(font))
	for size: String in ["normal_font_size", "bold_font_size"]:
		label.add_theme_font_size_override(size, UITheme.small_size())
	label.add_theme_color_override("default_color", Palette.TEXT)
	# A Label's gap between wrapped lines, which the theme leaves at the engine's.
	label.add_theme_constant_override("line_separation", ThemeDB.get_default_theme().get_constant("line_spacing", "Label"))
	label.text = bbcode
	return label


## The bold face: `DRAWN`'s letters as a pixel font of their own, falling back on the body font with its glyphs
## `BOLD` further apart (a copy of its variation, trim and all) for every other. A drawn letter stands on the
## baseline and is followed by the one-pixel gap a struck letter leaves.
static func _bold_of(small: FontVariation) -> Font:
	if _bold.has(small.base_font):
		return _bold[small.base_font]
	var spaced := small.duplicate() as FontVariation
	spaced.set_spacing(TextServer.SPACING_GLYPH, BOLD)
	var px := UITheme.small_size()
	var size := Vector2i(px, 0)
	var drawn := FontFile.new()
	drawn.fixed_size = px
	drawn.set_cache_ascent(0, px, small.get_ascent(px))
	drawn.set_cache_descent(0, px, small.get_descent(px))
	var letters: Dictionary = DRAWN[px]
	var sheet := Image.create_empty(letters.values().reduce(func(sum: int, rows: Array) -> int:
			return sum + str(rows[0]).length() + 1, 0), 16, false, Image.FORMAT_RGBA8)
	var x := 0
	for letter: String in letters:
		var rows: Array = letters[letter]
		var mark := UITheme.stamp(Array(rows, TYPE_STRING, "", null), {"#": Color.WHITE})
		sheet.blit_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), Vector2i(x, 0))
		var code := letter.unicode_at(0)
		drawn.set_glyph_advance(0, px, code, Vector2(mark.get_width() + 1, 0))
		drawn.set_glyph_offset(0, size, code, Vector2(0, -mark.get_height()))
		drawn.set_glyph_size(0, size, code, Vector2(mark.get_size()))
		drawn.set_glyph_uv_rect(0, size, code, Rect2(Vector2(x, 0), Vector2(mark.get_size())))
		drawn.set_glyph_texture_idx(0, size, code, 0)
		x += mark.get_width() + 1
	drawn.set_texture_image(0, size, 0, sheet)
	drawn.fallbacks = [spaced]
	_bold[small.base_font] = drawn
	return drawn
