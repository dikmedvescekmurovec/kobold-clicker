class_name Comic
extends Control
## A comic over the whole window: the one a first run opens on (`ID`; the user's story, 2026-10-29, rewritten
## 2026-12-11: a knight dies to Gollux, comes back a kobold, and vows to get stronger), or the one the first
## descent does (`REVENGE`), or the one panel after Gollux first runs off (`CHASE`; both the user's, 2026-12-14), or the
## first wall fight does (`WALL`; the user's, 2026-12-16: snow, a shadow, then the wall a page of its own), or the
## first Transcend (`ONE_THING`: he asks to come back human and may keep one piece), or the world after it (`SCALY`:
## reborn, and a kobold in the puddle; both the user's, 2026-12-17). Their
## pictures and where each stands are `Assets/Comic/` and its `comic.json`, written by
## `AI-sprites-generator/build_comic.py`. A press anywhere brings on the next panel, then the next page;
## past the last, `finished`. Across a window a page stands whole, as drawn; held upright
## (taller than wide) a page's panels go down a column as a webtoon's do, at one zoom, scrolled to the
## newest; a page drawn again for that (`tall` in `comic.json`) covers the window instead. A page with no panels is
## its `tall` picture alone: whole across a window, covering one held upright. Skip and Escape (the main scene's)
## let it go whole.

signal finished

## Each comic's name in `comic.json`, and its mark in `inventory.tips`, put there as it is queued (`owed`).
const ID := "intro_comic"
const REVENGE := "revenge_comic"
const CHASE := "chase_comic"
const WALL := "wall_comic"
const ONE_THING := "transcend_comic"
const SCALY := "scaly_comic"
const FOLDER := "res://Assets/Comic/"
const MANIFEST := FOLDER + "comic.json"
## Held upright, in comic pixels: the zoom is the largest whole one that fits `COLUMN` across; a panel
## stands `SIDE` off one edge or the other, turn about, `GAP` under the last, the first `TOP` down, and
## the newest `GAP` over Skip (the phone mock-up the user passed, `comic.py --phone`).
const COLUMN := 216
const SIDE := 6
const GAP := 6
const TOP := 24
## The least of a `tall` picture, in comic pixels down about its middle, that still holds what it is of, where its
## page names none (`tall_needs`: the wall's upright picture is half the height of the chase's).
const TALL_NEEDS := 330
const SCROLL_TIME := 0.3
## How long the comic takes to fade into the game (the user's, 2026-12-11).
const FADE_TIME := 1.0

var _size := Vector2.ZERO
var _pages: Array = []
var _page := 0
## How many of the page's panels are up.
var _shown := 1
var _ui_scale := 1.0
var _ground: ColorRect
var _art: Control
var _skip: Button
## Held upright: how far up the column is scrolled, in window pixels, so the next scroll starts there.
var _scrolled := 0.0


## Whether `inventory` is still owed the comic `story`, never having been shown it: the first run's while no
## body has ever fallen, the descent's while Gollux never has (a transcension keeps both counts), the chase
## whatever he has lost before, since he only ran from 2026-12-14 on, the wall's while none has fallen in any world,
## the first Transcend's while none was ever made, and the world after it only past one that showed `ONE_THING`, so a
## save that transcended before 2026-12-17 is not shown its second half alone.
static func owed(inventory: Inventory, story := ID) -> bool:
	if story in inventory.tips:
		return false
	match story:
		REVENGE:
			return inventory.dungeon_depth == 0
		CHASE:
			return true
		WALL:
			return inventory.walls_ever() == 0
		ONE_THING:
			return int(inventory.tally.get("transcended", 0)) == 0
		SCALY:
			return int(inventory.tally.get("transcended", 0)) > 0 and ONE_THING in inventory.tips
	return inventory.kills == 0


func _init(ui_scale: float, story := ID) -> void:
	_ui_scale = ui_scale
	theme = UITheme.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	_size = Vector2(manifest["size"][0], manifest["size"][1])
	_pages = manifest["stories"][story]
	# The transcension's nebula behind every page (the user's, 2026-12-11).
	_ground = ColorRect.new()
	var nebula := ShaderMaterial.new()
	nebula.shader = TranscendPage.NEBULA
	nebula.set_shader_parameter("pixel", ui_scale)
	nebula.set_shader_parameter("speed", 0.0 if Settings.animations == Settings.Anim.NONE else 1.0)
	_ground.material = nebula
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ground)
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_skip = UITheme.button("Skip", "LightButton", "")
	_skip.scale = Vector2.ONE * ui_scale
	_skip.pressed.connect(finished.emit)
	add_child(_skip)


func _ready() -> void:
	resized.connect(_lay_out.bind(false))
	_lay_out(true)


## A press: the next panel, the next page's first after a page's last, and past the last `finished`.
func advance() -> void:
	if _shown < _panels(_pages[_page]):
		_shown += 1
	elif _page + 1 < _pages.size():
		_page += 1
		_shown = 1
		_scrolled = 0.0
	else:
		finished.emit()
		return
	_lay_out(true)


## How many presses go from the first panel to `finished`.
func presses() -> int:
	var panels := 0
	for page: Dictionary in _pages:
		panels += _panels(page)
	return panels


## A page's presses: its panels, or one for a page that is its upright picture alone.
static func _panels(page: Dictionary) -> int:
	return maxi(1, (page["panels"] as Array).size())


## The whole comic fades into the game; then goes.
func leave() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Settings.animations == Settings.Anim.NONE:
		queue_free()
		return
	_skip.hide()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)


## The page as far as it has come, drawn again whole for the window as it is now; `pop` swells the
## newest panel in.
func _lay_out(pop: bool) -> void:
	var view := get_viewport_rect().size
	# Skip in the bottom-right corner: a page fills the default window to its edges, and its top-right
	# holds a System window; down there it only ever covers ground or light.
	var safe := UITheme.safe_rect(get_viewport())
	_skip.position = (safe.end - (_skip.get_combined_minimum_size() + Vector2.ONE * UITheme.EDGE) * _ui_scale) \
			.round()
	var page: Dictionary = _pages[_page]
	var panels: Array = page["panels"]
	UITheme.clear(_art)
	# Taller than wide, not `UITheme.narrow`: a desktop window stood on end (745x974 at ui_scale 1) is not
	# narrow, and its page fit only at 1x, 23 px short of 2x; the column there stands at 3x.
	var upright := view.y > view.x
	var column := maxf(1.0, floorf(view.x / COLUMN))
	var zoom := maxf(1.0, floorf(minf(view.x / _size.x, view.y / _size.y)))
	var origin := ((view - _size * zoom) / 2.0).round()
	var scroll := 0.0
	if page.has("tall") and (upright or panels.is_empty()):
		var tall: Vector2 = load(FOLDER + page["tall"]).get_size()
		var cover := ceilf(maxf(view.x / tall.x, view.y / tall.y))
		# In a window near square the picture would be cut off: there the page stands whole, as across one, and a
		# page with no panels stands its picture whole, at the largest zoom that fits.
		var covers := upright and view.y / cover >= float(page.get("tall_needs", TALL_NEEDS))
		if covers or panels.is_empty():
			var at_zoom := cover if covers else maxf(1.0, floorf(minf(view.x / tall.x, view.y / tall.y)))
			_art.position = Vector2.ZERO
			_scrolled = 0.0
			_picture(page["tall"], ((view - tall * at_zoom) / 2.0).round(), at_zoom, pop)
			return
		upright = false
	if upright:
		zoom = column
		origin = Vector2.ZERO
		var across := view.x / zoom
		var y := float(TOP)
		for i in _shown:
			var own: Vector2 = load(FOLDER + panels[i]["file"]).get_size()
			var at := Vector2(float(SIDE) if i % 2 == 0 else across - SIDE - own.x, y)
			_picture(panels[i]["file"], (at * zoom).round(), zoom, pop and i == _shown - 1)
			y += own.y + GAP
		scroll = maxf(0.0, y * zoom - _skip.position.y)
	else:
		for i in _shown:
			_picture(panels[i]["file"], Vector2(panels[i]["at"][0], panels[i]["at"][1]) * zoom, zoom,
					pop and i == _shown - 1)
	_art.position = origin - Vector2(0.0, _scrolled)
	if scroll != _scrolled and pop and Settings.animations != Settings.Anim.NONE:
		_art.create_tween().tween_property(_art, "position:y", origin.y - scroll, SCROLL_TIME) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_art.position.y = origin.y - scroll
	_scrolled = scroll


## One of the comic's pictures under `_art`, its top-left at `at`, `zoom` times its size, swelling in
## about its middle if `pop`.
func _picture(file: String, at: Vector2, zoom: float, pop: bool) -> void:
	var picture := TextureRect.new()
	picture.texture = load(FOLDER + file)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = picture.texture.get_size()
	picture.pivot_offset = picture.size / 2.0
	# Scaled about its middle, a Control is drawn `pivot * (scale - 1)` up and left of its position.
	picture.position = at + picture.pivot_offset * (zoom - 1.0)
	_art.add_child(picture)
	if pop:
		Juice.pop_in(picture, zoom)
	else:
		picture.scale = Vector2.ONE * zoom


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
