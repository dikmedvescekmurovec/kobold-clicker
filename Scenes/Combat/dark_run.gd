class_name DarkRun
extends CanvasLayer
## The Nightwalkers' Auto-chart on screen (the user's, 2026-12-09): the transcension's nebula over
## everything, what the run has won so far and one button. The fights go on underneath as ever, hidden and
## silent (`CombatScene.dark`); this only counts what each hands over (`watch`). It owns no rules: the main
## scene runs the run, says when it has ended (`end`) and takes the screen away once it has stopped.

## Terminate, or Collect once the run has ended: the main scene stops the run at the next moment it can.
signal left

## Over the pages, cards, banners and tips on 3: nothing of the map or a fight shows through.
const LAYER := 4
## The table's width, in panel pixels, so a number growing does not move the rest.
const WIDTH := 120.0

var tiles := 0
var items := 0
var orbs := 0
var gold := 0.0
var xp := 0
## Pressed: the run stops at the first moment it can (`main_scene._process`).
var quitting := false
## The run stopped by itself, and the button says Collect.
var ended := false

var _ui_scale := 2.0
var _box: VBoxContainer
## The figures, in the table's order.
var _values: Array[Label] = []
var _button: Button
## The effects' bus while this has it muted, -1 otherwise: only the song plays (the user's, 2026-12-09).
var _muted := -1


func _init(ui_scale: float) -> void:
	_ui_scale = ui_scale
	layer = LAYER
	var sky := ColorRect.new()
	var nebula := ShaderMaterial.new()
	nebula.shader = TranscendPage.NEBULA
	nebula.set_shader_parameter("pixel", ui_scale)
	nebula.set_shader_parameter("speed", 0.0 if Settings.animations == Settings.Anim.NONE else 1.0)
	sky.material = nebula
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Every press ends here (the user's: a tap does nothing), so none reaches the hidden fight or the map.
	sky.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sky)

	_box = UITheme.vbox(12)
	_box.theme = UITheme.theme()
	_box.scale = Vector2(ui_scale, ui_scale)
	add_child(_box)
	var table := GridContainer.new()
	table.columns = 2
	table.custom_minimum_size.x = WIDTH
	table.add_theme_constant_override("h_separation", 12)
	_box.add_child(table)
	for named: String in ["Tiles", "Items", "Orbs", "Gold", "Experience"]:
		table.add_child(FightHud.hud_label(named, Palette.BONE))
		var value := FightHud.hud_label("", Palette.BONE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(value)
		_values.append(value)
	_button = UITheme.button("Terminate", "LightButton", "")
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(_on_pressed)
	_box.add_child(_button)
	_show()


func _enter_tree() -> void:
	var bus := AudioServer.get_bus_index(Settings.SFX_BUS)
	if bus != -1 and not AudioServer.is_bus_mute(bus):
		_muted = bus
		AudioServer.set_bus_mute(bus, true)


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()


## The effects back as the settings have them, however the screen went: closed, or the game with it.
func _exit_tree() -> void:
	if _muted != -1:
		_muted = -1
		Settings.apply_audio()


## Counts what `scene`'s fight hands over as it lands, and a win as a tile.
func watch(scene: CombatScene) -> void:
	scene.loot_kept.connect(func(_index: int, _item: Item) -> void:
		items += 1
		_show())
	scene.orb_gained.connect(func(_orb: String) -> void:
		orbs += 1
		_show())
	scene.gold_gained.connect(func(amount: float) -> void:
		gold += amount
		_show())
	scene.xp_gained.connect(func(amount: int) -> void:
		xp += amount
		_show())
	scene.finished.connect(func(won: bool) -> void:
		if won:
			tiles += 1
			_show())


## The run has stopped by itself (its fights spent, a loss, a full bag, no node left to reach).
func end() -> void:
	ended = true
	_button.text = "Collect"
	_button.disabled = false
	_layout.call_deferred()


## Terminate pressed with a fight going on, which is fought out before the run stops (the user's, 2026-12-09).
func finishing() -> void:
	_button.text = "Finishing up fight"
	_button.disabled = true
	_layout.call_deferred()


func _show() -> void:
	var shown := [str(tiles), str(items), str(orbs), BigNumber.format(gold), str(xp)]
	for i in _values.size():
		_values[i].text = shown[i]


func _layout() -> void:
	_box.size = _box.get_combined_minimum_size()
	_box.position = ((Vector2(get_viewport().get_visible_rect().size) - _box.size * _ui_scale) / 2.0).round()


func _on_pressed() -> void:
	quitting = true
	left.emit()
