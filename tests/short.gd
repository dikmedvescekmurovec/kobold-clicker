extends "res://tests/clip.gd"
## The base of the YouTube Shorts made by `shorts-guidelines.md` (`*_short_video.gd`), on the clips' own:
## captions told to the encoder rather than drawn (`_say`), which draws them in Montserrat Bold, all caps,
## at the film's own size (the user's, 2026-12-04); the end card, the logo and the link over the last view;
## and fights built by hand on a scene of their own (`_fight`), as the travel clip builds them.

## Where the captions' middle stands, as a share of the view's height: 15% over the middle (the user's,
## 2026-12-04).
const CAPTION_MIDDLE := 0.35
## Where the end card sends a viewer (the user's, 2026-12-04).
const LINK := "play.koboldclicker.online"
## `cover.py logo`'s, drawn afresh by `tools/clip_video.py` before each recording.
const LOGO := "res://build/logo.png"
## The film's height, which the encoder draws the link at `LINK_SIZE` on.
const FILM_HEIGHT := 1920.0
const LINK_SIZE := 77.0
## How long the end card stands, the logo, the link and the badge whole (guideline 14).
const CARD_SECONDS := 2.85
## The tile a hand-built fight stands on, when a Short does not care which: far enough out for some health.
const CELL := Vector2i(6, 0)

var combat: CombatScene
## Where this Short's captions stand, where the default would cover its action.
var caption_middle := CAPTION_MIDDLE


## The main scene, its tile coordinates (a developer's, bottom right) put away.
func _open_main(clip_name: String) -> Inventory:
	var inventory: Inventory = await super(clip_name)
	main._coords_label.hide()
	return inventory


## Captions are drawn by `tools/clip_video.py`: here they are only told, from this frame.
func _say(big: String, small: String) -> void:
	_tell(caption_middle, "caption", big, small)


## A `SAY` line for the encoder: from this frame on, `big` over `small` in `style`, their middle `middle` of
## the way down the view; empty, nothing.
func _tell(middle: float, style: String, big: String, small := "") -> void:
	print("SAY %d %.4f %s\t%s\t%s" % [Engine.get_frames_drawn(), middle, style, big.replace("\n", "|"), small])


## The logo over `view`, darkened, then the link, the two together in its middle, the logo bobbing, and the
## Google Play badge `tools/clip_video.py` lays over the film low down for as long as the link stands; then all
## of it falls away again, so the last frame is the view as it stood.
func _end_card(view: Rect2) -> void:
	_say("", "")
	var layer := CanvasLayer.new()
	# Under the captions and the cursor (100).
	layer.layer = 99
	root.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(Color("131313"), 0.0)
	shade.size = root.size
	layer.add_child(shade)
	create_tween().tween_property(shade, "color:a", 0.8, 0.2)
	var logo := TextureRect.new()
	logo.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(LOGO)))
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.size = logo.texture.get_size()
	# As many whole times its size as fit nine tenths of the view's width.
	var times := maxf(1.0, floorf(view.size.x * 0.9 / logo.size.x))
	logo.scale = Vector2.ONE * times
	logo.pivot_offset = logo.size / 2.0
	var gap := logo.size.y * times * 0.12
	var link_tall := LINK_SIZE * 1.2 * view.size.y / FILM_HEIGHT
	var top := view.get_center().y - (logo.size.y * times + gap + link_tall) / 2.0
	logo.position = Vector2(view.get_center().x - logo.size.x / 2.0, top + logo.size.y * (times - 1.0) / 2.0)
	layer.add_child(logo)
	await create_timer(0.25).timeout
	var link_middle := top + logo.size.y * times + gap + link_tall / 2.0
	_tell((link_middle - view.position.y) / view.size.y, "link", LINK)
	await create_timer(0.25).timeout
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(logo, "position:y", logo.position.y - times * 1.5, 0.35)
	bob.tween_property(logo, "position:y", logo.position.y, 0.35)
	await create_timer(CARD_SECONDS).timeout
	_say("", "")
	var out := create_tween().set_parallel()
	out.tween_property(shade, "color:a", 0.0, 0.25)
	out.tween_property(logo, "modulate:a", 0.0, 0.2)
	await out.finished
	bob.kill()


## A fight on a scene of its own over the hidden map, as `main._open_fight` would show it but nothing riding
## on it; the last one gone the frame this one comes (a hard cut). `hero` is the character fighting it.
func _fight(fight: Encounter, env: String, variant := "plain", layout := 1, sky := "noon",
		hero := Characters.FIRST, cell := CELL, place := "") -> CombatScene:
	var next: CombatScene = load("res://Scenes/Combat/combat_scene.tscn").instantiate()
	main.add_child(next)
	next.character = hero
	next.place = place if place != "" else TileNames.generate(cell, env, main.map_seed)
	next.hud.hud_top = main._fight_top()
	next.xp_target = main._character.xp_point()
	next.begin(fight, cell, main.ui_scale, variant, layout, sky)
	if combat != null:
		combat.hide()
		combat.queue_free()
	combat = next
	main._combat = next
	# The corner's per click and per second are the fight's own, every frame: a Short arms its fights by hand,
	# some again mid-Short, and the panel would otherwise show the scratch save's (the user's, 2026-12-10).
	if not RenderingServer.frame_pre_draw.is_connected(main._show_damage):
		RenderingServer.frame_pre_draw.connect(main._show_damage)
	return next


## The map, its panel and the corner buttons put away, for Shorts that are fights alone; the battle music on.
## The main scene's re-arming on each save let go: it would arm the Short's fight with the hero's own stats
## (`_fight` makes it the main scene's), and every seed picked up front would mean something else.
func _fights_only() -> void:
	if main.inventory.save_written.is_connected(main._rearm):
		main.inventory.save_written.disconnect(main._rearm)
	main.map.hide()
	main.tile_panel.panel.hide()
	main._show_corner(false)
	main.sounds.play_music(Jukebox.BATTLE)


## Where the standing body's middle is.
func _enemy_spot() -> Vector2:
	var enemy: CombatActor = combat._enemy
	return (enemy.global_position - Vector2(0, enemy.drawn_size().y * 0.5)).round()


## A 9:16 view close on the standing body and its whole health bar, from over its head to under the bar, never
## closer than `CLOSEUP`, kept in the window.
func _near_enemy() -> Rect2:
	var enemy: CombatActor = combat._enemy
	var bar: Rect2 = combat.hud._enemy_bar.get_global_rect()
	var bottom := bar.end.y + 24.0
	var top := enemy.global_position.y - enemy.drawn_size().y - 16.0
	var wide := maxf(maxf((bottom - top) * 9.0 / 16.0, bar.size.x + 32.0), CLOSEUP.x)
	var middle := (enemy.global_position.x + bar.get_center().x) / 2.0
	var view := Rect2(middle - wide / 2.0, bottom - wide * 16.0 / 9.0, wide, wide * 16.0 / 9.0)
	view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
	return Rect2(view.position.round(), view.size.round())


## Until the body has walked in and stands to be hit.
func _standing(fight: Encounter) -> void:
	while fight.phase != Encounter.Phase.WAITING:
		await process_frame


## Earns, without a banner, every achievement a staged hero has reached: the main scene would raise a stack
## of them over the Short at its next save (`main._check_achievements`).
func _earn_quietly() -> void:
	Achievements.earn(main.inventory)
	UniqueTable.ranks = Achievements.ranks(main.inventory)


## The pointer off the picture.
func _away() -> void:
	_pointer = Vector2(root.size) + Vector2(40, 40)


## The hero's damage a second, as the character panel reads it now.
func _dps() -> float:
	main._show_damage()
	return main._character._per_second


## Where `piece`'s square stands, in the bag or on the doll.
func _spot(piece: Item) -> Vector2:
	for slot: ItemSlot in get_nodes_in_group(ItemSlot.GROUP):
		if slot.item == piece and slot.is_visible_in_tree():
			return slot.get_global_rect().get_center()
	push_error("%s is not shown" % piece.display_name())
	return Vector2.ZERO


## Where the bag's tray holds `orb`.
func _orb_spot(orb: String) -> Vector2:
	for slot: OrbSlot in main.bag_page._orb_tray.get_children():
		if slot.orb == orb:
			return slot.get_global_rect().get_center()
	push_error("No %s in the tray" % orb)
	return Vector2.ZERO


## Until the item card is up, and a frame more for it to lay out.
func _card_up() -> void:
	for wait in 120:
		if main._item_card.visible:
			break
		await process_frame
	await process_frame


## The bag page open, the corner buttons faded where they stand (hiding them would lay the page out again).
func _open_bag() -> void:
	main._on_bag_pressed()
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	for wait in 2:
		await process_frame


## `fight` worn and armed as `main._arm` arms one, off the scratch save's inventory, `over` laid over its stats.
func _armed(fight: Encounter, over := {}) -> Encounter:
	var inventory: Inventory = main.inventory
	fight.wear(inventory.effects(), Achievements.ranks(inventory))
	var stats := inventory.stats()
	stats.merge(over, true)
	fight.arm(stats)
	return fight


## Clicks the standing body until `done` says so, or `most` clicks; the pointer jittering on the body.
func _click_until(fight: Encounter, done: Callable, most := 60, after := 0.08) -> void:
	var jitter := RandomNumberGenerator.new()
	jitter.seed = WORLD_SEED
	for click in most:
		if done.call():
			return
		if fight.phase == Encounter.Phase.WAITING:
			_pointer = _enemy_spot() + Vector2(jitter.randf_range(-4, 4), jitter.randf_range(-4, 4)).round()
		await _click(0.04, after)
	push_error("Clicked %d times and it never came" % most)


## Any slow motion a find began cut off where it stands: a Short cutting away from a fight would go on in it.
func _full_speed() -> void:
	Juice._until = 0
	Engine.time_scale = 1.0


## The fight taken away for good (a hidden one fights on, and its finds slow the whole Short down), any slow
## motion cut off, the map back.
func _leave_fight() -> void:
	combat.queue_free()
	combat = null
	main._combat = null
	_full_speed()
	main.map.show()


## No achievement noticed at a save: a staged piece or a crafted line would raise its banner over the Short.
func _no_banners() -> void:
	if main.inventory.save_written.is_connected(main._check_achievements):
		main.inventory.save_written.disconnect(main._check_achievements)


## The map bare for a Short: the tile panel, the corner buttons and the hero's pointer put away.
func _bare_map() -> void:
	main.tile_panel.panel.hide()
	main._show_corner(false)
	main._hero_pointer.process_mode = Node.PROCESS_MODE_DISABLED
	main._hero_pointer.hide()


## Where `cell` stands in the window, as the camera shows it now.
func _screen_of(cell: Vector2i) -> Vector2:
	var spot: Vector2 = main.map.chests.get_global_transform() * main.map.cell_position(cell)
	return (main.get_viewport().canvas_transform * spot).round()


## Where `cell` stands in the world, for the camera.
func _world_of(cell: Vector2i) -> Vector2:
	return main.map.chests.get_global_transform() * main.map.cell_position(cell)


## Charted up to `cell` along the way in, as far as the dark reaches, and the hero put down there with no walk.
func _stand_at(cell: Vector2i) -> void:
	var view: MapBuilder = main.view
	var reach := view.dark_reach
	view.dark_reach = func() -> int: return 99
	for stop: Vector2i in view.dark_path(cell):
		main.map.player.set_cell(stop)
		view.player_cell = stop
		view.chart(stop, 1)
	view.dark_reach = reach
	main._credit_walls()
	view._redraw()


## The nearest town on made land whose counters hold `service` (`TownServices`).
func _town_with(service: String) -> Vector2i:
	var view: MapBuilder = main.view
	var best := HexMap.NO_CELL
	for cell: Vector2i in view.lattice.towns:
		var tier := view.town_tier(cell)
		if not view.is_land(cell) or tier == -1:
			continue
		if not service in TownServices.services_for(tier, view.origin + cell, main.towns.seed_value):
			continue
		if best == HexMap.NO_CELL or Chart.gap(cell, view.player_cell) < Chart.gap(best, view.player_cell):
			best = cell
	return best


## Charts the way to `cell` and stands the player on it, no walk (`jump_to`, the scour's).
func _put_down(view: MapBuilder, cell: Vector2i) -> void:
	var reach := view.dark_reach
	view.dark_reach = func() -> int: return 99
	view.chart(cell, 1)
	view.dark_reach = reach
	while view.walking:
		await process_frame
	if view.player_cell != cell and not view.jump_to(cell):
		push_error("Could not stand on the town at %s" % cell)


## The town's page opened on `town`, the player stood there first.
func _enter_town(town: Vector2i) -> TownPage:
	await _put_down(main.view, town)
	main.map.select_cell(town)
	main._on_tile_clicked(town, main.map.get_tile_info(town))
	main._on_town_pressed()
	return main.town_page


## The first button shown anywhere under `under` that passes `test`.
func _button_in(under: Node, test: Callable) -> Button:
	for button: Button in under.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and test.call(button):
			return button
	return null


## The corner's character panel kept up, its top middle at `at`, while a page is open (held upright, a page hides it
## for a strip along the top, `main._place_character`). Read through `main`, never captured: a captured node freed
## at the end logs an error every frame.
func _keep_panel(at: Vector2) -> void:
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if is_instance_valid(main):
			var panel: CharacterPanel = main._character
			panel.show()
			main._strip.hide()
			panel.position = (at - Vector2(panel.size.x * panel.scale.x / 2.0, 0.0)).round())


## The left-hand pages shut with no slide: a slid picture of them would hang over the next cut.
func _shut_pages() -> void:
	Settings.animations = Settings.Anim.NONE
	main._close_left_pages()
	Settings.animations = Settings.Anim.DEFAULT



## The game played at `speed` from here on, every frame, so a kill's slow motion (`Juice.hit_stop`, which puts
## the time scale back to 1 as it ends) cannot undo it; 1 lets it go.
func _play_at(speed: float) -> void:
	_speed = speed
	if speed != 1.0 and not process_frame.is_connected(_hold_speed):
		process_frame.connect(_hold_speed)
	elif speed == 1.0 and process_frame.is_connected(_hold_speed):
		process_frame.disconnect(_hold_speed)
	Engine.time_scale = speed


var _speed := 1.0


func _hold_speed() -> void:
	Engine.time_scale = _speed


## A fight the Short stages on `env` (a tile's, or `fight` built already): worn with `effects` by hand, its
## bodies `blows` blows of `stats`' damage each (0 keeps the land's own health), armed with `stats` alone.
func _showcase(env: String, effects: Array, stats: Dictionary, blows := 0.0, layout := 1, sky := "noon",
		fight: Encounter = null) -> Encounter:
	if fight == null:
		fight = Encounter.for_tile(CELL, env)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	# `wear`, not `effects =`: it takes on the Banner of Challenge and any curse among them.
	fight.wear(effects.duplicate())
	if blows > 0.0:
		var health := (float(stats.get("damage", 0.0)) + Encounter.BARE_DAMAGE) * blows
		for i in fight.health.size():
			fight.health[i] = health
		fight.hp = health
	fight.arm(stats)
	_fight(fight, env, "plain", layout, sky)
	return fight


## The fight's bodies made `names`, in order, each at its own health; a showcase's `blows` then evens them.
func _lineup(fight: Encounter, names: Array) -> Encounter:
	fight.lineup.clear()
	fight.health.clear()
	for enemy: String in names:
		fight.lineup.append(enemy)
		fight.health.append(fight._health_of(enemy))
	fight.enemies = names.size()
	fight.boss_last = false
	fight.hp = fight.health[0]
	return fight


## `count` commons of `env`, rolled on the shared seed.
func _commons(env: String, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var names := []
	for i in count:
		names.append(EnemyRoster.pick(env, EnemyRoster.Tier.COMMON, rng))
	return names


## The bodies left clicked down, paced on what the clock has left so the last falls with about `spare` seconds
## to go; `blows` clicks fell one. The seconds from a body falling to the next standing are measured as it goes.
## Returns the seconds left as the last body fell.
func _pace_out(fight: Encounter, blows: float, spare: float) -> float:
	await _standing(fight)
	await _glide(_enemy_spot(), 0.15)
	var gap := 0.5
	var fell := -1.0
	var left := 0.0
	while not fight.finished:
		if fight.kills() == fight.enemies and left == 0.0:
			left = fight.time_left
		if fight.phase != Encounter.Phase.WAITING:
			if fell < 0.0:
				fell = fight.time_left
			await process_frame
			continue
		if fell >= 0.0:
			gap = fell - fight.time_left
			fell = -1.0
		var share := (fight.time_left - spare - gap * (fight.remaining() - 1)) / float(fight.remaining())
		var rate := maxf(blows / maxf(share, 0.05), 2.0)
		_pointer = _enemy_spot()
		await _click(0.03, maxf(1.0 / rate - 0.03, 0.02))
	_away()
	return left if left > 0.0 else fight.time_left


## Clicks the body standing, every `after` seconds, until the fight is over or `done` says so.
func _click_out(fight: Encounter, after := 0.08, done := Callable()) -> void:
	while not fight.finished and not (done.is_valid() and done.call()):
		if fight.phase == Encounter.Phase.WAITING:
			_pointer = _enemy_spot()
			await _click(0.04, after)
		else:
			await process_frame
