class_name HexTileset
extends RefCounted
## The generated sheet's environment tiles as the interface's terrain swatches (`env_icon`). The hex map's
## TileSet it once built went with the hex map (2026-11-06): the chart's ground reads the sheet in a shader.

const SHEET_JSON := SheetMeta.SHEET_JSON
## The terrain swatch the interface shows for an environment: a pointy-top hexagon a quarter of the map
## tile's 56x64, each row's width from the point down, ringed one pixel in the slot brown every card is
## framed in (the user's pick of four, 2026-10-01: the light lands kept apart from the cream they stand on).
const ENV_HEX_ROWS := [2, 6, 10, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 10, 6, 2]
const ENV_HEX_EDGE := Palette.SLOT_TAN_DK
## A terrain's name where its key capitalised is not a word for land.
const TERRAIN_NAMES := {"grass": "Grassland", "dirt": "Barrens"}

var tile_size: Vector2i
var _coords: Dictionary[String, Vector2i] = {}
var _sheet_path: String
var _sheet_image: Image
var _env_icons: Dictionary[String, Texture2D] = {}


func _init() -> void:
	var meta := SheetMeta.meta()
	tile_size = Vector2i(int(meta["tile_size"][0]), int(meta["tile_size"][1]))
	_sheet_path = SHEET_JSON.get_base_dir().path_join(meta["image"])
	for entry: Dictionary in SheetMeta.data()["tiles"]:
		_coords[entry["name"]] = Vector2i(int(entry["col"]), int(entry["row"]))


func atlas_coords(tile_name: String) -> Vector2i:
	if not _coords.has(tile_name):
		push_error("Unknown tile: " + tile_name)
		return Vector2i(-1, -1)
	return _coords[tile_name]


func env_icon(env: String) -> TextureRect:
	if not _env_icons.has(env):
		_env_icons[env] = _env_hex(env)
	var icon := TextureRect.new()
	icon.texture = _env_icons[env]
	icon.custom_minimum_size = _env_icons[env].get_size()
	return icon


## What the interface calls an environment: the tile panel's row and a swatch's tooltip.
static func env_name(env: String) -> String:
	return str(TERRAIN_NAMES.get(env, env.capitalize()))


## The hexagon itself, its edge one pixel outside it all round.
func _env_hex(env: String) -> Texture2D:
	var sheet := _sheet()
	var hex := Vector2i(ENV_HEX_ROWS.max(), ENV_HEX_ROWS.size())
	@warning_ignore("integer_division")  # 56 less 14 and 64 less 16 are both even, so the cut is centred
	var origin := atlas_coords("env_%s_v1" % env) * tile_size + (tile_size - hex) / 2
	var swatch := Image.create(hex.x + 2, hex.y + 2, false, Image.FORMAT_RGBA8)
	for y in swatch.get_height():
		for x in swatch.get_width():
			if _in_hex(x - 1, y - 1):
				swatch.set_pixel(x, y, sheet.get_pixelv(origin + Vector2i(x - 1, y - 1)))
			elif _in_hex(x, y - 1) or _in_hex(x - 2, y - 1) or _in_hex(x - 1, y) or _in_hex(x - 1, y - 2):
				swatch.set_pixel(x, y, ENV_HEX_EDGE)
	return ImageTexture.create_from_image(swatch)


## Whether (x, y) of the hexagon's own box is inside it.
static func _in_hex(x: int, y: int) -> bool:
	if y < 0 or y >= ENV_HEX_ROWS.size():
		return false
	var width: int = ENV_HEX_ROWS[y]
	@warning_ignore("integer_division")
	var from: int = (int(ENV_HEX_ROWS.max()) - width) / 2
	return x >= from and x < from + width



## The sheet's pixels, read once: the source PNG where it is (it reads under --headless too), else the imported
## texture's, since an export carries only that and the tile panel's swatches failed on the web without it.
func _sheet() -> Image:
	if _sheet_image == null:
		if FileAccess.file_exists(_sheet_path):
			_sheet_image = Image.load_from_file(_sheet_path)
		else:
			_sheet_image = (load(_sheet_path) as Texture2D).get_image()
		if _sheet_image.is_compressed():
			_sheet_image.decompress()
	return _sheet_image
