class_name BountyRewards
extends Node
## What a town's bounty board hands over, each a titled panel named "Panel" in a screen-wide catch, so
## the town under it cannot be pressed: what a claimed bounty paid (`show_paid`) and a cleared board's
## three options (`show_choice`). A child of the character's layer, where the catches go too.

## A reward option's column and the gap between two plates, in panel pixels: three plates and two gaps
## fit the narrowest window's 324. The middle plate stands `PLATE_LIFT` higher than the others.
const CHOICE_WIDTH := 86.0
const CHOICE_GAP := 3
const PLATE_LIFT := 6

## A cleared board's reward is dressed by the tier cleared, an entry each (the user's pick, 2026-11-05):
## the chest, the shade over the world and the light behind the plates, a glow until the last tier's rays.
## The sheet's rows go in pairs, closed then opening, 48 x 32 a frame.
const CHEST_SHEET := preload("res://Assets/Chests/Chests.png")
const CHEST_CELL := Vector2i(48, 32)
## Where a chest stands in its opening row's first frames, shut and lid up alike.
const CHEST_USED := Rect2i(2, 9, 30, 23)
const CHEST_SCALE := 2
## How far down the chest its light starts.
const MOUTH := 0.55
const SHADE := [Color("131313", 0.45), Color("131313", 0.55), Color("0e071b", 0.65)]
const LIGHT := [[Color("8a4836"), Color("bf6f4a")], [Color("424c6e"), Color("657392"), Color("92a1b9")],
		[Color("c64524"), Color("ed7614"), Color("ffa214"), Color("ffc825")]]
const LIGHT_REACH := [44, 58, 265]
const RAY_TIER := 2
const RAYS := 10
const RAY_WIDTH := 0.28
const RAY_CONE := deg_to_rad(82.0)
const MOTES := 24
const CHEST_SOUND := [preload("res://Sounds/Sfx/item_drop.ogg"), preload("res://Sounds/Sfx/jewel_drop.ogg"),
		preload("res://Sounds/Sfx/unique_drop.ogg")]
const SPARKS := [10, 18, 30]
const BAYER := [0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0]
## The chest opening: the lid goes up, the light comes on, the plates rise out one after another.
const LID_DELAY := 0.3
const LID_TIME := 0.18
const LIGHT_TIME := 0.3
const RISE_DELAY := 0.45
const RISE_STEP := 0.12
const RISE_TIME := 0.24
const RISEN_AT := 0.1

## One bitmap a tier, painted once: the rays are worth keeping.
static var _lights := {}

## The options are up: where the smith speaks over them the first time (`first_board_cleared`).
signal choice_shown

## A claim's verdict, up until Collect; null otherwise.
var paid: Control
## A cleared board's options, up until one is taken or they are put away; null otherwise.
var choice: Control

var _town: TownPage
## Lifted back over each catch with the tooltips: they share the layer, and a later child draws over.
var _item_card: ItemCard
var _ui_scale: float
## The chest is still opening: a press only hurries it, so no Take is pressed on a plate not yet seen.
var _rising := false
var _opening: Tween
var _mouth := Vector2.ZERO


func _init(town: TownPage, item_card: ItemCard, ui_scale: float) -> void:
	_town = town
	_item_card = item_card
	_ui_scale = ui_scale


## What a bounty paid, laid out and arriving as a fight's verdict does. It is paid already: Collect only
## puts the panel away, so a game closed under it loses nothing.
func show_paid(enemy: String, gold: float, xp: int, orbs: Dictionary, piece: Item) -> void:
	close_paid()
	paid = _catch("Bounty claimed", Callable())
	var panel := paid.get_node("Panel") as VBoxContainer
	var body := UITheme.body_of(panel)
	body.add_theme_constant_override("separation", 8)
	var whom := UITheme.label(enemy)
	whom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(whom)
	var sums := HBoxContainer.new()
	sums.add_theme_constant_override("separation", 10)
	sums.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(sums)
	sums.add_child(_sum(_mark(Coins.icon(), Vector2.ONE * Coins.SIZE), gold))
	if xp > 0:
		sums.add_child(_sum(_mark(CombatScene.XP_GEM,
				CombatScene.XP_GEM.get_size() * CombatScene.XP_GEM_SCALE), float(xp)))
	var drops := DropsView.new()
	body.add_child(drops)
	var found: Array[Item] = []
	if piece != null:
		found.append(piece)
	drops.fill(found, orbs)
	var collect := UITheme.button("Collect", "LightButton", "Put it all away")
	collect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	collect.pressed.connect(leave_paid)
	body.add_child(collect)
	drops.resized_contents.connect(_centre.bind(panel))
	_arrive(paid, drops.pieces())


## Collect and Escape: the panel shrinks away, and a board the claim cleared puts up its reward.
func leave_paid() -> void:
	if paid != null:
		Juice.pop_out(paid.get_node("Panel"), func() -> void:
			close_paid()
			show_choice(_town.just_cleared))


func close_paid() -> void:
	if paid != null:
		paid.queue_free()
		paid = null


## A cleared board's reward: no panel, its options as plates over the open chest of the tier cleared, and
## Skip under it. One is taken and the rest go; Skip lets all three go (the user's, 2026-11-05), and Escape
## puts them away, to come back from the board's Reward (`TownPage.choice_asked`). With `opening`, the
## chest opens first: a fresh clear's.
func show_choice(opening := false) -> void:
	close_choice()
	var offered := _town.pending_choice() if _town.visible else []
	if offered.is_empty():
		return
	var at: int = _town.pending_tier() - 1
	choice = _cover()
	var backdrop := Control.new()
	backdrop.name = "Backdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	choice.add_child(backdrop)
	var shade := ColorRect.new()
	shade.color = SHADE[at]
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(shade)
	var light := TextureRect.new()
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.texture = _light_of(at)
	light.size = light.texture.get_size() * _ui_scale
	backdrop.add_child(light)

	var panel := UITheme.vbox(4)
	# Named: `leave_choice` shrinks it away, as it does a titled panel.
	panel.name = "Panel"
	choice.add_child(panel)
	var plates := HBoxContainer.new()
	plates.add_theme_constant_override("separation", CHOICE_GAP)
	plates.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(plates)
	for i in offered.size():
		var lift := MarginContainer.new()
		lift.add_theme_constant_override("margin_top" if i != 1 else "margin_bottom", PLATE_LIFT)
		plates.add_child(lift)
		var plate := PanelContainer.new()
		plate.theme_type_variation = "TextPanel"
		plate.add_child(_choice_card(i, offered[i]))
		lift.add_child(plate)
	# A holder, since the lid pops and a container would set its scale back.
	var chest := Control.new()
	chest.custom_minimum_size = Vector2(CHEST_USED.size * CHEST_SCALE)
	chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(chest)
	var lid := TextureRect.new()
	lid.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lid.texture = _chest_frame(at, true)
	lid.size = chest.custom_minimum_size
	chest.add_child(lid)
	var skip := UITheme.button("Skip", "WoodButton", "")
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_on_choice_skipped)
	panel.add_child(skip)

	choice.gui_input.connect(_on_choice_input)
	var stand := _stand_choice.bind(panel, chest, light, at)
	panel.resized.connect(stand)
	choice.resized.connect(stand)
	Juice.pop_in(panel, _ui_scale)
	stand.call()
	_rising = opening
	if opening and Settings.animations != Settings.Anim.NONE:
		# Hidden now, since the plates' places are only known a frame from now.
		lid.texture = _chest_frame(at, false)
		light.modulate.a = 0.0
		for lift: Control in plates.get_children():
			lift.get_child(0).modulate.a = 0.0
	_raise_choice(choice, panel, plates, chest, lid, light, at, opening)
	choice_shown.emit()


func _raise_choice(catch: Control, panel: Control, plates: Control, chest: Control, lid: TextureRect,
		light: Control, at: int, opening: bool) -> void:
	await get_tree().process_frame
	if not is_instance_valid(catch) or catch != choice:
		return
	_stand_choice(panel, chest, light, at)
	if not opening:
		return
	if Settings.animations == Settings.Anim.NONE:
		_rising = false
		Juice.sound(CHEST_SOUND[at])
		return
	var tween := catch.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	_opening = tween
	lid.pivot_offset = Vector2(lid.size.x / 2.0, lid.size.y)
	tween.tween_callback(_lid_up.bind(lid, at)).set_delay(LID_DELAY)
	tween.tween_property(lid, "scale", Vector2.ONE, LID_TIME).from(Vector2.ONE * 1.2).set_delay(LID_DELAY) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(light, "modulate:a", 1.0, LIGHT_TIME).set_delay(LID_DELAY)
	var mouth := chest.position + chest.size * Vector2(0.5, MOUTH)
	var count := plates.get_child_count()
	for i in count:
		var lift := plates.get_child(i) as Control
		var plate := lift.get_child(0) as Control
		plate.pivot_offset = plate.size / 2.0
		var from := mouth - plates.position - lift.position - plate.size / 2.0
		tween.tween_method(_rise.bind(plate, from, plate.position), 0.0, 1.0, RISE_TIME) \
				.set_delay(LID_DELAY + RISE_DELAY + RISE_STEP * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _rising = false) \
			.set_delay(LID_DELAY + RISE_DELAY + RISE_STEP * (count - 1) + RISE_TIME + RISEN_AT)


func _lid_up(lid: TextureRect, at: int) -> void:
	lid.texture = _chest_frame(at, true)
	Juice.sound(CHEST_SOUND[at])
	if Settings.animations == Settings.Anim.DEFAULT:
		var ramp: Array = LIGHT[at]
		Juice.burst(choice, _mouth, ramp[-1], SPARKS[at], 70.0 * _ui_scale, 2.0 * _ui_scale, 0.6, 100.0 * _ui_scale)


func _rise(share: float, plate: Control, from: Vector2, home: Vector2) -> void:
	plate.modulate.a = 1.0
	plate.position = from.lerp(home, share)
	plate.scale = Vector2.ONE * lerpf(0.4, 1.0, share)


## The panel in the middle of the window, and the light on the chest's mouth wherever that leaves it.
func _stand_choice(panel: Control, chest: Control, light: Control, at: int) -> void:
	_centre(panel)
	var top_left := panel.position + panel.pivot_offset * (1.0 - _ui_scale)
	_mouth = top_left + (chest.position + chest.size * Vector2(0.5, MOUTH)) * _ui_scale
	light.position = (_mouth - Vector2.ONE * int(LIGHT_REACH[at]) * _ui_scale).round()


func _on_choice_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_hurry()


## The chest open and every plate where it stands, at once.
func _hurry() -> void:
	if _opening != null and _opening.is_valid():
		_opening.custom_step(10.0)


## Option `index`: its square (a piece opens its card under the cursor, as anywhere), its name and Take.
func _choice_card(index: int, option: Dictionary) -> VBoxContainer:
	var piece: Item = option.get(BountyBoard.CHOICE_ITEM)
	var card := UITheme.vbox(6, CHOICE_WIDTH)
	var square: Control
	var called: Label
	if piece != null:
		square = ItemSlot.make(piece)
		called = UITheme.label(piece.display_name(), piece.text_color(), true)
	elif option.has(BountyBoard.CHOICE_GOLD):
		square = _pile_square(Coins.icon())
		called = _pile_name("%s gold", option[BountyBoard.CHOICE_GOLD])
	elif option.has(BountyBoard.CHOICE_XP):
		square = _pile_square(BountyList.XP_GEM)
		called = _pile_name("%s experience", option[BountyBoard.CHOICE_XP])
	else:
		var orb := str(option[BountyBoard.CHOICE_ORB])
		square = OrbSlot.make(orb, int(option[BountyBoard.CHOICE_COUNT]), true, false, ItemSlot.SIDE)
		# Read, not pressed: Take is what takes it.
		Cursors.wear(square, Cursors.ARROW)
		square.tooltip_text = OrbTable.describe(orb)
		# A tap says what it is, as a piece's tap brings its card (the user's, 2026-12-08).
		square.set_meta(TipCard.NOW, true)
		called = UITheme.label(orb, Palette.TEXT, true)
	square.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(square)
	called.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.custom_minimum_size.x = CHOICE_WIDTH
	# The names wrap to different heights, and the three Takes still stand on one line.
	called.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(called)
	var take := UITheme.button("Take", "SmallGoButton", "Take this one")
	take.pressed.connect(_on_choice_taken.bind(index))
	card.add_child(take)
	return card


func _on_choice_taken(index: int) -> void:
	# A plate still rising is not chosen yet; and with another clear's waiting behind this one, a second
	# press as the first shrinks away would take from that.
	if _rising:
		_hurry()
	elif not Juice.leaving(choice.get_node("Panel")) and _town.take_choice(index):
		leave_choice()


## Lost for good, so a press still hurrying the chest, or a double-clicked Collect landing here, is no answer.
func _on_choice_skipped() -> void:
	if _rising:
		_hurry()
	elif not Juice.leaving(choice.get_node("Panel")):
		_town.forfeit_choice()
		leave_choice()


## Take, Skip and Escape: the plates shrink away and the shade and the light fade. Put away by Escape, the
## options wait in the town's drawer.
func leave_choice() -> void:
	if choice == null or Juice.leaving(choice.get_node("Panel")):
		return
	if Settings.animations != Settings.Anim.NONE:
		var backdrop := choice.get_node("Backdrop") as Control
		backdrop.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS) \
				.tween_property(backdrop, "modulate:a", 0.0, Juice.LEAVE_TIME)
	Juice.pop_out(choice.get_node("Panel"), close_choice)


func close_choice() -> void:
	_rising = false
	_opening = null
	if choice != null:
		choice.queue_free()
		choice = null


static func _chest_frame(at: int, open: bool) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = CHEST_SHEET
	var cell := Vector2i(1 if open else 0, 1 + at * 2) * CHEST_CELL
	frame.region = Rect2(cell + CHEST_USED.position, CHEST_USED.size)
	return frame


## The light behind a tier's chest, dithered out towards its reach in interface pixels: its mouth is
## `LIGHT_REACH` in from the bitmap's left and top. A round glow; rays up from the mouth at `RAY_TIER`,
## symmetrical about straight up, with a few motes in them.
static func _light_of(at: int) -> ImageTexture:
	if _lights.has(at):
		return _lights[at]
	var reach: int = LIGHT_REACH[at]
	var ramp: Array = LIGHT[at]
	var rays := at == RAY_TIER
	var image := Image.create(reach * 2, reach if rays else reach * 2, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var off := Vector2(x - reach, y - reach)
			var far := off.length()
			if far >= reach or (rays and not _in_ray(off)):
				continue
			var shade: float = (1.0 - far / reach) * ramp.size() + float(BAYER[(y % 4) * 4 + x % 4]) / 16.0 - 0.5
			if shade >= 0.0:
				image.set_pixel(x, y, ramp[clampi(int(shade), 0, ramp.size() - 1)])
	if rays:
		var rng := RandomNumberGenerator.new()
		rng.seed = reach
		for i in MOTES:
			image.set_pixel(rng.randi_range(0, image.get_width() - 1), rng.randi_range(0, image.get_height() - 1),
					ramp[-1])
	_lights[at] = ImageTexture.create_from_image(image)
	return _lights[at]


static func _in_ray(off: Vector2) -> bool:
	var turn := off.angle_to(Vector2.UP)
	return cos(turn * RAYS) >= 1.0 - 2.0 * RAY_WIDTH and absf(roundf(turn * RAYS / TAU) * TAU / RAYS) <= RAY_CONE


## A screen-wide catch on the layer, a titled panel named "Panel" in it (`close` its X; none where it
## is empty): a claim's verdict.
func _catch(title: String, close: Callable) -> Control:
	var catch := _cover()
	var panel := UITheme.titled_panel(title, "", close)
	# Named, because the win's wash goes in under it and it is no longer the first child.
	panel.name = "Panel"
	catch.add_child(panel)
	return catch


## The screen-wide catch alone, under the item card and the tooltips.
func _cover() -> Control:
	var layer := get_parent()
	var catch := Control.new()
	catch.theme = UITheme.theme()
	catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	catch.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(catch)
	layer.move_child(_item_card, -1)
	for card: Node in layer.get_children():
		if card is TipCard:
			layer.move_child(card, -1)
	return catch


## `catch`'s panel arriving as a fight's verdict does: popped in and `pieces` revealed at once (what
## the caller does next still runs before the frame's wait), then centred and washed.
func _arrive(catch: Control, pieces: Array) -> void:
	var panel := catch.get_node("Panel") as Control
	panel.resized.connect(_centre.bind(panel))
	Juice.pop_in(panel, _ui_scale)
	Juice.reveal(pieces)
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	_centre(panel)
	Juice.celebrate(catch, panel, _ui_scale, (panel.get_child(0) as Control).size.y)


func _centre(panel: Control) -> void:
	Juice.centre(panel, get_viewport().get_visible_rect().size)


func _mark(picture: Texture2D, side: Vector2) -> TextureRect:
	var mark := TextureRect.new()
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.texture = picture
	mark.custom_minimum_size = side
	return mark


## One of the claim's sums: a mark and a bare number, counted up once it is shown.
func _sum(mark: TextureRect, amount: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(mark)
	var figure := UITheme.label()
	row.add_child(figure)
	# The coin spins while it counts; the gem is not a coin.
	figure.ready.connect(func() -> void:
		Juice.count_up(figure, amount, mark if mark.texture == Coins.icon() else null))
	return row


## A pile of gold or experience as a square: its mark on a plain socket at the largest whole scale the
## icon's room takes, so a pixel stays square (the coin at 2x, the gem at 5x).
static func _pile_square(mark: Texture2D) -> ItemSlot:
	var square := ItemSlot.teaser(mark, ItemRarity.Rarity.COMMON, 0, "")
	var icon := square.get_child(0) as TextureRect
	icon.size = mark.get_size() * floorf(ItemSlot.ICON / mark.get_size().x)
	icon.position = (square.custom_minimum_size - icon.size) / 2.0
	return square


static func _pile_name(words: String, amount: Variant) -> Label:
	return UITheme.label(words % BigNumber.format(float(amount)), Palette.TEXT, true)
