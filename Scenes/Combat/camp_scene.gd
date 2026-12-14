class_name CampScene
extends CanvasLayer
## Draws a camp, shown at start-up and already paid: deliberately the fight's screen without the fight
## -- the tile's own backdrop at night with nobody on it, nothing to click -- and a panel saying what
## the hours came to. A camp whose finds are still being fought for opens on their progress instead
## (`begin_hunt`, `progress`), with no way out of it, and `finish` turns that into the sums. It owns no
## rules: `Camp` says what the hours were worth. A CanvasLayer for `CombatScene`'s reason: the map stays
## loaded behind it.

## Break camp: back to the map. The one way out.
signal broke_camp

## The layer a fight is drawn on.
const LAYER := 2
## Night, whatever the clock says.
const SKY := "night"
## A little over the viewport, as a fight's backdrop is, so no edge can show.
const BACKDROP_BLEED := 1.02
## The panel's width, in panel pixels. Fixed: the cap's sentence has no width of its own, and a
## panel sized round a changing number breathes in and out.
const WIDTH := 190.0
## The least the panel keeps clear of the window's top and foot, in panel pixels, as a verdict does.
const GAP := 4.0
## The newest finds shown while the rest are fought for, and the least seconds one stands before the
## next pushes it along: a frame turns up several.
const LATEST := 4
const LATEST_EVERY := 0.25
## The hunt's bar, in panel pixels, and the lit top of its fill.
const BAR_TALL := 8
const BAR_LIT := 2

var _camp := {}
var _earned := {}
var _finds: Array[Item] = []
var _orbs := {}
var _left := 0
var _ui_scale := 2.0
var _panel: VBoxContainer
## What the camp's bodies dropped, or null where they dropped nothing that was kept.
var _drops: DropsView
## The backdrop's layers, back to front, which `_layout` fits to the window.
var _backdrop: Node2D
## The hunt's bar, its counts by name, the squares of its newest finds, the best find waiting for a
## square and when the last one took its own. Null or stale once `finish` has drawn the sums.
var _bar: ProgressBar
var _counts := {}
var _latest: HBoxContainer
var _next: Item
var _latest_ms := 0


## `camp` is what `Camp.make` built and `earned` what `Camp.earned` said it came to; `env` and `variant`
## are the tile's, for the backdrop it would have fought on. `finds` and `orbs` (kind -> count) are
## what its bodies dropped and the player's rule kept, already in the bag, and `left` how many finds
## that rule left behind.
func begin(camp: Dictionary, earned: Dictionary, env: String, variant: String, ui_scale: float,
		finds: Array[Item] = [], orbs := {}, left := 0) -> void:
	_open(camp, earned, env, variant, ui_scale)
	finish(finds, orbs, left)


## `begin` for a camp whose finds are still being fought for: `progress` as they are, then `finish`.
func begin_hunt(camp: Dictionary, earned: Dictionary, env: String, variant: String, ui_scale: float) -> void:
	_open(camp, earned, env, variant, ui_scale)
	_build_hunt()


## `share` (0 to 1) of the hunt is fought: the `items` and `orbs` it has turned up so far, and the finds
## `kept` since the last call.
func progress(share: float, items: int, orbs: int, kept: Array[Item]) -> void:
	_bar.value = share
	_counts["Kills"].text = "%d / %d" % [int(share * int(_earned[Camp.KILLS])), int(_earned[Camp.KILLS])]
	_counts["Items"].text = str(items)
	_counts["Orbs"].text = str(orbs)
	for item in kept:
		if _next == null or item.rarity >= _next.rarity:
			_next = item
	if _next == null or Time.get_ticks_msec() - _latest_ms < LATEST_EVERY * 1000.0:
		return
	_latest_ms = Time.get_ticks_msec()
	var slot := ItemSlot.make(_next)
	_next = null
	# Gone again in a second, so no card reads it.
	slot.remove_from_group(ItemSlot.GROUP)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_latest.add_child(slot)
	_latest.move_child(slot, 0)
	if _latest.get_child_count() > LATEST:
		var oldest := _latest.get_child(LATEST)
		_latest.remove_child(oldest)
		oldest.queue_free()


## What the camp came to, in the place of whatever the panel showed.
func finish(finds: Array[Item], orbs: Dictionary, left: int) -> void:
	_finds = finds
	_orbs = orbs
	_left = left
	_build()


func _open(camp: Dictionary, earned: Dictionary, env: String, variant: String, ui_scale: float) -> void:
	_camp = camp
	_earned = earned
	_ui_scale = ui_scale
	layer = LAYER
	# Nothing here is clicked for damage.
	Input.set_default_cursor_shape(Cursors.ARROW)
	_backdrop = Node2D.new()
	_backdrop.name = "Backdrop"
	add_child(_backdrop)
	var layers := CombatScene.backdrop_layers(env, variant,
			CombatScene.layout_for(Camp.cell_of(_camp)), SKY)
	for i in layers.size():
		var sprite := CombatScene.layer_sprite(layers[i][0])
		# The night's light falls on everything but the sky.
		sprite.modulate = CombatScene.SKY_LIGHT[SKY] if i > 0 else Color.WHITE
		_backdrop.add_child(sprite)
	get_viewport().size_changed.connect(_layout)


## The panel afresh, down to the rule under the place's name; the answer is where its rows go. One with
## no `on_close` has no X.
func _new_panel(on_close: Callable) -> VBoxContainer:
	if _panel != null:
		remove_child(_panel)
		_panel.queue_free()
	_panel = UITheme.titled_panel("Camp", "Go back to the map", on_close)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	var rows := UITheme.body_of(_panel)
	var place := UITheme.label(str(_camp.get(Camp.PLACE, "")), Palette.GOLD_TEXT)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(place)
	rows.add_child(UITheme.rule(WIDTH))
	# Again as its height settles: a wrapped label only knows its own once laid out, and a find opened or
	# shut changes it too.
	_panel.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
	_layout.call_deferred()
	return rows


## The user's pick (sketch B, 2026-12-14): the bar, what has fallen so far, and the newest finds.
func _build_hunt() -> void:
	var rows := _new_panel(Callable())
	var says := UITheme.label("Generating camp loot")
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(says)

	var frame := PanelContainer.new()
	var ink := StyleBoxFlat.new()
	ink.bg_color = Palette.INK
	ink.set_content_margin_all(1.0)
	frame.add_theme_stylebox_override("panel", ink)
	rows.add_child(frame)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = BAR_TALL
	var track := StyleBoxFlat.new()
	track.bg_color = Palette.SLOT_TAN_DK
	_bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.GOLD
	fill.border_width_top = BAR_LIT
	fill.border_color = Palette.GOLD.lightened(0.45)
	_bar.add_theme_stylebox_override("fill", fill)
	frame.add_child(_bar)

	var table := UITheme.vbox(0, WIDTH)
	rows.add_child(table)
	for named: String in ["Kills", "Items", "Orbs"]:
		var row := UITheme.table_row(named, "", named == "Items")
		table.add_child(row)
		_counts[named] = row.find_child(UITheme.TABLE_VALUE, true, false)

	# Its height held from the start, or the panel jumps as the first find lands.
	_latest = HBoxContainer.new()
	_latest.custom_minimum_size.y = ItemSlot.SIDE
	_latest.alignment = BoxContainer.ALIGNMENT_CENTER
	_latest.add_theme_constant_override("separation", DropsView.GAP)
	rows.add_child(_latest)
	var none: Array[Item] = []
	progress(0.0, 0, 0, none)


func _build() -> void:
	var rows := _new_panel(_on_break_pressed)
	var table := UITheme.vbox(0, WIDTH)
	rows.add_child(table)
	var striped := false
	for named in [["Resting", Camp.spell_time(float(_earned["seconds"]))],
			["Kills", str(int(_earned[Camp.KILLS]))],
			["Gold", BigNumber.format(float(_earned[Camp.GOLD]))],
			["Experience", str(int(_earned[Camp.XP]))]]:
		table.add_child(UITheme.table_row(str(named[0]), str(named[1]), striped,
				0.0, null, Palette.GOLD_TEXT if named[0] == "Gold" else null))
		striped = not striped

	# The finds as the verdict of a fight shows them, a record only: they are in the bag already.
	if not _finds.is_empty() or not _orbs.is_empty():
		_drops = DropsView.new()
		rows.add_child(_drops)
		_drops.fill(_finds, _orbs)
	if _left > 0:
		var behind := UITheme.label("1 item discarded automatically" if _left == 1
				else "%d items discarded automatically" % _left, Palette.TEXT_SOFT, true)
		behind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(behind)

	# Only where the cap is what stopped it: a player back after a week is told why the sum looks short.
	# One line: with finds, their orbs and the footnote over it, a second ran the panel off a 648 px window.
	if bool(_earned["full"]):
		var capped := UITheme.label("A hero can hold a camp for %s."
				% Camp.spell_time(float(_earned["seconds"])), Palette.TEXT_SOFT, true)
		capped.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		capped.custom_minimum_size.x = WIDTH
		rows.add_child(capped)

	# At the panel's foot, where every button in the game stands.
	var buttons := UITheme.vbox(4)
	buttons.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	rows.add_child(buttons)
	var leave := UITheme.button("Break camp", "LightButton", "Go back to the map")
	leave.pressed.connect(_on_break_pressed)
	Cursors.wear(leave, Cursors.BOOT)
	buttons.add_child(leave)


func _layout() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	for sprite in _backdrop.get_children():
		CombatScene.fit_layer(sprite, size, BACKDROP_BLEED)
	# A panel taller than the window gives up rows of its finds, which then scroll (`FightHud._fit_window`).
	var over := _panel.get_combined_minimum_size().y - (size.y / _ui_scale - 2.0 * GAP)
	if over > 0.0 and _drops != null:
		_drops.fit_rows(over)
	_panel.size = _panel.get_combined_minimum_size()
	_panel.position = (size - _panel.size * _ui_scale) / 2.0


func _on_break_pressed() -> void:
	broke_camp.emit()
