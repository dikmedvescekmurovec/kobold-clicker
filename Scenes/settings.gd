class_name Settings
extends RefCounted
## What the player has chosen about the game rather than done in it. Static, because everything that
## reads it (`Juice`, `CombatScene`, `ItemDetails`) is asked from somewhere different and none of them
## owns it.
##
## Its own file rather than a corner of the inventory's, so Reset -- which deletes the saves -- leaves
## it alone. Not a save either: a file that cannot be read means the defaults, and nothing is refused.

const SAVE_PATH := "user://settings.cfg"
const SECTION := "settings"
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
## How far every sound effect sits under its file's own level: the files hold how loud each is beside
## the others (`tools/sound_levels.py`), and this is how loud they all are beside the music.
const SFX_DB := -6.0

## How much a fight throws about. LOW is one coin and one gem a body, numbers that do not pop, and no
## shake or freeze; NONE throws and writes nothing at all, and what was earned still reaches its counter.
enum Anim { NONE, LOW, DEFAULT }

## How loud the music and the sound effects are, 0 to 1 in `VOLUME_STEP`s; 0 is silent. A file from
## before there were volumes held only whether each was on, which reads as all or nothing.
static var music_volume := 1.0
static var sfx_volume := 1.0
const VOLUME_STEP := 0.1
static var animations := Anim.DEFAULT
## Whether the screen shakes on a heavy blow, apart from the animations: shaking is what some players
## cannot watch while they still want the coins and the numbers. Shaking needs Default as well.
static var shake := true
## Whether the cloud's balancing history hears of this device's play (the user's, 2026-12-15): off, a signed-in
## upload asks the server to keep none of it, and a player who is not signed in sends nothing (`Cloud`).
static var share_stats := true
## Whether a desktop window fills the screen (`apply_window`). Nothing on a phone or the web asks it.
static var fullscreen := false
## Whether body text is set a size up (`UITheme.small_size`); the names and headings stay as they are.
static var large_text := false
## Whether a modifier's line carries the band it rolled in: "+14(8-20)% increased Damage". On by default (the
## user's, 2026-12-08).
static var item_details := true
## Whether the skill tree shows every empty slot during a run, not only while a node is held: the toggle at the
## tree's top right (the user's, 2026-12-11). The black screen shows them always.
static var tree_slots := true
## Whether the skill tree's rows stand flush, no indents: the toggle beside `tree_slots`' (the user's, 2026-12-11).
static var tree_flat := false
## Whether a level's points go into the skill tree by themselves once the seventh wall has fallen
## (`Inventory.add_xp`): the toggle left of those two (the user's, 2026-12-14).
static var tree_auto := true
## What Sell all and the bin do with a unique among the handful: ask (the second question, whose tick
## writes the answer given here), sell it with the rest, or leave it in the bag.
enum Uniques { ASK, SELL, KEEP }
static var uniques := Uniques.ASK
## The loot filter, the sixth wall's unlock (`WallUnlocks.FILTER`): what a find must be to be kept, the
## rest left behind as it drops (`Inventory.leaves_behind`). The least rarity (`ItemRarity.Rarity`'s
## order: 0 keeps every one), the least material (0 keeps every one; a kind with one material, the
## jewellery, has none to fall short), how many item levels under its land's own a find may be
## (`FILTER_BELOW_ANY` keeps every one; relative, so it holds as the land deepens, the user's 2026-12-09) and
## whether only an ascended piece (+1 or more) is kept. The old fixed least level (`filter_level`) is not read.
const FILTER_BELOW_ANY := 20
static var filter_rarity := 0
static var filter_material := 0
static var filter_below := FILTER_BELOW_ANY
static var filter_ascended := false
## The dev switches, down to `wall_hp`. Each is read through its function below (`show_all_uniques()`
## and the rest), which a release build answers no to whatever the file says.
## The collection log draws every unique as found, and its trophy is there from the start.
static var all_uniques := false
## Every chest on the map is drawn, fog or not.
static var all_chests := false
## Every lair's boss and its trail are drawn on the map, fog or not.
static var all_bosses := false
## A unique or a base whose icon was replaced wears the one it had before (`UniqueTable.OLD_ROOT`,
## `LootTable.OLD_ROOT`), to compare the two in the bag.
static var old_icons := false
## Every settlement offers every counter (`TownServices.show_all`). On by default, so
## `show_all_services()` also answers no off the player's own settings file: the tests and the
## screenshot scripts still see what a town of each tier really has.
static var all_services := true
## A body drops one find a time in three, every rarity from common to unique as likely
## (`Encounter.even_loot`).
static var even_loot := false
## The fortuneteller offers the banishing however few uniques are unlocked (`FortuneTeller.BANISH_FROM`).
static var banish_now := false
## The loadout buttons stand over both dolls whatever walls are down (`WallUnlocks.LOADOUTS`, `BagPage._has_loadouts`).
static var loadouts_now := false
## The health an ordinary body has on the first ring of each circle of land, by how many walls stand
## inside it (`Encounter.walls_inside`): inside the first wall, between the first and second, between
## the second and third. 0 is the formula's own; every body in the circle scales with it
## (`Encounter.hp_tuning`), and land further out never does. Read through `hp_base()`.
static var wall_hp: Array = [0.0, 0.0, 0.0]
## The newest `CHANGELOG.md` version already shown (`main_scene._show_changelog`). Here rather than in
## the save so a Reset does not show it again, and a browser's settings file is that player's.
static var changelog_seen := ""
## Where the file is. Empty means nowhere: nothing is read and nothing written, which is what every
## test and screenshot script gets, because the main scene only sets it on the player's own save.
static var path := ""


static func load_settings() -> void:
	var file := ConfigFile.new()
	if path.is_empty() or file.load(path) != OK:
		return
	music_volume = _volume(file, "music_volume", "music", music_volume)
	sfx_volume = _volume(file, "sfx_volume", "sfx", sfx_volume)
	shake = bool(file.get_value(SECTION, "shake", shake))
	share_stats = bool(file.get_value(SECTION, "share_stats", share_stats))
	fullscreen = bool(file.get_value(SECTION, "fullscreen", fullscreen))
	animations = clampi(int(file.get_value(SECTION, "animations", animations)), Anim.NONE, Anim.DEFAULT) as Anim
	large_text = bool(file.get_value(SECTION, "large_text", large_text))
	item_details = bool(file.get_value(SECTION, "item_details", item_details))
	tree_slots = bool(file.get_value(SECTION, "tree_slots", tree_slots))
	tree_flat = bool(file.get_value(SECTION, "tree_flat", tree_flat))
	tree_auto = bool(file.get_value(SECTION, "tree_auto", tree_auto))
	uniques = clampi(int(file.get_value(SECTION, "uniques", uniques)), Uniques.ASK, Uniques.KEEP) as Uniques
	filter_rarity = maxi(0, int(file.get_value(SECTION, "filter_rarity", filter_rarity)))
	filter_material = maxi(0, int(file.get_value(SECTION, "filter_material", filter_material)))
	filter_below = clampi(int(file.get_value(SECTION, "filter_below", filter_below)), 0, FILTER_BELOW_ANY)
	filter_ascended = bool(file.get_value(SECTION, "filter_ascended", filter_ascended))
	all_uniques = bool(file.get_value(SECTION, "all_uniques", all_uniques))
	all_chests = bool(file.get_value(SECTION, "all_chests", all_chests))
	all_bosses = bool(file.get_value(SECTION, "all_bosses", all_bosses))
	old_icons = bool(file.get_value(SECTION, "old_icons", old_icons))
	all_services = bool(file.get_value(SECTION, "all_services", all_services))
	even_loot = bool(file.get_value(SECTION, "even_loot", even_loot))
	banish_now = bool(file.get_value(SECTION, "banish_now", banish_now))
	loadouts_now = bool(file.get_value(SECTION, "loadouts_now", loadouts_now))
	changelog_seen = str(file.get_value(SECTION, "changelog_seen", changelog_seen))
	var bases: Variant = file.get_value(SECTION, "wall_hp_base", wall_hp)
	if bases is Array and bases.size() == wall_hp.size():
		wall_hp = bases.map(func(base: Variant) -> float: return maxf(0.0, float(base)))


static func save() -> void:
	if path.is_empty():
		return
	var file := ConfigFile.new()
	file.set_value(SECTION, "music_volume", music_volume)
	file.set_value(SECTION, "sfx_volume", sfx_volume)
	file.set_value(SECTION, "shake", shake)
	file.set_value(SECTION, "share_stats", share_stats)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "animations", int(animations))
	file.set_value(SECTION, "large_text", large_text)
	file.set_value(SECTION, "item_details", item_details)
	file.set_value(SECTION, "tree_slots", tree_slots)
	file.set_value(SECTION, "tree_flat", tree_flat)
	file.set_value(SECTION, "tree_auto", tree_auto)
	file.set_value(SECTION, "uniques", int(uniques))
	file.set_value(SECTION, "filter_rarity", filter_rarity)
	file.set_value(SECTION, "filter_material", filter_material)
	file.set_value(SECTION, "filter_below", filter_below)
	file.set_value(SECTION, "filter_ascended", filter_ascended)
	file.set_value(SECTION, "all_uniques", all_uniques)
	file.set_value(SECTION, "all_chests", all_chests)
	file.set_value(SECTION, "all_bosses", all_bosses)
	file.set_value(SECTION, "old_icons", old_icons)
	file.set_value(SECTION, "all_services", all_services)
	file.set_value(SECTION, "even_loot", even_loot)
	file.set_value(SECTION, "banish_now", banish_now)
	file.set_value(SECTION, "loadouts_now", loadouts_now)
	file.set_value(SECTION, "changelog_seen", changelog_seen)
	file.set_value(SECTION, "wall_hp_base", wall_hp)
	if file.save(path) != OK:
		push_warning("Settings: cannot write %s" % path)


## A volume off the file, or off the on/off it held before there were volumes: on is all, off nothing.
static func _volume(file: ConfigFile, key: String, old_key: String, fallback: float) -> float:
	if file.has_section_key(SECTION, key):
		return clampf(float(file.get_value(SECTION, key)), 0.0, 1.0)
	if file.has_section_key(SECTION, old_key):
		return 1.0 if bool(file.get_value(SECTION, old_key)) else 0.0
	return fallback


static func show_all_uniques() -> bool:
	return all_uniques and OS.is_debug_build()


static func show_all_chests() -> bool:
	return all_chests and OS.is_debug_build()


static func show_all_bosses() -> bool:
	return all_bosses and OS.is_debug_build()


static func show_old_icons() -> bool:
	return old_icons and OS.is_debug_build()


static func even_loot_on() -> bool:
	return even_loot and OS.is_debug_build()


static func banish_unlocked() -> bool:
	return banish_now and OS.is_debug_build()


static func loadouts_unlocked() -> bool:
	return loadouts_now and OS.is_debug_build()


## The balancing page's base health for the circle with `walls` walls inside it, or 0 for the
## formula's own: past the third wall, never set, and always in a release build.
static func hp_base(walls: int) -> float:
	if not OS.is_debug_build() or walls < 0 or walls >= wall_hp.size():
		return 0.0
	return float(wall_hp[walls])


static func show_all_services() -> bool:
	return all_services and OS.is_debug_build() and not path.is_empty()


## Sets the two buses to their volumes -- the effects `SFX_DB` under the files' own levels -- muting one
## at nothing, and makes them first if this run has not yet. Made here rather than in a
## `default_bus_layout.tres`, which the open editor would have to be told about.
static func apply_audio() -> void:
	for bus: Array in [[MUSIC_BUS, music_volume, 0.0], [SFX_BUS, sfx_volume, SFX_DB]]:
		var index := AudioServer.get_bus_index(bus[0])
		if index == -1:
			index = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index, bus[0])
		var volume: float = bus[1]
		AudioServer.set_bus_mute(index, volume <= 0.0)
		if volume > 0.0:
			AudioServer.set_bus_volume_db(index, linear_to_db(volume) + float(bus[2]))


## Whether a window can be made to fill the screen here: a desktop with a real window.
static func has_window() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless"


## Fills the screen or gives the window back, as `fullscreen` says, where there is a window to fill.
static func apply_window() -> void:
	if not has_window():
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
