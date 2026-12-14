class_name CloudLoading
extends Control
## Over the whole window while the cloud's save comes down (`Cloud.loading`) and until the scene it
## reloads takes its place: nothing under it can be pressed, by the mouse or by a key, so nothing is
## played that the download is about to write over. Its own holder for `Juice.popup`.

const WIDTH := 120.0
const TEXT := "Loading..."
## A dot of `TEXT` at a time.
const DOT_EVERY := 0.3

var _ui_scale: float


func _init(ui_scale: float) -> void:
	_ui_scale = ui_scale
	theme = UITheme.theme()


func _ready() -> void:
	var panel := UITheme.titled_panel("Cloud save", "", Callable())
	add_child(panel)
	var label := UITheme.label(TEXT)
	label.custom_minimum_size.x = WIDTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Hidden letters keep their room, so the words stand still as the dots come and go.
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	UITheme.body_of(panel).add_child(label)
	var timer := Timer.new()
	timer.wait_time = DOT_EVERY
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var words := TEXT.length() - 3
		var shown := label.visible_characters if label.visible_characters >= 0 else TEXT.length()
		label.visible_characters = words + (shown - words + 1) % 4)
	add_child(timer)
	Juice.popup(self, panel, _ui_scale)


## As `CloudQuestion` takes every key.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()
