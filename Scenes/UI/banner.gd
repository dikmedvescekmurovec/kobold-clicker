class_name Banner
extends Node
## What the game announces over the map and over a fight alike: the banner (a unique new to the log, a
## bounty filled, an achievement), the bounty toast and the level-up fanfare. A child of the character's
## layer, which stands over a fight's, and everything it raises goes on that layer and takes no mouse but
## the banner's X. The main scene owns the one there is and feeds it frames and presses (`tick`, `press`).

## The banner goes by itself `HOLD` seconds after it rises, while the mouse is off it; under a finger
## only its X or a tap off it after `HOLD` puts it down (the user's, 2026-09-29, 2026-10-03, 2026-10-09).
## `GAP` is the air it keeps under the fight's top column, in window pixels.
const HOLD := 5.0
const WIDTH := ItemCard.WIDTH * 1.5
const FADE := 0.4
const GAP := 12.0
## The panel pixels between two cards stacked in one banner (achievements earned together).
const STACK_GAP := 4
## The toast: how long it hangs, how far it rises, and how tall the monster's picture stands, small for
## a common and the bounty card's own for an elite or a boss.
const TOAST_TIME := 5.0
const TOAST_RISE := 24.0
const TOAST_PORTRAIT := 24
const TOAST_BIG_PORTRAIT := BountyList.PORTRAIT
## An elite's or a boss's bounty: the frame round its picture and the colour of its count, from the
## half of the ramp that reads on a cream card (`LEAF_LT` and `GOLD` do not).
const BOUNTY_TIER := {
	EnemyRoster.Tier.ELITE: {"frame": ItemRarity.Rarity.ELITE, "colour": Palette.LEAF},
	EnemyRoster.Tier.BOSS: {"frame": ItemRarity.Rarity.UNIQUE, "colour": Palette.SLOT_TAN_DK},
}
## The level-up: how long the words hang, and their size, a whole multiple of Pixellari's 16.
const LEVEL_UP_TIME := 1.6
const LEVEL_UP_FONT := 48
const LEVEL_UP_SOUND := preload("res://Sounds/Sfx/level_up.ogg")

## The metas of an achievement's block of lines: the unique's specimen, and whether the log holds one.
const ACHIEVEMENT := "achievement"
const FOUND := "found"
## The meta on a banner's piece square (`_square`), and on an achievement's the card a tap on it pins up.
const SQUARE := "square"
const SQUARE_HINT := "square_hint"
## The meta on a banner's card holding its heading row.
const HEAD := "head"
## The banner that is up, or null: a column of one card or more, and its first card's heading row, the X at
## its end.
var panel: Control
var head: HBoxContainer
## The toast over the last counted bounty kill, while it is up. The next one puts it down.
var toast: Control

var _ui_scale: float
## The window y the fight's top column ends at, which the banner hangs under.
var _top: Callable
## Whether a pop-up stands over the window: a banner raised then would lie over its title, so it waits.
var _waits: Callable
## Seconds until the banner may go.
var _left := 0.0
## The cards of the latest banner raised under a pop-up; empty with none waiting.
var _held: Array[Control] = []
## The square whose unique's card a tap on an achievement's lines pinned up, or null (`_pin`).
var _pinned: ItemSlot


func _init(ui_scale: float, top: Callable, waits: Callable) -> void:
	_ui_scale = ui_scale
	_top = top
	_waits = waits


## Every frame: a waiting banner goes up once the window is clear, and one whose time is up goes.
func tick(delta: float) -> void:
	if not _held.is_empty() and not _waits.call():
		var held := _held
		_held = []
		_show(held)
	if panel != null:
		_left -= delta
		if _left <= 0.0 and not Cursors.touched and not over(get_viewport().get_mouse_position()):
			close()


## Every event, before the interface has it: a press off a banner whose time is up puts it down, and
## still lands on whatever it was for.
func press(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	if not over(event.position):
		_unpin()
		if _left <= 0.0:
			close()
		return
	# A tap on the piece's square pins its card up beside it (the user's, 2026-12-08), and one on an
	# achievement's lines the unique it unlocks or strengthens (2026-11-08).
	for square: Control in panel.find_children("*", "ItemSlot", true, false):
		if square.has_meta(SQUARE) and square.get_global_rect().has_point(event.position):
			_pin(square, (square as ItemSlot).item, square.get_meta(SQUARE_HINT, Callable()))
			panel.get_viewport().set_input_as_handled()
			return
	for block: Control in panel.find_children("*", "VBoxContainer", true, false):
		if block.has_meta(ACHIEVEMENT) and block.get_global_rect().has_point(event.position):
			var piece: Item = block.get_meta(ACHIEVEMENT)
			_pin(block, piece, CollectionPage.write_hint.bind(piece, true, block.get_meta(FOUND)))
			panel.get_viewport().set_input_as_handled()
			return


## `piece`'s card pinned up beside `holder` (written by `hint`, or as the bag writes it with none), or put
## away when it was the one up there.
func _pin(holder: Control, piece: Item, hint: Callable) -> void:
	var was := _pinned
	_unpin()
	if was != null and was.get_parent() == holder:
		return
	_pinned = ItemSlot.make(piece)
	_pinned.hint = hint
	_pinned.set_meta(ItemCard.PINNED, true)
	# Drawn as nothing: the card stands beside what was tapped, not over a second square -- over a square as
	# big as it, so the card is beside the square, not on it.
	_pinned.custom_minimum_size = Vector2.ZERO
	_pinned.modulate = Color.TRANSPARENT
	holder.add_child(_pinned)
	if holder is ItemSlot:
		_pinned.size = holder.size


func _unpin() -> void:
	if is_instance_valid(_pinned):
		_pinned.queue_free()
	_pinned = null


## Whether `at` (window pixels) is on the banner.
func over(at: Vector2) -> bool:
	return panel != null and panel.get_global_rect().has_point(at)


## A unique the log has never held: its name, rarity line and rule, and none of its numbers, since a
## banner is read at a glance mid-fight and the tables are the bag's.
func unique(item: Item) -> void:
	var lines: Array[Control] = [
		ItemDetails.line(item.display_name(), item.text_color(), WIDTH),
		ItemDetails.line("%s · Item level %d" % [item.rarity_label(), item.level], Palette.TEXT_SOFT, WIDTH, true),
		ItemDetails.line(item.effect_text(), Palette.SLOT_TAN_DK, WIDTH, true),
	]
	if not item.peak_text().is_empty():
		lines.append(ItemDetails.line(item.peak_text(), Palette.SLOT_TAN_DK, WIDTH, true))
	raise("Unique found", item.text_color(), _square(item), lines)


## A bounty filled, to be claimed at `town`. For an elite or a boss the filling kill is the only kill,
## so the banner carries the toast's weight: the picture framed, the count behind the tier's mark.
func bounty(enemy: String, tier: EnemyRoster.Tier, have: int, need: int, town: String) -> void:
	var colour := _bounty_colour(tier)
	var lines: Array[Control] = [ItemDetails.line(enemy, colour, WIDTH)]
	var count := "%d of %d" % [have, need]
	if tier == EnemyRoster.Tier.COMMON:
		lines.append(ItemDetails.line(count, Palette.TEXT_SOFT, WIDTH, true))
	else:
		var row := _row(4)
		row.add_child(_tier_mark(tier))
		row.add_child(UITheme.label(count, colour))
		lines.append(row)
	lines.append(ItemDetails.line("Claim it at %s." % town, Palette.LEAF, WIDTH, true))
	raise("Bounty filled", colour, _bounty_face(enemy, tier, true), lines)


## Achievements earned or climbed, a card each stacked in one banner (the user's, 2026-12-04): headed by
## its name (and rank past I), its unique in the square, what was done, and "Unlocks" or "Strengthens" the
## unique -- never what a climb makes it do, which is the page's to say.
func achievements(ids: Array[String], inventory: Inventory) -> void:
	var cards: Array[Control] = []
	for id: String in ids:
		var rank := Achievements.rank(inventory, id)
		var named := str(Achievements.ACHIEVEMENTS[id]["name"])
		var gear := str(UniqueTable.UNIQUES[id]["name"])
		# Each achievement's lines one block, which a tap reads its unique off (`press`).
		var block := UITheme.vbox(2, WIDTH)
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.size_flags_vertical = Control.SIZE_EXPAND_FILL
		block.set_meta(ACHIEVEMENT, CollectionPage.specimen(id))
		block.set_meta(FOUND, inventory.uniques_found.has(id))
		if rank > 1:
			named = "%s %s" % [named, Achievements.RANK_NAMES[rank]]
		block.add_child(ItemDetails.line(Achievements.text(id, rank), Palette.SLOT_TAN_DK, WIDTH, true))
		# Down at the square's foot, where the lines are shorter than it (the user's, 2026-12-04).
		var push := Control.new()
		push.size_flags_vertical = Control.SIZE_EXPAND_FILL
		push.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.add_child(push)
		# Bold (the user's, 2026-12-04): the body font has none, so the guide's own strike.
		var gift := Changelog.rich("**%s %s**" % ["Unlocks" if rank <= 1 else "Strengthens", gear], WIDTH)
		gift.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.add_child(gift)
		var piece: Item = block.get_meta(ACHIEVEMENT)
		var square := _square(piece)
		square.set_meta(SQUARE_HINT, CollectionPage.write_hint.bind(piece, true, block.get_meta(FOUND)))
		cards.append(_build(named, piece.text_color(), square, [block] as Array[Control]))
	_show(cards)


## A counted kill short of filling the bounty: "+1" beside the monster's picture, up for a moment. The
## latest wins, and there is none at `Anim.NONE` (the journal carries the count). `too_low` is the level
## a posting wants when the body fell on shallower land and did not count, said in brick instead.
func toast_bounty(enemy: String, tier: EnemyRoster.Tier, too_low := 0) -> void:
	if Settings.animations == Settings.Anim.NONE:
		return
	if toast != null:
		toast.queue_free()
	var card := _card()
	var row := _row()
	card.add_child(row)
	var big := tier != EnemyRoster.Tier.COMMON
	row.add_child(_bounty_face(enemy, tier, big))
	if too_low > 0:
		var words := UITheme.vbox(0)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(UITheme.label("Level too low", Palette.BRICK))
		words.add_child(UITheme.label("Needs level %d or higher" % too_low, Palette.TEXT_SOFT, true))
		row.add_child(words)
	else:
		if big:
			row.add_child(_tier_mark(tier))
		var count := UITheme.label("+1", _bounty_colour(tier))
		if big:
			count.add_theme_font_size_override("font_size", FightHud.BOSS_FONT)
		count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(count)
	get_parent().add_child(card)
	toast = card
	# Twice, as the banner is: the labels have not laid out on the first pass.
	_place_toast()
	_place_toast.call_deferred()
	if Settings.animations == Settings.Anim.DEFAULT:
		_spring(card)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(card, "position:y", card.position.y - TOAST_RISE, TOAST_TIME)
	tween.tween_property(card, "modulate:a", 0.0, 0.4).set_delay(TOAST_TIME - 0.4)
	tween.chain().tween_callback(card.queue_free)


## A level gained: the window washes warm and the words pop up over the middle and float away.
func level_up(level: int) -> void:
	Juice.sound(LEVEL_UP_SOUND)
	if Settings.animations == Settings.Anim.NONE:
		return
	_wash()
	var label := Label.new()
	label.theme = UITheme.theme()
	label.theme_type_variation = "PanelLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "Level %d!" % level
	label.add_theme_font_size_override("font_size", LEVEL_UP_FONT)
	label.add_theme_color_override("font_color", Palette.GOLD)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Palette.INK)
	get_parent().add_child(label)
	var view_size := get_viewport().get_visible_rect().size
	var text := label.get_combined_minimum_size()
	label.pivot_offset = text / 2.0
	label.position = (view_size - text) / 2.0 - Vector2(0, view_size.y * 0.15)
	label.scale = Vector2.ONE * 3.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE * 2.0, 0.25).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 30.0, LEVEL_UP_TIME)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(LEVEL_UP_TIME - 0.4)
	tween.chain().tween_callback(label.queue_free)


## `square` beside `lines` under a heading, on the cards' cream, its X up at once.
func raise(title: String, colour: Color, square: Control, lines: Array[Control]) -> void:
	_show([_build(title, colour, square, lines)] as Array[Control])


## `cards` stacked as the banner. Under a pop-up they wait instead, and the latest waiting go up once the
## window is clear (`tick`).
func _show(cards: Array[Control]) -> void:
	if _waits.call():
		for card: Control in _held:
			card.queue_free()
		_held = cards
		return
	close()
	# The banner says more than the toast before it did, and stands where it stood.
	if toast != null:
		toast.queue_free()
	if Settings.animations == Settings.Anim.DEFAULT:
		# Added before the card, so it washes the fight behind it and not the words.
		_wash()
	var stack := UITheme.vbox(STACK_GAP)
	stack.theme = UITheme.theme()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.scale = Vector2(_ui_scale, _ui_scale)
	for card: Control in cards:
		stack.add_child(card)
	head = cards[0].get_meta(HEAD)
	get_parent().add_child(stack)
	panel = stack
	# Placed now, again once the labels have laid out (with the sparks thrown from where it actually
	# landed) and again whenever it settles at another size.
	stack.resized.connect(_place)
	_place()
	_place.call_deferred(Settings.animations == Settings.Anim.DEFAULT)
	if Settings.animations != Settings.Anim.NONE:
		_spring(stack)
	_left = HOLD


## One card of a banner: `square` beside `lines` under `title`, its X putting down only itself.
func _build(title: String, colour: Color, square: Control, lines: Array[Control]) -> PanelContainer:
	var card := _card(false)
	var body := UITheme.vbox(4)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(body)
	var head_row := _row()
	card.set_meta(HEAD, head_row)
	body.add_child(head_row)
	var heading := UITheme.label(title, colour)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(heading)
	var shut := UITheme.button("", "CloseButton", "Close")
	shut.custom_minimum_size = Vector2(UITheme.icon_size("CloseButton"))
	shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shut.pressed.connect(_shut.bind(card))
	head_row.add_child(shut)
	var row := _row()
	body.add_child(row)
	square.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(square)
	var rows := UITheme.vbox(2, WIDTH)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rows)
	for line: Control in lines:
		rows.add_child(line)
	return card


## A card's X: the card gone from its stack, or the whole banner with it the last.
func _shut(card: Control) -> void:
	if panel == null or card.get_parent() != panel or panel.get_child_count() == 1:
		close()
		return
	_unpin()
	if head == card.get_meta(HEAD):
		head = panel.get_child(1).get_meta(HEAD)
	panel.remove_child(card)
	card.queue_free()
	_place.call_deferred()


## The one way a banner goes down: its timer, its X, a press off it once its time is up, another banner.
func close() -> void:
	_unpin()
	if panel == null:
		return
	var card := panel
	panel = null
	head = null
	if Settings.animations == Settings.Anim.NONE:
		card.queue_free()
		return
	var tween := create_tween()
	tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_callback(card.queue_free)


## The banner and the toast both put down: what a camp's pay announced goes with its screen.
func drop() -> void:
	close()
	if toast != null:
		toast.queue_free()


## Under the fight's top column, the one thing the banner must not cover. `spark` throws the puff of
## gold, and only the deferred first placing passes it, so it is never thrown twice.
func _place(spark := false) -> void:
	if panel == null:
		return
	var corner := _hang(panel, _top.call() + GAP)
	if spark:
		Juice.burst(get_parent(), corner + panel.size * _ui_scale / 2.0, Palette.GOLD, 28, 220.0, 3.0, 0.7)


## Under the fight's column, or under the banner when one is up, so the two never overlap.
func _place_toast() -> void:
	if toast == null:
		return
	var top: float = _top.call() + GAP
	if panel != null:
		top = panel.position.y + panel.get_combined_minimum_size().y * _ui_scale + GAP
	_hang(toast, top)


## `card` centred across the window with its top at `top`, and where its corner lands. It springs in
## about its middle, so that is its pivot, and a scaled Control is drawn about its pivot: its corner
## lands `pivot * (scale - 1)` back from `position`.
func _hang(card: Control, top: float) -> Vector2:
	card.size = card.get_combined_minimum_size()
	card.pivot_offset = card.size / 2.0
	var corner := Vector2((get_viewport().get_visible_rect().size.x - card.size.x * _ui_scale) / 2.0, top)
	card.position = corner + card.pivot_offset * (_ui_scale - 1.0)
	return corner


## `scaled` false for a card in the banner's stack, which is scaled whole.
func _card(scaled := true) -> PanelContainer:
	var card := PanelContainer.new()
	card.theme = UITheme.theme()
	card.theme_type_variation = "TextPanel"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if scaled:
		card.scale = Vector2(_ui_scale, _ui_scale)
	return card


func _row(separation := 6) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", separation)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _spring(card: Control) -> void:
	card.scale = Vector2(_ui_scale, _ui_scale) * 1.4
	create_tween().tween_property(card, "scale", Vector2(_ui_scale, _ui_scale), 0.25).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A win's warm wash over the whole window (`Juice.FLASH`).
func _wash() -> void:
	var flash := ColorRect.new()
	flash.color = Juice.FLASH
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_parent().add_child(flash)
	var fade := create_tween()
	fade.tween_property(flash, "modulate:a", 0.0, Juice.FLASH_TIME)
	fade.tween_callback(flash.queue_free)


## A piece as the banner's square. Out of `ItemSlot.GROUP` at once, or the one `ItemCard` finds it
## under the cursor and stands its own card over the banner; a tap pins its card beside it (`press`).
func _square(item: Item) -> ItemSlot:
	var slot := ItemSlot.make(item)
	slot.remove_from_group(ItemSlot.GROUP)
	slot.set_meta(SQUARE, true)
	return slot


func _bounty_face(enemy: String, tier: EnemyRoster.Tier, big: bool) -> Control:
	var frame: Texture2D = null
	if BOUNTY_TIER.has(tier):
		# A boss wears the unique's frame at its fullest crest.
		frame = ItemRarity.frame(BOUNTY_TIER[tier]["frame"], UniqueTable.PEAK)
	return BountyList.portrait_box(enemy, TOAST_BIG_PORTRAIT if big else TOAST_PORTRAIT, frame)


func _bounty_colour(tier: EnemyRoster.Tier) -> Color:
	return BOUNTY_TIER[tier]["colour"] if BOUNTY_TIER.has(tier) else Palette.TEXT


## The nameplate's mark for the tier (`FightHud.TIER_MARK`): a bone skull, or a gilded crown at twice the size.
func _tier_mark(tier: EnemyRoster.Tier) -> TextureRect:
	var boss := tier == EnemyRoster.Tier.BOSS
	var texture: Texture2D = FightHud.TIER_MARK[tier]
	var mark := BountyList.icon(texture, texture.get_width() * (2 if boss else 1))
	mark.modulate = Palette.GOLD if boss else Color.WHITE
	return mark
