<!-- Loaded automatically when a file in this folder is read. Rules only: the reasoning behind them is in Scenes/DESIGN.md, which is read on demand. The project overview is in the root CLAUDE.md. -->

# Main scene (`Scenes/main_scene.gd`) and rules that span several folders

**Read `Scenes/DESIGN.md` before changing how the bag, the character sheet, the orb tray, the tips or the balance are meant to work.** It holds the why; this file holds what must stay true.

Short forms only. The full text is in `DESIGN.md` under "Reference (moved here from CLAUDE.md on 2026-10-10)": a responsibility under the `####` heading of its own name, a rule under the one it names.

## What the main scene owns
- **Exports:** `world_seed` / `map_seed`, `map_origin`, `zoom`, `ui_scale` (0 = from the save or the window), `inventory_path` / `map_path`.
- **Start-up** (`_ready`): scratch paths if headless, the cloud, the inventory, the map, `MapBuilder`, the UI, one map save.
- **The UI is built in code** from `UITheme`'s static builders, so the `.tscn` stays untouched while the editor has it open. Four parts are classes of their own in `Scenes/UI/` that the scene owns one of and wires: `tile_panel` (`TilePanel`), `banner` (`Banner`), `rewards` (`BountyRewards`) and the static `Changelog`:
  - **The tile panel** (`tile_panel`, a `TilePanel`, right edge): name, kind, level and item level, lands, services, modifiers, runes, a wall's unlocks (`TilePanel.fill`), its buttons (`TilePanel.update_buttons`); `_restore_panel` brings it back as a fight, a camp or a town gives the screen back.
  - **The corner** (top-left): `CharacterPanel` on `CanvasLayer` 3 over the corner buttons (`_place_character`, `_show_damage`, `_place_corner`, `_show_corner`, `HOTKEYS`).
  - **The heirlooms' button:** the corner button for `heirloom_page`, a second `BagPage`, there while an heirloom is held.
  - **Sliding panels** (`Juice.slides`, registered in `_build_pages`); the corner column glides after them (`Juice.glide`).
  - **Left-hand pages:** nine (`Scenes/UI/`), listed by `_left_pages()`.
  - **The town page** (`TownPage`, in the tile panel's place), the bag in shop mode beside it (`_stand_at_counter`).
  - **Promised piece** (`town_page.item_claimed`): a bounty's is announced as a body's would be (`_is_new_unique`, `Banner.unique`), and nothing for any other piece.
  - **Bounty verdict** (`BountyRewards.show_paid`, `BountyRewards.close_paid`): what a handed-in bounty paid; everything is already paid, so it only shows.
  - **Board reward** (`BountyRewards.show_choice`, `BountyRewards._catch`): a cleared board's three options; put away untaken it waits in the town's drawer.
  - **Chest and boss pointers** (`_chest_pointer`, `_lair_pointer`, `_sync_marks`): a `MapPointer` up for as long as the fortuneteller's chest or marked boss is, following a boss who runs.
  - **Hero pointer** (`_hero_pointer`, `_find_hero`): a button at the map's foot once the map is dragged or zoomed off the hero.
  - **Aimed spells** (`_on_spell_aimed`, `_on_cell_aimed`, `_end_aim`): the fortuneteller's scour and road home.
- **Walls down** (`_credit_walls`): counts the fallen walls and climbs the heirlooms to the charted level.
- **Transcending** (`_open_transcend`, `_transcend`): the black `TranscendPage`, in memory only, then a Reset with the inventory written over.
- **Tile modifiers** (`_mods_of`, `TilePanel._mods`): what a tile's fight is built with and what the panel writes.
- **Curses:** the Ring of Walls (`view.wall_step`), the homeland (`_settle_homeland`), No Second Chances, `_sight` and `_cannot_camp`.
- **The dungeon** (`_on_cave_pressed`, `_on_dungeon_pressed`, `_on_dungeon_finished`, `_bank_depths`): the descent from the Gollux cave.
- **The cloud** (`cloud`, `leaderboard_page`, `_cloud_question`, `_cloud_loading`): the account, the cloud save and the board; the server is `backend/leaderboard/README.md`.
- **The cave felt** (`_cave_sense`, a `CaveSense`): the red light at the map's edge toward an unseen cave.
- **Camps** (`_camp_while_away`, `_hunt_on`, `_bank_camp_finds`, `_break_camp`): pay for the hours the game was shut, finds and all, under `CampScene`.
- **Farm runes** (`_on_farm_pressed`, `_on_kill_paid`): a tile's rune work (`inventory.rune_work`), counted down a body at a time.
- **Walking to a fight** (`_walk_to_fight`, `_on_player_arrived`, `_retreat_cell`).
- **Stop** (`_stop_button`, `_on_stop_pressed`): cuts a walk short.
- **Auto-chart** (`_auto_button`, `_on_auto_chart_pressed`, `_auto_chart`, `_auto_left`): the Nightwalkers' run of fights toward the deepest node their rank reaches, planned again after every win, fought under the dark screen (`_dark`, a `DarkRun`; `_on_dark_left`, `_close_dark`).
- **Fights** (`_open_fight`, `_on_combat_finished`); all three kinds go through `_arm`, `_cover_map` and `_uncover_map`, and a tile's fight, a run and the dungeon are put on the screen by `_stage`.
- **Bag over a fight** (`_let_bag_over`, `_rearm`, `_refresh_bag_room`).
- **The banner** (`banner`, a `Banner`, fed frames and presses by `_process` and `_input`; `Banner.raise`, `Banner.close`): a new unique (`Banner.unique`), a filled bounty (`Banner.bounty`), an achievement, and the level-up fanfare (`Banner.level_up`).
- **Bounty toast** (`Banner.toast_bounty`, `Banner._place_toast`): "+1" for a counted kill, or "Level too low".
- **The comics** a first run, the first descent, the first wall fight and the first Transcend open on, the one after Gollux first runs off and the next world's (`_queue_comic`, a `Comic` through the tip queue).
- **Tips** (`TIPS`, `_check_tips`, `_tip_due`), and the corner buttons' flash, pulse and red pip (`_flash`, `_pulse`, `_mark_new`).
- **Changelog** (`_show_changelog`, `Changelog`): the web build's start-up panel of new `CHANGELOG.md` versions.
- **Sound** (`sounds`, a `Jukebox`, `Scenes/jukebox.gd`, made in `_enter_tree`): the music (`play_music`) and every button's, page's and coin's click.
- **Achievements** (`_check_achievements`, `Banner.achievements`, `_on_achievements_pressed`).
- **Window shape** (`_layout_ui`, `_pages_room`, `_narrow`): every page's room, wide or held upright.
- **Under a finger** (`Cursors.touched`, fed by `_input` through `Cursors.feel`).
- **Escape** (`ui_cancel`, `_unhandled_input`).
- **Reset** (`_on_reset_pressed`): the settings page's Reset save.
- **Play clock:** `_process` adds to `inventory.play_seconds`, written only when something else writes the inventory; only the character page's Misc table reads it.
- **Character's name** (`_on_rename_pressed`, `_on_name_entered`): a `TextPrompt`, then `Inventory.rename`; `inventory.hero()` titles the panel, the page and the hero's tips.
- **The hero** (`_wear_character`, `roster_page`, a `RosterPage`): which of `Characters` (`Scenes/characters.gd`) the player is, bought and picked on the page, worn by the map's token, the corner's face, the badge and each fight.

## Rules

### Saves
- **Refuse an unreadable save,** never overwrite it: `_refuse_save` runs before any UI exists, and `_save_blocked` stops every later write, the cloud, frames and input. Only a *missing* file is a fresh start. (DESIGN.md: "Refuse an unreadable save")
- **Play headless on scratch files** (`HEADLESS_INVENTORY`, `HEADLESS_MAP`, first thing in `_ready`), so a headless run never loads, rewrites or uploads the player's saves. (DESIGN.md: "Play headless on scratch files")
- **Redirect both save paths** (`map_path`, `inventory_path`) in every test and screenshot script: a non-zero seed or a changed `map_origin` wins over a save of another world. (DESIGN.md: "Redirect both save paths")
- **Write the map in seven places:** the end of `_ready`, `_on_player_arrived`, a paid scour (`_on_cell_aimed`), `town_page.towns_revealed`, a cave put down (`_credit_walls`), a lair's boss run off (`_chart_won`), `_exit_tree`. (DESIGN.md: "Write the map in six places")
- **Never save the player onto uncharted land:** mid-fight `_save_map` writes them at `_retreat_cell`. (DESIGN.md: "Walking to a fight")
- **Save the inventory only through `_save_inventory()`** (`_may_save`), and never while `_transcend_page` is up: a game closed there has not transcended. (DESIGN.md: "Transcending")
- **Keep `_transcend`'s order:** `inventory.transcended().save`, the map deleted (`SafeFile.remove`), the reload under `_resetting`; a map that will not go puts the old inventory back. (DESIGN.md: "Transcending")
- **Ask before a Reset, in every build:** `_on_reset_pressed` awaits `cloud.forget_save()`, deletes both saves and reloads under `_resetting`; a file that will not go is no reset, and the settings file stays. (DESIGN.md: "Reset", "The cloud")
- **Rename never over a refused save, a reset or the black screen** (`_on_name_entered`). (DESIGN.md: "Character's name")
- **Write as the web build loses the focus** (`_keep_run`, safe to repeat): its tab closes with no `_exit_tree`. (DESIGN.md: "Take every gain as it lands")

### Start-up, settings and sound
- **Keep `_ready`'s order:** scratch paths, `_find_cloud`, the inventory, the map; either unreadable, or handed back as nothing with no word about a file that is there (`_unread`), stops everything (`_refuse_save`). (DESIGN.md: "Start-up")
- **Keep `zoom` and `ui_scale` whole numbers** (a sprite pixel stays square) and `map_origin` on an even row; zoom only on bare map outside a fight and a town (`_zoom_at`). (DESIGN.md: "Exports")
- **Pick `ui_scale` after reading the settings** (a full-screen start is measured full) and after turning the project's stretch off, never headless: the tests lay out against it. (DESIGN.md: "Never pass Settings around", "Window shape")
- **Never pass Settings around:** it is static and read where it matters. `Settings.path` is empty off the player's own save, so tests write nothing; a test that moves a static puts it back. (DESIGN.md: "Never pass Settings around")
- **Load sound effects only from `Sounds/Sfx/`** (cut by `tools/sound_levels.py`). Every sound plays whatever the animation level, a one-off through `Juice.sound`, on the root, so a closing page cannot cut it. (DESIGN.md: "Never pass Settings around")

### The cloud
- **Keep the cloud on only beside the player's own save:** `_find_cloud` finds the run's one under the root (`Cloud.NODE`) or makes it, off in a test or a screenshot; quitting goes through `Cloud.leave`. (DESIGN.md: "The cloud")
- **Check the cloud once a run, as the game loads** (and at a sign-in; the user's, 2026-12-14): after that `Cloud.sync` only uploads, an upload another device beat asks nothing, and the settings' Load cloud save is the one other way down. (DESIGN.md: "The prompt that came up all the time (2026-12-14)")
- **Run `cloud.launched()` before `_ready` writes anything,** or every change of device becomes a question: the load's check judges the device by the files as found. (DESIGN.md: "The cloud", "The cloud save (2026-09-30)")
- **Block the cloud on a refused save** (`cloud.blocked`; the next scene's `_find_cloud` clears it, which is why that runs before either save is loaded). (DESIGN.md: "The cloud")
- **Hold a download or a question for `cloud.calm`, never an upload;** the load's check waits for calm whole, so a start-up camp syncs in `_break_camp`. (DESIGN.md: "The cloud")
- **Send what a leaving game uploads through `Cloud.push`:** it goes at once (`_send_at_once`), where an `HTTPRequest` waits for a frame a paused phone or a hidden tab never draws. (DESIGN.md: "The prompt that came up all the time (2026-12-14)")
- **Feed the balancing history through the cloud alone** (the user's, 2026-12-15): `Cloud.live` (`_live_stats`) beside every upload, `Cloud._report` for a player not signed in, neither with `Settings.share_stats` off; its counts are `Inventory.tally`'s, gold through `Inventory.earn` / `spend`. (DESIGN.md: "Balancing history (2026-12-15)")
- **Reload on a download** (`_on_cloud_replaced` sets `_resetting`), so nothing of the old scene is written over the files; a download is read before it is written (`Cloud._fetch`), and `CloudLoading` stands over the window from its call to the reload (`_on_cloud_changed`). (DESIGN.md: "The cloud")

### Fights and loot
- **End whatever moves the bag's capacity or the worn effects in a save:** `_process` reads `_capacity` and `_worn_effects`, which `_take_stock` keeps on every `save_written` (2026-12-16). (DESIGN.md: "Read the gear off the last save")
- **Take every gain as it lands,** in every fight; when it is written is `FightLedger`'s rule alone: in any fight once a minute has gone by since the last save (`SAVE_EVERY`), as it ends (`won`, `lost`) and at `bank_kills`, which both ways out call (`_on_combat_finished`, `_exit_tree`). (DESIGN.md: "Take every gain as it lands")
- **Count a bounty kill in the ledger, never in the interface** (`_on_enemy_died` -> `ledger.add_kill`); the screen hears only `bounty_counted`. (DESIGN.md: "Take every gain as it lands")
- **Wait for `Encounter.kill_paid` before changing what the next body pays:** `enemy_died` fires before the loot, so a rune's last body would be fought under it and paid without it (`_on_kill_paid`). (DESIGN.md: "Take every gain as it lands", "Farm runes")
- **Autodiscard in one place a fight,** `CombatScene._on_loot_dropped` (`Inventory.leaves_behind`), and gear only: gold, orbs and experience are never refused. Listen to `loot_kept` / `loot_discarded`, never `Encounter.loot_dropped`; a camp, which has no scene, asks the same function in `_bank_camp_finds`. (DESIGN.md: "Autodiscard in one place")
- **Keep the fight's corner clear:** no Control in the top-left but the corner buttons and the character panel's button (2026-12-08), or it eats the player's swings; after the verdict only the experience bar's tooltip (`MOUSE_FILTER_PASS`). (DESIGN.md: "Keep the fight's corner clear")
- **Call wear before arm:** `_arm` calls `fight.wear(inventory.effects(), Achievements.ranks(inventory))` before `fight.arm(inventory.stats())`, for `_open_fight`, the camp and the dungeon alike. (DESIGN.md: "Call wear before arm")
- **Rearm mid-fight, never wear again** (`_rearm`, deferred on `inventory.save_written`): a changed piece counts from the next blow, and `arm` moves the clock by the gear's seconds, never refilling it. (DESIGN.md: "Bag over a fight")
- **Let the bag open over every fight** (the user's, 2026-10-02), its button and `I`, the cog and `O` (2026-10-03), the buttons standing until the verdict while the clock runs on (`_let_bag_over`, `panel_up`, `verdict_up`, `page_up`). (DESIGN.md: "Bag over a fight")
- **Keep a page up into a fight and through its verdict** (the user's, 2026-12-09): a tile the game picks for a fight goes through `_choose_for_fight`, and the verdict stands beside the page (`FightHud.popup_room`). (DESIGN.md: "Bag over a fight")
- **Keep the layers:** the UI's and the character's are 3, over a fight's 2, the character's the later sibling, so cards, tips and banners stand over the pages. (DESIGN.md: "Bag over a fight")
- **Chart a won tile from `_exit_tree` too** (`_chart_won`): only Collect would have charted it. (DESIGN.md: "Fights")
- **Hand `_mods_of(cell)` to all three places a fight is built** (Chart, Farm, the camp). (DESIGN.md: "Tile modifiers")
- **Pay salvage in all four places** gear is thrown away (`Inventory.salvage`, `salvage_orb`: `_on_loot_autodiscarded`, `_on_drop_discarded`, `BagPage._on_discard_pressed`, `_take_level`). (DESIGN.md: "Pay salvage in all four places")
- **Add only drops and what a board pays to a full bag** (`Inventory.add`; the board's the user's, 2026-11-05): a drop past `capacity()` is kept, never destroyed, and overencumbers the player (`Inventory.encumbered()`, Chart and Farm refused), as a bag taken off may (`Inventory.can_unequip`). A purchase is refused instead, and an Equip that would hand two pieces back into room for one (`Inventory.can_equip`). (DESIGN.md: "Add only drops to a full bag")

### A new player's first kills
- **No orb before kill 20** (`OrbTable.FIRST_ORB_KILLS`, passed as `Encounter.orbs_after`); `FightLedger.bank_kills` adds a fight's kills when it ends or the game closes. (DESIGN.md: "No orb before kill 20")
- **No unique before kill 100** (`UniqueTable.FIRST_UNIQUE_KILLS`), nor one not unlocked (`Achievements.unlocked`) or banished (`FortuneTeller.dropping`, which `TownPage` asks too). None is promised but the first and a chest's (`Encounter.MIMIC_UNIQUE`, else `MIMIC_ROLLS` certain pieces). (DESIGN.md: "No unique before kill 100")
- **Deal a Broken Sword first** (`LootTable.FIRST_DROP`, weight 0), until `inventory.first_sword_taken`, set on any drop, autodiscarded or not. Transmuted while common it carries `OrbTable.SWORD_MISS` alone, transmuted again "+1 Damage" alone (`_reroll_at`), and an Augmentation "+1 Attack Speed" (`SWORD_SWINGS`; the user's, 2026-10-10, 2026-10-29, 2026-12-11). (DESIGN.md: "Deal a Broken Sword first")
- **Script the first five nodes** (the user's, 2026-12-11; `Encounter.ON_NODE`): node 1 the Broken Sword, node 2 two Transmutations, node 3 an Augmentation, each off one body and nothing else but gold (`_scripted`); node 4 ends on level 2 (`LEVEL_UP_NODE`, `lift_to`); node 5 is the start village. The Squire's Blade still comes in kills 101-120 and the first node in 151-170 (`PROMISED`). (DESIGN.md: "Script the first kills")
- **Make every body of a promise as likely as the next and the last certain** (`Encounter._dealt`, `_due`); the fight is handed only `Inventory.promised()` and `inventory.kills`, and `guarantee_elite` is the tests' and the screenshots'. (DESIGN.md: "Script the first kills")
- **Owe a promise only while it is never had, its kills not run out and no transcension yet** (a save past its kills gets nothing, a second world none); it is spent as the find lands (`FightLedger`), the unique by anything in the collection log. (DESIGN.md: "Script the first kills")
- **Drop no skill node while the first is owed;** the two orbs come through `orbs_after`, which holds every other. (DESIGN.md: "Script the first kills")
- **Read an old save as already dealt:** before version 13 the sword is taken, before version 27 the first orb. (DESIGN.md: "Deal a Broken Sword first", "Script the first kills")

### Stats, numbers and money
- **Read only these stats** in a fight, all in `Encounter.arm()`: `damage`, `crit_chance`, `crit_damage`, `attack_speed`, `bleed`, `drop_rate`, `item_rarity`, `gold_find`, `orb_find`, `spawn_speed`, `fight_clock` (uncapped since 2026-12-15, not on a run). (DESIGN.md: "Read only these stats")
- **Read the attributes in `Inventory.stats()`,** in the fight only for the Brawler's Wraps. No fight reads `move_speed` (`PlayerToken.move_speed`) or `sight` (`_sight()`, only where a won tile is charted). (DESIGN.md: "Read only these stats")
- **Keep drop rate to items** (gear, uniques, skill nodes; the user's, 2026-12-15): the purse is `gold_find`'s and the orb roll `orb_find`'s alone. (`Scenes/Combat/DESIGN.md`: "Drop rate is items' alone")
- **Let monsters outgrow gear:** `HP_GROWTH` a column of depth (`column_growth` past wall 2) (`MapBuilder.steps_of`), each circle restarting off the wall behind it (`Encounter.circle_base_hp`), `LEVEL_GROWTH` an item level, every `WALL_STEP` wall on a band edge (`MapBuilder.LEVEL_TILES`; a node's own level is its column, `item_level_of` the band). Tuned by hand, no test holding any of it. (DESIGN.md: "Let monsters outgrow gear")
- **Format growing numbers** through `BigNumber.format`: gold, prices, rewards, monster health and damage are whole-valued `float`s. Levels, kills, counts, percents, experience and modifier values stay `int`, but modifier numbers and percent stats are written through it too. (DESIGN.md: "Format growing numbers")
- **Make money only in TownPrices,** in bodies: nothing outside it writes a figure in gold, and its purse is `Encounter.gold_at_steps`, which `base_gold` is built on. (DESIGN.md: "Make money only in TownPrices")

### The map, walking and the dungeon
- **Walk onto the tile before Chart or Farm** (`_walk_to_fight`; `_on_player_arrived` presses the button again). A lost tile runs the player back to `_retreat_cell`, the charted tile they stepped from, but not under Retry nor No Second Chances. (DESIGN.md: "Walking to a fight")
- **Drop `_fight_target`, `_town_target`, `_dark_way` and `_auto_left` before a Stop** (the user's, 2026-10-10), or the arrival presses their button again. The last step is never stoppable (`PlayerToken.can_stop`), and the button never stands under a page. (DESIGN.md: "Stop", "Stopping a walk (2026-10-10)")
- **End an Auto-chart run on any loss** (`_auto_left`, the user's 2026-12-09); each fight is `MapBuilder.delve_step`'s, planned again after every win so a broken wall opens the land past it. (DESIGN.md: "Auto-chart (2026-12-09)")
- **Fight an Auto-chart run under the dark screen** (`_dark`; the user's, 2026-12-09): its fights hidden (`CombatScene.dark`), no tip, hotkey, Escape, spotlight or cloud question over it, and only the Nightwalkers' song. Terminate ends it at the next moment it can, a fight going on fought out first, and `_process` takes the screen away once all is still. (DESIGN.md: "Auto-chart (2026-12-09)")
- **Let a tile under the fog be clicked** (`HexMap.can_pick`): `_on_tile_clicked` calls it "Unknown land" without asking `name_of`, and `_on_chart_pressed` reads the terrain from `view.env_at`, never from what is drawn. (DESIGN.md: "Tile modifiers")
- **Write a tile's modifiers on the panel, never in a tooltip, and only for a seen tile** (`TilePanel._mods`). (DESIGN.md: "Tile modifiers")
- **Run `_credit_walls` at start-up, before the interface is built, and after every `view.chart`:** it counts the walls, raises the heirlooms, puts the cave down and sets `view.distant`. (DESIGN.md: "Walls down", "The dungeon")
- **Put the cave down only once Gollux is unlocked** (`WallUnlocks.GOLLUX`, the user's, 2026-10-09), beside the wall tile just broken (`view.place_cave(view.breach)`, after `inventory.reach`); one a world, and a world that holds a cave keeps it. (DESIGN.md: "The dungeon")
- **Enter the dungeon only by the tile panel's Enter cave** (`MapBuilder.can_enter_cave`), and pay only runes there: no ledger, nothing connected but `finished` and `rune_gained`, so no board hears of a body and no kill is banked. (DESIGN.md: "The dungeon")
- **Bank depths on the way out and from `_exit_tree`** (`_bank_depths`), so quitting under a dead Gollux cannot cost him, and sync at once (`cloud.sync(true)`): the board is scored from the cloud save's `dungeon_floors`. (DESIGN.md: "The dungeon", "The cloud")
- **Only ever raise `dungeon_depth`,** carried through every transcension (the user's ruling); depth n won pays n skulls, the only skulls there are (`Inventory.skull_allowance`, the user's, 2026-10-03, 2026-12-09). (DESIGN.md: "The dungeon")
- **Walk distant charting's way as the Nightwalkers'** (`view.distant`, `_dark_way`), collecting a won tile's loot by itself as they do (`CombatScene.auto_collect`, the user's, 2026-10-09). (DESIGN.md: "The dungeon")
- **Keep camps automatic, with no button:** `_ready` reads `inventory.saved_at` before anything saves over it and, last of all, arms a run on `MapBuilder.best_farm()` as `_open_fight` does, pays `Camp.earned` and banks `Camp.finds` at once and saves. `_break_camp` only takes the screen away, then syncs the cloud. (DESIGN.md: "Camps")
- **Ask a worn shovel only as Chart builds a fight** (`view.dug_chest`, off `stats()`'s `chest_chance`), never Farm or a camp (the user's, 2026-11-05). (`Scenes/Items/DESIGN.md`: "Bags and the new off-hands (2026-11-05)")
- **Ask `view.boss_at` before `has_chest`** as a tile's fight is built (`_on_chart_pressed`): a lair is its boss alone (`Encounter.for_lair`), and it is fought, lost and won as any tile is. (`Scenes/Combat/DESIGN.md`: "Boss lairs (2026-10-29)")
- **Hand a fight its drops through `_hand_drops`** (nodes, orbs, uniques: `_open_fight` and the camp), and a camp none of a kind whose scripted first find is owed (`inventory.promised()`), nor gear while the sword is: its bodies are not counted, so a stray find would spend the script unseen. The promises themselves are `_open_fight`'s alone. (DESIGN.md: "Camps")
- **Bank a camp's finds through the fight's own handlers** (`_bank_camp_finds`: `_on_loot_dropped`, `_on_loot_autodiscarded`, `_on_orb_gained`), under a ledger set `banking` so nothing is written before the camp's one save, and with no redraw of the shut bag. A camp's hours are `WallUnlocks.camp_hours(inventory.walls_ever())`. (DESIGN.md: "Camps")
- **Write and upload nothing while a camp's finds come in** (`_hunting`: past `CAMP_AT_ONCE` (100) pieces `_hunt_on` fights for them a slice a frame under `CampScene`; the user's, 2026-12-14): the save on disk keeps the hour the player left, so a game killed there is owed the whole camp again. A unique's banner waits too. (DESIGN.md: "Camps")
- **Forbid a camp under No Rest and Berserker's World** (`_cannot_camp()`); `_sight()` loses its own ring under the Thick Fog. (DESIGN.md: "Camps", "Tile modifiers")
- **Carry no rune work into a camp,** which builds its own run; on a farm run what ran out leaves the fight there and then (`Encounter.forget_mod`, `deeper`, `ascended`, then `_rearm`). (DESIGN.md: "Farm runes")
- **Pick runes in the tile panel and spend them by its Apply Rune** (`TilePanel.rune`, `rune_button` -> `_on_apply_rune_pressed`; the user's, 2026-12-09), never from the bag. (`Scenes/UI/DESIGN.md`: "Runes from the tile panel (2026-12-09)")
- **Charge an aimed spell only where it did something** (`_on_cell_aimed`); `_end_aim` costs nothing, and `_on_spell_aimed` puts nothing up (the user's call). (DESIGN.md: "Aimed spells")

### Transcending and curses
- **Reach the black screen only through `_open_transcend(lost)`;** `_on_transcend_pressed` checks the price, never takes it, and calls it with false. (DESIGN.md: "Curses", "Transcending")
- **End a lost tile fight under No Second Chances on `_open_transcend(true)`,** last, so the fight is banked and saved first; never for a run, and `_on_combat_retry` stops there. (DESIGN.md: "Curses")
- **Set the curses' world as the map is built:** the Ring of Walls' step goes into `MapBuilder.create` (the chart's paths are laid for its walls), then `_settle_homeland()`, chosen once and saved with the inventory. (DESIGN.md: "Curses")

### Pages, the corner and the tile panel
- **Keep one left-hand page up, known only to `_left_pages()`:** what is wired, laid out and closed is that list, and each page saves what it changes itself. (DESIGN.md: "Left-hand pages")
- **Place the character panel only in `_place_character`:** a bag page or the skill tree across a wide window, out of a town, mirrors it top-right (the user's, 2026-10-07), but not the star's tree (`BagPage.tree_first`), which takes that corner. The corner column's top never follows it (`_place_corner`, `CHARACTER_EDGE`); the doll's sheet beside it is grown to the column's foot (`BagPage.stretch_sheet`). (DESIGN.md: "The corner")
- **Mark no damage change on the panel** (`_show_damage`, the user's, 2026-12-16); the line is the live fight's numbers over a fight, `CharacterPage.armed`'s elsewhere. (DESIGN.md: "The corner")
- **Show and hide the corner buttons together** (`_show_corner`): a town takes them away, a fight leaves every one until its verdict (`_fight_up`, the user's, 2026-10-07), a page moves the column beside itself. A hotkey (`HOTKEYS`) answers only while its button could be pressed by hand and no modifier is held. (DESIGN.md: "The corner")
- **Held upright the first corner group is a navigation bar** (`_place_corner_row`, `NAV_HEIGHT`; the user's, 2026-10-29, 2026-11-05): faceless shares of the left pages' panel width across the window's foot, the open page's a raised tab, the chest in the middle (2026-12-08); the other groups stay a column under the character panel. A fight's loot counter stands over the bar (`hud_foot`); on its side all three are the column. (DESIGN.md: "Held upright the corner buttons are a navigation bar")
- **Stand the corner buttons in `_corner_groups()`'s three groups, a gap between them** (`CORNER_GROUP_GAP`; the user's, 2026-11-05): bag, heirlooms, tree, journal; heroes, log (the achievements' page too, 2026-12-11), boards, Gollux's skull (`_gollux_button`, on the bare map once there is a cave); guide, item filter, feedback (`_feedback_button`, a `FeedbackPrompt`, while `cloud.enabled()`; 2026-12-17), settings. What each wears is `tools/DESIGN.md`: "The corner buttons' marks (2026-10-11)". (DESIGN.md: "The corner")
- **Open the bag from the chest or the star** (`_open_bag`; the user's, 2026-11-05): one page, its sheet the doll or the tree, the other's button swapping it and its own putting it away. (`Scenes/UI/DESIGN.md`: "The skill tree during a run (2026-11-05)")
- **Swap pages in one press** (`_toggle_left_page`); a click on the map with a page or a town up only closes them and selects nothing (`_click_out`; the user's, 2026-10-30). Held upright a tap on a fight beside a page only closes it too (`CombatScene.click_out`; the user's, 2026-11-08). (DESIGN.md: "The corner")
- **Open `CharacterPage` through `_character_button`:** the panel takes no mouse. Over a fight it opens the sheet until the verdict, as the corner buttons do (2026-12-08); after it, disabled and taking no mouse, it stays only so the experience bar's tooltip still shows. (DESIGN.md: "The corner")
- **Dress the hero outside a fight only in `_wear_character`** (the token, the corner's face, the badge): at the end of `_build_ui` and on `roster_page.changed`. A fight is told in `_stage`, and the character page and a spoken tip ask `inventory.character` as they are drawn. (DESIGN.md: "The hero")
- **Never stand the heroes' button over a fight** (`_roster_button`, on `shown` in `_show_corner`): a fighter is dressed as it is staged, never mid-swing. It is there from the first step, as the cog is. (DESIGN.md: "The hero")
- **Never rename a `Characters` id:** a save holds it, and a renamed one is a hero bought and gone. `Characters` names no other class, so `Inventory`, `CombatActor` and `PlayerToken` may all name it. (DESIGN.md: "The hero")
- **Leave the heirlooms' button standing in a town:** it swaps which bag page stands at the counter (`_counter_page`) and never closes the town. Both bag pages are wired to the town alike, and `ItemCard.equipment` follows the one that is up. (DESIGN.md: "The heirlooms' button")
- **Slide only the drawing** (`Juice.slides`): `visible` and `position` are the truth the moment a page is shown or hidden. (DESIGN.md: "Sliding panels")
- **Stand buttons at the foot of every right-hand column,** the tile panel's shown only while they can be pressed (`TilePanel.update_buttons`, which re-places the column through `TilePanel.place`). (DESIGN.md: "The tile panel")
- **Draw the tile panel's main press green and press it on a second tap of the selected tile** (`TilePanel.main_button`: Enter town or cave, Chart, Move here, Apply Rune, Farm; `HexMap.tile_reclicked`; the user's, 2026-11-08), but never Apply Rune: under a picked rune the tap walks there, or does nothing on the tile stood on (2026-12-09). (`Scenes/UI/DESIGN.md`: "The mobile pass (2026-11-08)")
- **Hand every page its room only in `_layout_ui`** (`area`, `UITheme.dock`); held upright (`UITheme.narrow`), `_show_corner` and a town's tab lay everything out again. (DESIGN.md: "Window shape")
- **Keep the doll on a selection:** a selected bag item draws nothing of what it would replace, the worn piece is the hover card's second card under Alt (`ItemCard.worn_for`), and no block shows deltas. (DESIGN.md: "Keep the doll on a selection")
- **Give a ring Equip left over Equip right** (the user's, 2026-10-29); Shift-click takes the emptiest finger (`BagPage.EMPTIEST`). Hide folds the doll for the session only (`_doll_hidden`, not saved), and is not there until every first step is taken (`_tutored` -> `BagPage.foldable`; the user's, 2026-10-30). (DESIGN.md: "Keep the doll on a selection")
- **No mouse on a bag square** (`MOUSE_FILTER_IGNORE`): the `ScrollContainer` must see every press, so the clicked square is worked out from the cursor position. (DESIGN.md: "No mouse on a bag square")

### Towns and bounties
- **Keep a town one thing:** `TownPage` and the bag in shop mode open together and close only through `_close_town` (the X on either page, and `_open_fight`). Point the bag at `_town_cell`, never `map.selected_cell`, still clickable behind the page. (DESIGN.md: "Keep a town one thing", "The town page")
- **Walk to a settlement before entering it:** Enter town is there on a charted one Move here could reach (`_town_target`, opened by `_on_player_arrived`; the user's, 2026-10-10). (DESIGN.md: "The town page")
- **Only the smith levels a piece** (`Blacksmith`: level and base stats), one the bag page has open, carried or worn, never one off a shelf (the orb tray does craft there: `BagPage.craft_held`). His cap is the town's wall circle (`MapBuilder.circle_level`), not its tile's level. (DESIGN.md: "Only the smith levels a piece")
- **Derive counters, save doings:** `TownServices.services_for` is pure; anything rolled (`VendorStock`, `BountyBoard`) goes in `TownState` inside `inventory.towns`, keyed by world spot as `"x,y"`, so one save is one write. (DESIGN.md: "Derive counters, save doings")
- **Name a bounty's lands,** never its tile (the user's, 2026-10-01): there is no "Nearest" and no Show. (DESIGN.md: "Name a bounty's lands")
- **Count nothing for a bounty's monster killed on land shallower than its posting, and say so** (`FightLedger.bounty_too_low` -> `_on_bounty_too_low`); nothing once it is filled. (DESIGN.md: "Bounty toast")
- **Raise the banner and no toast for the kill that fills a bounty** (`_on_bounty_counted`); the latest toast wins, and there is none at `Anim.NONE`. (DESIGN.md: "Bounty toast")

### Tips, banners and achievements
- **Open a first run on the comic** (`_queue_comic`, `Comic.owed`: no body down and never shown), on the player's own save only, before the changelog and every tip, as a tip marked seen as it is queued. The first descent opens on its own (`Comic.REVENGE`, until Gollux has been beaten), the fight held still under it, and the body after his first beating on `Comic.CHASE` (`_show_chase`). (DESIGN.md)
- **Open the first wall fight on `Comic.WALL`** (`_on_chart_pressed`; the user's, 2026-12-16), while no wall has fallen in any world, the fight held still under it. (DESIGN.md: "Open a first run on the comic")
- **Open the first Transcend on `Comic.ONE_THING`, queued before `_open_transcend`** (`_on_transcend_pressed`; the user's, 2026-12-17), and the world after on `Comic.SCALY`, owed only past the first. Escape lets the comic go over the black screen, never the screen. (DESIGN.md: "Open a first run on the comic")
- **Ask "Are you enjoying the game?" once, after the first Transcend, behind its comic** (`_ask_enjoying`, `FeedbackPrompt.owed`: the player's own save, the cloud on; the user's, 2026-12-17), marked asked as it is queued. Either answer is recorded as it is pressed (`Cloud.send_feedback`'s `enjoying`); "Could be better" opens the feedback popup, Yes goes nowhere during the beta. (DESIGN.md: "Open a first run on the comic")
- **Have every tip spoken, by the hero or an NPC, never a narrator** (the user's rule, 2026-09-26; a fourth `TIPS` entry names the portrait). The copy is the user's own, word for word: change it only when asked. (DESIGN.md: "Tips", "Spoken tips (2026-09-26)")
- **Keep tip copy in voice:** a short title-case title, then two or three plain sentences, what happened and what to do, naming a button by its picture and corner. No system words, no dashes, nothing Pixellari may not draw. (DESIGN.md: "Keep tip copy in voice")
- **Give every tip in `TIPS` its rule in `_tip_due`,** which logs an error for an id it does not know. (DESIGN.md: "Tips")
- **Check a tip where its thing becomes true** (`_open_fight`, `_on_combat_finished`, `_on_player_arrived` for `first_town`), never in `_close_town`, which is also the way onto the black screen. (DESIGN.md: "Tips", "The cave felt")
- **Pause a fight under a tip,** one over it or one already up as it opens. (DESIGN.md: "Tips")
- **Owe a tip's step only from when the tip is queued** (`SPOTLIGHTS`, an id in `inventory.tips` until `_step_taken`; the user's ask, 2026-10-29), so an old save is never forced. `_spotlight` runs every frame, lighting `_step_target` and never over a tip, a pop-up, a fight, a camp, a town (but the way out and unopened tabs) or the black screen. (DESIGN.md: "Tips")
  - **Owe `AUGMENT_STEP`, a step with no tip, as the first Augmentation drops** (`_on_orb_gained`; the user's, 2026-10-29), walked as the orb's; "Dang yo" (`augmented`) is due once a Broken Sword swings.
  - **Walk the first node into the tree** (`step_stone`, `STONE_TAPS`; the user's ask, 2026-12-10): the star, the node, a free slot (`BagPage.free_slot`), its two lines under a mouse too; outside `_tutored`.
  - **Walk the first node past tier I into a slot only its tier reaches, with no tip** (`DEEP_STEP`, `DEEP_TAPS`, owed once by `_check_tips`; the user's, 2026-12-16): the hero says nothing, only the lines over the shade. (DESIGN.md: "Tips")
  - **Write the orb's three taps over the shade under a finger** (`ORB_TAPS`, `Spotlight.say`; the user's ask, 2026-10-29), at the window's top under the held orb's card, the line the player is on in ink.
- **Walk a save that has never transcended to her warning the first time it stands in a town with a wall down** (`_way_out_owed`, `WAY_OUT_ASKED`, `TownPage.way_out_target`; the user's ask, 2026-11-05): her tab, then her mark, whatever the purse, and the warning's Cancel frees them. It is the one step a town shades, worked out from state, outside `_tutored`, and her chest line waits behind it. (DESIGN.md: "Tips")
- **Flash a corner button until its first press and never again** (`_flash`; the user's rule, 2026-09-30); seen ids live in `inventory.tips`, and the skill tree's button pulses on state (`_pulse`). (DESIGN.md: "Tips")
- **Work the red pip out from state,** in `_show_corner` and after every save (`_mark_new`; the user's ask, 2026-10-07); the chest wears it only for a first of its kind (`BAG_FIRSTS`, the user's, 2026-10-10), the item filter only until its first press (`FILTER_OPENED`, 2026-12-09). (DESIGN.md: "Tips")
- **Put a banner down only through `Banner.close`.** It wears its X from the start and goes after `Banner.HOLD`, never while the mouse is on it or under a finger (the user's rules, 2026-09-29, 2026-10-03, 2026-10-09). (DESIGN.md: "The banner")
- **Hold a banner while a pop-up is up** (`_popup_up`, `Banner._held`). A fight ending does not put one down, and a swing never touches it before its time has run out. (DESIGN.md: "The banner")
- **Raise a new unique's banner before `ledger.add_loot`** (`_on_loot_dropped`), the last moment `uniques_found` can still answer "is this new?". (DESIGN.md: "The banner")
- **Notice achievements on every save** (`save_written`, deferred, to `_check_achievements`), never while the black screen is up, nor over a refused or reset save. (DESIGN.md: "Achievements")
- **Record a fight before `ledger.bank_kills`** (`Achievements.record`, in `_on_combat_finished` and `_exit_tree`); a descent counts only the depth it wins, and `_pay_salvage` ticks `discarded`. (DESIGN.md: "Achievements")
- **Set `UniqueTable.ranks` from `Achievements.ranks` as the save loads and after every climb.** (DESIGN.md: "Achievements")
- **Show each changelog version once,** through the tip queue as the one plain panel left (`Settings.changelog_seen`, written as it is queued; a Reset does not bring it back). A new version is a new `## vX.Y.Z (YYYY-MM-DD)` heading with `### ` sections on top of `CHANGELOG.md`. (DESIGN.md: "Changelog")

### Touch and keys
- **Treat Android's back button as Escape** (`_notification`; `quit_on_go_back` is off), and a tap where an aimed spell can do nothing as a right click. (DESIGN.md: "Under a finger")
- **Let a finger's first tap on an aimed tile only choose it;** the next there does the deed (`Cursors.applies` in `_on_cell_aimed`; the user's, 2026-10-10). (DESIGN.md: "Under a finger")
- **Give Escape to a tip first,** then the pages, the town and the tile panel in one press. A fight gets the key first unless the bag stands over it (`page_up`), and the bag answers for its question, held orb and selection before it closes. (DESIGN.md: "Escape")
- **Do nothing on Escape under the black screen, a camp or a dark run.** (DESIGN.md: "Transcending", "Camps", "Auto-chart (2026-12-09)")

## Gotchas
- **Round with `roundf` / `maxf`, never `roundi` / `maxi`,** which overflow at 9.2e18, and print with `%s`, never `%d`. `round()` / `max()` return a Variant and will not parse under `:=`. (DESIGN.md: "Format growing numbers")
- **A pass-through Control nothing handles lets a press reach the fight's `_unhandled_input`** (checked in a real window, 4.7); headless pushes never reach the GUI, so a test cannot show it. (DESIGN.md: "The corner")
- **Defer `_slide_character` to the frame's end,** or a page swapped for another bag page slides the panel twice. (DESIGN.md: "The corner")
- **A scaled Control is drawn about its `pivot_offset`:** the banner's placement accounts for it and re-runs on the panel's `resized`. (DESIGN.md: "The banner")
- **Mid-fight, the hit sounds and a Book of Dread put on are not followed** (`weapon_kind` is read in `_build`). (DESIGN.md: "Bag over a fight")
- **Health, energy shield, regen, leech and the resistances are gone,** with the hat, robe, slippers and Sapphire Amulet built on them; **the enemies' strikes, armour and dodge went on 2026-11-05** (the user's). (DESIGN.md: "Turn the strikes on here")
- **`screenshot_ui.gd` runs under `Anim.NONE`,** so its shots are of settled pages. (DESIGN.md: "Sliding panels")
- **No test starts the game through the landing page,** which on a real start has read the settings and gone full screen already (`landing.gd`); `test_ui_pages` builds it as a page, where it reads and writes nothing (`_real`). (DESIGN.md: "Never pass Settings around", "Landing page (2026-10-11)")
- **Put a landing picture in `Assets/Landing/` before `landing.gd` names it:** the script preloads every one, it is the main scene's, and `test_cloud` loads it. Size the page (`_page.size`) last in `_fit`, after everything in it has its width. (DESIGN.md: "Landing page (2026-10-11)")
- **`CHANGELOG.md` is packed only by `export_presets.cfg`'s include filter** (`test_inventory` checks it). (DESIGN.md: "Changelog")
- **A cave from before 2026-10-09 could stand walls out,** so `CaveSense.felt` asks that its cell is land. (DESIGN.md: "The cave felt")
