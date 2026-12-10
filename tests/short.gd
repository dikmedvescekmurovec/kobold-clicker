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
	main.inventory.save_written.disconnect(main._rearm)
	main.map.hide()
	main.tile_panel.panel.hide()
	main._show_corner(false)
	main.sounds.play_music(Jukebox.BATTLE)


## Where the standing body's middle is.
func _enemy_spot() -> Vector2:
	var enemy: CombatActor = combat._enemy
	return (enemy.global_position - Vector2(0, enemy.drawn_size().y * 0.5)).round()


## Until the body has walked in and stands to be hit.
func _standing(fight: Encounter) -> void:
	while fight.phase != Encounter.Phase.WAITING:
		await process_frame


## Earns, without a banner, every achievement a staged hero has reached: the main scene would raise a stack
## of them over the Short at its next save (`main._check_achievements`).
func _earn_quietly() -> void:
	Achievements.earn(main.inventory)
	UniqueTable.ranks = Achievements.ranks(main.inventory)
