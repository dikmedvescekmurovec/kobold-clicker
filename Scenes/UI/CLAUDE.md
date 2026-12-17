<!-- Loaded automatically when a file in this folder is read. Rules only: the reasoning behind them is in Scenes/UI/DESIGN.md, which is read on demand. The project overview is in the root CLAUDE.md. -->

## UI code (`Scenes/UI/`)
Everything is built in code, drawn in panel pixels and scaled by the main scene's `ui_scale`. **Read `DESIGN.md` here before changing how a widget looks or is laid out** -- it holds the why. The bag's and the character sheet's design reasoning is in `Scenes/DESIGN.md`.

Where a rule's full text is: `(DESIGN.md)` means under a heading that is the rule's own title, `(DESIGN.md: "x")` under the heading `x` -- a file's name is its full description (functions, constants, signals, its page's rulings), in the last section, *Reference*. A pointer on a group's heading covers the rules under it that have none, and an indented rule shares the pointer of the rule it hangs from.

## Rules

### Layout: whole scales, the room, the sheet held upright
- **Use whole-number scales only** (`PIXEL`, `Doll.SCALE`, 2:1 orb icons on an even offset), so a sprite pixel stays square. (DESIGN.md)
  - **Pick `ui_scale` with `UITheme.pick_scale`:** the largest whole one leaving 324 x 576 panel pixels (`MIN_SHORT`, `MIN_LONG`). A window under `MIN_LONG` across, held upright, is `UITheme.narrow`. (DESIGN.md: "ui_theme.gd")
- **Stand every page in the room the main scene hands it** (`area`, set in `_layout_ui`), through `UITheme.dock`, never against the window itself. A new page gets an `area` and a `layout()` that docks and applies `UITheme.EDGE`. (DESIGN.md)
  - **Held upright, dock a page as a sheet along the foot of its room:** centred at its own width, as tall as what it holds (`natural_height`), never more than half the window -- but the guide, which takes its whole room under the corner's column and `NOTCH_ROOM` (`dock`'s `whole`, `main_scene._under_column`). (DESIGN.md: "ui_theme.gd")
  - **Let `dock` run the page's `layout` once more the next frame** (`again`, `_settle`): a flow measures its height only as it lays out. (DESIGN.md: "ui_theme.gd")
- **Budget 324 panel pixels across held upright, not 576:** what stands side by side across a monitor stacks, wraps or narrows there. Check a new panel at `--resolution 324x576` as well as at the default. (DESIGN.md)
  - **Give a new page, or a new state of one, a line in `_pages` of `tests/test_ui_pages.gd`** (every page, headless, in four windows; `KOBOLD_LAYOUT_DUMP` writes the layouts as JSON).
- **Put a panel's long part in `UITheme.scroll()`,** with what must stay in reach pinned above or below it: a page that outgrows a 648 px window scrolls rather than running off the foot. (DESIGN.md)
  - **Show a scroll bar only on the skill tree's scrolls** (`SCROLL_BAR`, `SCROLL_MODE_AUTO`); `UITheme.scroll` is barless and down-only. (DESIGN.md: "ui_theme.gd")
- **Work widths out by arithmetic, not taste:** six `OrbSlot.SIDE` and five `ORB_GAP` fit `BagPage.WIDTH` (`test_ui_theme`), and `Doll.SOCKETS` keep 40 px sockets apart (`test_inventory`). (DESIGN.md)
  - **Treat `TownPage.BODY_WIDTH`, `ROW_GAP` and `TranscendPage`'s `CURSE_*_WIDTH` as budgets,** not taste. (DESIGN.md: "town_page.gd", "transcend_page.gd")
  - **Keep the left pages at `BagPage.WIDTH`:** the skill tree never narrower than the bag, its list scrolling in its box, never widening the page. Only the roster is wider. (DESIGN.md: "skills_page.gd")
- **Fit three panels in a town's 576 panel pixels:** the bag's grid and the town page's width never move, and the doll stands between them. (DESIGN.md)
  - **Keep `TownPage` as tight down the page as across:** all under the counter's name in `_scrolled`, the tabs and name pinned above, Buy and Restock below. Measure anything added both ways (`Scenes/Town/DESIGN.md`).
  - **Held upright, take `BagPage.least_height()` from the counter** (`LEAST_ROWS` of the grid, and the doll). (DESIGN.md: "bag_page.gd")
  - **Held upright, pin the bag to the top over the counter, the doll its Equipment tab in the grid's place** (`BagPage.tabbed`, set in `_layout_ui`; the user's sketch, 2026-10-29). Either tab asks the counter for the same room. (DESIGN.md: "The bag over the counter, the doll a tab (2026-10-29)")
  - **Held upright, stand a town's two sheets at a fixed height** (`dock`'s `fill`): the bag and the counter fill their halves whatever they hold, the rest scrolling. (DESIGN.md: "The mobile pass (2026-11-08)")
- **Assemble bars from parts with no separation,** each blown up through its minimum size, not the node's `scale`; `HealthBar._init` and `KillPips._init` assert the sprites still measure what the consts say. (DESIGN.md)
  - **Show at most `KillPips.SHOWN` (10) pips,** so `width_for(slots)` is `mini(slots, SHOWN) * WIDTH`; `HealthBar.TROUGH` is the same width in every tier. (DESIGN.md: "kill_pips.gd")

### Fonts and words
- **Use two fonts, each at its native size:** Pixellari 16 for a name, a heading or a button face (`PanelLabel`); Ark Pixel 10 for any line of a block (`SmallLabel`, `UITheme.label(.., .., true)`, `ItemDetails.line(.., true)`), 12 under Larger text (`UITheme.small_size()`). (DESIGN.md; the why: "Why there are two fonts")
- **Write no descriptive text on a page** (the user's rule, 2026-09-30): no sentence saying what a field is for, how a rule works or what a number means. Controls, values, headings, an empty state and a refusal only; anything more is a tooltip, and only when asked. (DESIGN.md)
  - **Explain only on the guide** (`GuidePage`, the user's exception, 2026-11-06), and keep it true: a change to a concept's rules is a change to its section's words in `SECTIONS`. (DESIGN.md: "guide_page.gd")
  - **Say what a leaderboard counts in one line under its tabs** (`LeaderboardPage.BOARDS`; the user's ask, 2026-12-09), the one other line that explains. (DESIGN.md: "leaderboard_page.gd")
  - **Open a guide section in the list's place, never unfolded under it** (the back arrow at the foot beside the previous and next sections', its title on the bar), and see a new one as it is opened, never as the page closes. Bold only a button pressed or a term where it is explained. (DESIGN.md: "guide_page.gd")
- **Write the guide and the changelog in `Changelog.markdown`'s Markdown** (`###`, `- `, an Array a table row, `**` bold, a key in backticks its picture, a row of three cells [picture, name, value]); keep a table's value short, since it never wraps. The body font has no bold, so `Changelog.rich` strikes a run twice, but for `m`, `w`, `M`, `W`, drawn bold by hand (`DRAWN`). (DESIGN.md: "changelog.gd")
  - **Say why a button is dead in its tooltip, never as a line on the page** -- Buy, Restock, Upgrade and Lock alike. (DESIGN.md: "town_page.gd")
  - **Give a counter no Buy heading and no helper sentences;** an empty state is the only line it writes. (DESIGN.md: "town_page.gd")
  - **Write nothing under a black-screen card** (the user's, 2026-10-30), and stand Take on a curse only once a skull is had. (DESIGN.md: "transcend_page.gd")
- **Write a curse's sentences to be understood, not to fit** (`Curses`): they wrap and the table scrolls, so a new curse never means cutting an old one's words. (DESIGN.md: "transcend_page.gd")
- **Give a level's heading marks, not words,** on one line: Clear a bare bin, in a town that buys gear coins (`SELL_ICON`); Auto went 2026-12-16 (the user's). Tests find it by its tooltip. (DESIGN.md)
- **Make Back the arrow, `UITheme.back_button(tooltip)`, never the word;** only the verdict of a won tile or an ended run leaves by a word, Collect. (DESIGN.md)
- **Call the tree "Skill tree" everywhere** (`SkillsPage.TITLE`), and what goes in it a node. (DESIGN.md: "skills_page.gd")

### Palette
- **Draw in ENDESGA 64 only** (`Palette.E64`): `test_ui_theme` holds `Palette`, the theme sheet's pixels and every colour in this folder's other scripts to it; one that is not stands on its `OFF_PALETTE` with its reason. (DESIGN.md: "palette.gd")
- **Hold a word on the cream to its contrast:** `TEXT`, `TEXT_SOFT`, `SLOT_TAN_DK`, `LEAF`, `ICE_DK`, `RUST`, `BRICK` (4.5:1), a rarity's 16 px name (`ItemRarity.TEXT_COLORS`, `GOLD_TEXT`; 3:1). (DESIGN.md: "palette.gd")
  - **Never write a line on the cream in the bright ones** (`GOLD`, `FRAME_GOLD`, `FRAME_GOLD_DK`, `LEAF_LT`, `BRICK_LT`, `ICE`, `STONE_LT`): they are for fills, frames and words outlined on the backdrop.
  - **Leave `PANEL_CREAM` (f6ca9f, the user's pick), `SLOT_TAN`, `SLOT_TAN_DK` and `BUTTON_BROWN` as `tools/ui_kit.py` `UI_FIXED` picked them,** so a slot drawn in code matches the art.
- **Keep `Palette.GOLD` for the unique rarity step,** never currency text (`TEXT_SOFT` there). A unique's name is gold at 16 px, its effect sentence ink between gold lines: gold at 10 px on cream cannot be read. (DESIGN.md)
- **Write stat blocks on `TextPanel`, never wood:** the darker half of the rarity ramp is for cream panels, the ring half for backdrops. (DESIGN.md)

### The theme's parts
- **Set `theme_type_variation` on a plain `Button`** and Godot drives hover, press and disable; `Wood*` buttons stand on `WoodPanel`, `Light*` on `TextPanel`. (DESIGN.md)
  - **Make the one press a counter is there for green** (`UITheme.GO_BUTTON`: Buy, Accept, Claim, Upgrade); Restock, Lock and the way out stay brown. (DESIGN.md: "town_page.gd")
  - **Give `BareIconButton` (`UITheme.BARE_BUTTON`) the `_brown` cut of a mark, never the cream one.** (DESIGN.md: "ui_theme.gd")
- **Build a button gold moves through with `UITheme.priced_button`:** its word is the button's own `text` (tests find it by `begins_with`), its figure and coin a child named `PRICE_NAME`, read with `price_of`. Never `"%s %s" % [word, price]` with `icon = Coins.icon()` again. (DESIGN.md)
  - **Make every priced square one cell, `TownPage._cost_cell`** (`_price_cell` is it with the coin): the figure `TEXT_SOFT`, or `BRICK` while the purse or the orbs held cannot cover it. (DESIGN.md: "town_page.gd")
- **Draw a table with `UITheme.table_row`s in a `vbox(0)`, and with nothing else.** Pass `width` when it stands in something that sizes itself round its contents (a card); `can_stack` false never drops a value under its name. (DESIGN.md)
- **Fold no page's sections** (the user's, 2026-12-09, the character page's accordion gone): a heading over what is under it; `Accordion` is left for the guide's caret. (DESIGN.md: "Make a section heading that says what is under it an `Accordion`")
  - **Make a sub-heading inside a counter `UITheme.section`,** as the tile panel's Services and Modifiers are. (DESIGN.md: "town_page.gd")
  - **Keep what is folded or filtered for the session, never in a save:** the bag's filter tab (`_filter`). (DESIGN.md: "accordion.gd", "bag_page.gd")
- **Free children with `UITheme.clear`, not bare `queue_free`:** a queued child still counts in hit-tests and minimum sizes until the frame ends (`test_ui_theme` reads the scripts for it). One node swapped for another is `remove_child` then `queue_free`. (DESIGN.md)
- **Stand tabs (`TownPage.tab_faces`) on `tab_line`, never on a separate `rule`,** which would run under the open tab too; the bag's filter and the leaderboards wear the same faces. The town's own hang off its left edge as the bag's do, all `BagPage.TAB_TALL` (`BagPage.dress_tab`; the user's, 2026-12-08). (DESIGN.md: "town_page.gd")
- **Keep `UITheme.notch_places(size, bar)` the same arithmetic as the kit's preview** (`tools/ui_kit.py`). (DESIGN.md: "ui_theme.gd")

### Popups and questions
- **Make every popup behave like the rewards' panel** (the user's rule, 2026-09-25): a `titled_panel` with no X (an empty `on_close`), left by a button at its foot and by Escape, brought up by `Juice.popup` and taken away by `Juice.pop_out`. (DESIGN.md)
  - **Let go of the holder at once:** `_confirm`, `_told`, `_tip_panel` go null before the shrink ends, so the next question or deed never finds the old one.
  - **Never size a popup's holder:** `Juice.popup` stands it over the whole window, and again however the window is resized. (DESIGN.md: "Popups over the whole window, after the review of 2026-10-10")
  - **Ask `Juice.leaving(panel)` before a button answers:** the buttons can be pressed for the `LEAVE_TIME` the panel shrinks, and a second press is no second answer.
  - **Close a page's popup as the page hides** (`BagPage`'s and `TownPage`'s `visibility_changed`), or `asking()` / `telling()` hold every hotkey and banner behind a question nobody can see.
  - **Pass `win` (the wash and sparks) only for something gained,** never on a question or a tip; name the panel (`CONFIRM_PANEL`, `TOLD_PANEL`), the wash being added before it in its holder.
- **Stand a cleared board's reward on no panel, with no header and no X** (the user's, 2026-11-05): the one popup that breaks the rule above, left by Skip under its chest, which forfeits it, and by Escape, which keeps it waiting. (DESIGN.md: "bounty_rewards.gd")
  - **Ask `Juice.leaving` and `_rising` before a Take or Skip answers:** a plate still rising is not chosen yet, and a second press must not reach the reward waiting behind this one.
- **Bring a page to the front with its popup** (`move_to_front()` in `BagPage._ask` and `TownPage._open_told`), or held upright the question stands under whichever page came later in the layer. (DESIGN.md)
- **Ask before Sell all and the bin, through `BagPage._ask`:** Cancel beside the verb, and "Don't show this again" beside a toggled `BrownIconButton` named `TICK_NAME`, never a Godot `CheckBox`. A ticked Yes writes `SKIP_CONFIRM + id` into `inventory.tips` (`_remember`). (DESIGN.md: "Give a level's heading marks, not words")
  - **Spend an orb only once it has landed:** `_apply_orb` is the deed, and the shelf redraws from its `written`, not after `craft_held` returns. `_craft` asks first only where the orb costs more than itself: a Transmutation lowering a rarity, a working node going inert (the user's, 2026-12-16), each with its tick.
  - **Ask a second time about a level's uniques** (`_drop_level`, under `Settings.uniques` Ask): the tick keeps the answer in `Settings.uniques` (Sell or Keep), never in `tips`. A lone piece's own Sell or Discard asks nothing.
- **Ask every time before an heirloom's Discard** (`_ask(..., can_skip false)`), and hold a banner behind any question (`BagPage.asking()`). (DESIGN.md: "bag_page.gd")
- **Build the fortuneteller's answer as `BagPage._ask` is built** (`TownPage._tell`, `_place_told`): a ticked Dismiss writes `SKIP_TOLD + reading` into `inventory.tips`, Escape reads no tick, and the appraisal alone offers none. (DESIGN.md: "town_page.gd")
- **Let no key past `CloudQuestion` or `CloudLoading`** (no X, no Escape; every key taken in `_input`) **or `TextPrompt` and `FeedbackPrompt`** (each eats every key its box leaves), so no hotkey opens a page under them. (DESIGN.md: "cloud_question.gd", "text_prompt.gd")
- **Hold `FeedbackPrompt` up while its send is out** (every control greyed, Escape ignored), and keep the taps and the line on a refusal and in `draft` on a Cancel. (DESIGN.md: "feedback_prompt.gd")
  - **Ask for taps before words** (`TOPICS`; the user's, 2026-12-17): a picked topic opens a small line under itself, and one labelled line stands at the foot, never a box to fill.
- **Lay `Comic` out from `Assets/Comic/comic.json` alone** (`build_comic.py`): a page whole across a window, a webtoon column at one whole zoom held upright. Every click is its own; Skip and Escape let it go whole, by its own `leave()`. (DESIGN.md: "comic.gd")
- **Give `DialogueBox` no button:** every click anywhere is its own (every child `MOUSE_FILTER_IGNORE`), it leaves by its own `leave()`, not `Juice.pop_out`, and only a `TIPS` entry with a fourth element raises it. (DESIGN.md: "dialogue_box.gd")
  - **Put the hero's portrait on the left, everyone else's on the right** (`PLAYER`; the user's rule), every frame `PORTRAIT_HEIGHT` tall, stacked top to bottom.
  - **Have the speaker babble as a page comes in** (`VOICE`): a syllable every `LETTERS_PER_SYLLABLE` letters, each cutting off the last (the user's ask).

### Cards and tooltips
- **Keep every card cream (`TextPanel`), a plain tooltip too:** set `tooltip_text` as ever and `TipCard` writes it (tests find buttons by that text). Never turn Godot's own tooltip back on (`gui/timers/tooltip_delay_sec` in `project.godot`), never write a card in the wood half of the palette. (DESIGN.md)
  - **Make only a tooltip wait** (`TipCard.DELAY`); the item, orb and skill cards are up at once.
  - **A press on a greyed button puts its tooltip up at once** (`TipCard._told`; `REFUSED` on a greyed square that is no button; the user's, 2026-11-06), so a dead button's tooltip is always its reason. (DESIGN.md: "tip_card.gd")
  - **Keep a tooltip beside its control while it is up** (`TipCard._place` every frame), so one over a popup still settling follows it. (DESIGN.md)
- **Serve every square with the one `ItemCard`** (the main scene's, on layer 3, over the pages and a fight), which finds squares through `ItemSlot.GROUP` (`slot_at`). (DESIGN.md: "item_card.gd")
  - **Steer a square's card through its metas:** `ItemCard.BESIDE`, `KEYS`, `NO_COMPARE`, `ALT_CARD`, `STAYS`, `PINNED`, `UNDER`; `TipCard` reads `NOW`, `KEY` and `TOP` (centred at the window's top: the sheet's attributes).
  - **Write the second (Alt) card only in `ItemCard.write_second(slot)`:** what the swap takes off (`worn_for`); when nothing would come off there is no second card and no Alt hint (the user's, 2026-10-29). A ring with both fingers on picks its finger by the card's 1 2 (Alt+1 / Alt+2 or a tap; `choices`, `_choice`).
  - **Put the card away at a press, but never at a craft:** with an orb held it stays (`hovered`, `Cursors.holding`, `_orb_press`) and is lit (`BagPage.crafted` -> `shine`). It is the pressed place that goes quiet, not the piece: a redraw makes new squares, a shelf new `Item`s.

### Squares, presses and cursors
- **Leave a bag square deaf to the mouse,** so the grid's and the doll's handlers see every press and work out the square from the cursor (`_index_at`, `Doll.socket_at`); an `OrbSlot` is the opposite on purpose. (DESIGN.md)
  - **Let a filled `ItemSlot` join `GROUP`,** which is how `ItemCard` finds it; a `teaser` stays out, so the card writes nothing beside it. (DESIGN.md: "item_slot.gd")
  - **Lay the rarity frame over the icon** (`FRAME_NAME`), so the icon stays child 0. (DESIGN.md: "item_slot.gd")
  - **Centre an icon by its own size** (`ItemSlot.icon_at`): a skill node's is 38x32, a peak a connector on each side of the stone (the user's, 2026-12-09, 2026-12-11). (DESIGN.md: "item_slot.gd")
- **Stand a selected piece's buttons in `BagPage._actions`, beside its square** (stacked, no Back); tests find them with `_deep_button(page._actions, ..)`. Escape clears the selection first and closes the bag only on a second press. (DESIGN.md)
  - **Let a click select a square and nothing more:** no stat block, the hover card saying what the piece is past the buttons (`ItemCard.BESIDE`, `_place_actions`). (DESIGN.md: "bag_page.gd")
  - **Press the open square's own buttons for Shift-click and Ctrl-click** (`_press_action`), so every refusal is the grey button's; a square names its keys in `ItemCard.KEYS` (`_bag_keys`). (DESIGN.md: "bag_page.gd")
- **Ask for the hand wherever a press does something:** a button gets it for nothing (`Cursors.install`, run before the main scene's first button), anything else through `Cursors.wear`, or `Cursors.over_squares` from the `gui_input` of a Control answering for squares that take no mouse. (DESIGN.md)
  - **Set `Input.set_default_cursor_shape` where no Control lies under the mouse** (`HexMap._point`, `CombatScene`).

### Drag and drop
- **Lift a piece by a mouse's travelling press or a finger held `LIFT_HOLD` first** (`BagPage._lifts`, `_finger_lift`, `_lift`: `force_drag`; the finger the user's, 2026-11-08), while a finger's quick drag, and a mouse's from bare panel, still scroll. The smith's counter takes a drop too (`TownPage.piece_dropped`). (DESIGN.md: "Keep drag and drop a mouse's alone", "The mobile pass (2026-11-08)")
  - **Drag the item itself, never an index:** loot arriving mid-drag moves every index.
  - **Call the button's own handler at a drop** (`_on_equip_pressed`, `_on_unequip_pressed`, `_place`, through `set_drag_forwarding`), so every refusal is the button's.
  - **Open nothing at a lift** (the user's), and dim what cannot take the piece (`Inventory.can_equip`, `SkillTree.can_place`) while `_lifted` is set; `NOTIFICATION_DRAG_END` clears it.
  - **Find the drop square (`DROP_MARK`) every frame from the mouse** (`_drop_square` in `_process`), not from Godot's drop callbacks, which never say the cursor has left.
  - **Count the doll's click as it lets go,** as the grid's and the tree's do, or the redraw its press caused cuts the drag off.

### Touch
- **Let a finger's drag reach every scroll:** `UITheme.scroll()` turns whatever STOPs a press inside it to PASS (`FingerScroll`), so a button or card no longer hides the drag. A Control that accepts its own press still keeps it. (DESIGN.md)
  - **Move a finger's scroll with the finger, never Godot's touch drag** (`FingerScroll._gui_input`, from where the press began). (DESIGN.md: "The mobile pass (2026-11-08)")
- **Give a finger a tap for everything hover, Alt and a right click do** (`Cursors.touched`): what hover shows a tap shows, a tooltip is a held finger, and what only Escape or a right click undoes needs a tap too. (DESIGN.md)
  - **Let a tap select and the next tap on the same thing apply** (the user's rule, 2026-10-10): every press that spends, a new one too, asks `Cursors.applies(what)` first, and leaves the thing's card or panel to come up.
  - **Treat an orb in the bag's tray as the tool, not the thing:** a tap picks it up and says nothing, a held finger reads it (`OrbSlot.picks_up`).
  - **Let a tap on a shelf square only pick it, and only Buy (or Trade) spend** (`TownPage._pick`, its card pinned, Buy greyed with none; the same tap again puts it back). (DESIGN.md: "The mobile pass (2026-11-08)")
  - **Let a tap on a card do its square's deed where the page says so** (`ItemCard.tap` -> `BagPage.card_tap`, the black screen's bags too: `TranscendPage.pages`; a shelf's `TownPage.card_tap`): an orb in hand, or a point on a node. (DESIGN.md: "The mobile pass (2026-11-08)")
  - **Spend a held orb under a finger only by a tap on the piece's card** (the user's, 2026-12-10): a tap on the piece, the first or the tenth, only puts the card up (`BagPage._orb_on`). (DESIGN.md: "The mobile pass (2026-11-08)")
  - **Keep a held orb's card up under a finger, centred at the window's top** (`BagPage._show_held_card`; the user's, 2026-10-29), clear of the pieces it is pressed on.
  - **In a test, set `Cursors.touched` yourself** and add one to `Cursors.taps` between two taps: a test's events are a mouse's.
- **Let a finger held on a skill node go on spending** once its second tap has learned (`SkillTreeView.repeating`). (DESIGN.md: "skills_page.gd")
- **Show the item card at a tap and keep it until the next tap lands elsewhere,** or on its own square, which puts it away (`_tapped_away`); the worn card is always the second, and no key row is written. (DESIGN.md: "item_card.gd")
- **Bring a tooltip up under a finger held `TipCard.DELAY`:** a button held to be read is disabled and enabled again, which drops its press. (DESIGN.md: "tip_card.gd")
- **Let the X answer in `UITheme.TOUCH_TARGET` round it on a touchscreen** (`_widen_for_fingers`); a finger may wobble `Cursors.TOUCH_SLOP` and still tap. (DESIGN.md: "ui_theme.gd", "cursors.gd")
  - **Let a level's marks answer past their 16 px on a touchscreen, only into air** (`BagPage.HeadingMark`; the user's, 2026-12-09). (DESIGN.md: "The mobile pass (2026-11-08)")

### The bag, the doll and the orbs (DESIGN.md: "bag_page.gd")
- **Redraw an open bag for a find with `refresh_items`, never `refresh`:** once at the frame's end, the grid, its count, the open piece's buttons and the tree's Spend all, never the doll or the tree's rows (2026-12-16). (DESIGN.md: "Redraw an open bag for a find with `refresh_items`")
- **Save through `_save()` after every change;** it does nothing without a path, so a transcension's bag (`transcending`, the fifth argument) writes no file.
- **Keep `_purse` the player's** (gold, orbs, tips, the one thing ever saved) on the heirlooms' page too: `BagPage` with a fourth argument `true`, over `inventory.stash()`, with no Auto, bin, Sell or count.
- **Make no heirloom in the ordinary bag:** Make heirloom (`_make_button`, asks first) stands only on a transcension's, where a selected piece gets no buttons.
- **Put the upgrade arrow only on a piece Equip would take** (`is_upgrade`, `Inventory.can_equip`), never over a greyed Equip, and ask for it only until the first wall falls in any world (the user's, 2026-12-14).
- **Show only the doll in the sheet:** what a selected piece would replace is the hover card's under Alt, and Equip's tooltip names what it takes off (`Equipment.displaced_by`).
- **Let a level's bin and Sell all take only what the open filter tab shows** (`Inventory.discard_level(.., slot)`); never hide a level holding nothing at all, and keep a hidden piece selected. (DESIGN.md: "The bag's filter tabs (2026-10-07)")
- **Pass a locked piece by in Sell all and the bin** (`Item.locked`, in the save; `Inventory.discard_level`): its own Sell is greyed too, its own Discard still takes it. Its toggle reads "Never sell", never Lock, the smith's word. (DESIGN.md: "Give a level's heading marks, not words")
- **Stand loadouts 1 2 3 over the doll once the fifth wall is down** (`_loadout_row`, never on the black screen's pages; keys 1-3 through `loadout_button`), the worn one green; a remembered bag square wears the bookmark (`_kept_mark`). (`Scenes/Items/DESIGN.md`: "Loadouts (2026-11-06)")
- **Use an orb one way: pick it up, then press it on a piece** (the user's rule, 2026-10-01; `_armed`, `_craft`): with a piece open the tray's press leaves it open, its card pinned (`_pin_for_orb`; the user's, 2026-12-11), so the next press on it or its card spends it there. (DESIGN.md)
  - **Only ever assign `_armed`, never work round it:** its setter makes the orb the cursor (`Cursors.hold`) and emits `held_changed`.
  - **Put a held orb down for Escape and a right click in `_input`,** since a panel would eat them before `_unhandled_input`.
  - **Craft a vendor's shelf piece through the bag's `craft_held(item, written)`:** `written` (`VendorStock.put`) runs between the change and the save, so the shelf and the orb go down in one write.
  - **Never sell an orb:** the tray crafts at every counter, and at an orb vendor too a press picks the orb up (`test_town`).
- **Keep the runes in the tile panel, never the bag** (the user's, 2026-12-09): a press on a lit square of its row picks one (`TilePanel.rune`) and Apply Rune, in Farm's place, spends it; it stays picked until the last is spent or it is pressed again. (DESIGN.md: "Runes from the tile panel (2026-12-09)")
- **Stand the doll at every counter** (the user's, 2026-10-07; `shop(services)`).
- **Sell what the open tab buys, not what the town has:** one counter is live at a time, and `BagPage._buys` is the one place that asks. (DESIGN.md)
  - **Sell nothing at the board's tab:** `_buys` is false for every service but `GEAR` and `ORBS`, so Discard stays Discard and the tray still crafts. (DESIGN.md)
  - **Sell gear in every town, at every tab** (the user's, 2026-12-08): the main scene adds `GEAR` to whichever tab is open, merchant or not, so a level's mark never throws away in a town.
- **Hand between the two pages only the piece that is open** (`TownPage.offer_changed` -> `BagPage.offer`, `BagPage.selection_changed` -> `TownPage.bag_changed`, wired in the main scene): never a second path for a bought piece. (DESIGN.md)
  - **Draw nothing of a shelf piece in the bag:** `offer(item)` is only the counter's redraw of it.

### Towns and bounties (DESIGN.md: "town_page.gd", "bounty_list.gd")
- **Save every purchase and every blow** (`TownPage`); `view` and the bag's `craft_held` are set on it from outside, and only the board and the fortuneteller read `view`. Every deed ends in `_deed_done` (save, redraw, `offer_changed(null)`).
- **Give every service a tab:** `COUNTERS` is `TownServices.ORDER`, and one `_fill` has no counter for says so (`push_error`) and draws nothing.
- **Call `BountyBoard.clear` before `restock` in the Claim that clears a board,** and keep the claim's order in `take_choice(index)`: `item_claimed` -> `note_unique` -> `add`, orbs to the tray, then save.
- **Open a town on its board,** the one tab every settlement has; it has no Show.
- **Write a bounty out in one place, `BountyList.row`,** which the board and the journal both call; terrain swatches are `HexTileset.env_icon`, never a second set of art. (DESIGN.md)
  - **Always show where a bounty lives** (the user's, 2026-10-07; no Info button): its level as a `UITheme.chip`, its environments as swatches, never which tile.
  - **Name an orb it pays in its tooltip, never as words;** `xN` never for one body. A tap puts a reward's tooltip up (`TipCard.NOW`; the user's, 2026-12-08).
- **Show no square, no smith and no counter name at the smith with a piece open** (the user's, 2026-10-07): the piece's whole `ItemDetails` block, then Upgrade over Lock pinned at the foot.
- **Give a fortuneteller's spell no name, over it or in its tooltip, and never say how often it was asked;** grey the mark alone when she refuses. A great spell emits `spell_aimed` and charges nothing.
- **Make the way out a square among the great spells, never a button of its own, and never grey it** (`TRANSCEND`, once a wall has fallen; `_ask_way_out`: a short purse greys only its Transcend).
  - **Name a tab for its service and leave her mark named for its reading:** `way_out_target` finds both for the first Transcend's shade, her mark scrolled whole into sight. (`Scenes/DESIGN.md`: "Tips")
- **Open the banishing as a screen in her list's place** (`_fill_banish`; the user's, 2026-10-10), its square never greyed; the deed saves and redraws in place, and a press on its grid counts as it lets go, not one that travelled.
  - **Give its back arrow and Restore no tooltip, and Banish none but her floor's** (the user's, 2026-10-10 -- the one button whose other refusals say nothing).
  - **Open Dissolve the same way** (`_fill_dissolve`, 2026-12-09): the orbs that can drop as `_orb_square`s, whose own press picks one. (`Scenes/Town/DESIGN.md`: "Hunt and Dissolve (2026-12-09)")

### The skill tree (DESIGN.md: "skill_tree_view.gd", "skills_page.gd")
- **Draw the tree as a list of wood shelves, one a node,** each a step in from the one it hangs off (the user's, 2026-12-10; `tools/qa/skill_list_m3.png`): the stone, its points on the level badge at its foot, its lines wrapping, on the black screen a placed node's grip at the far right. No name, rank bar or + button. (DESIGN.md: "The skill tree as a list (2026-12-10)")
  - **Share `INDENT_ROOM` out among a deep tree's steps** (`_step_for`: `INDENT` to four deep, then down to `INDENT_LEAST`; the user's, 2026-12-14), or the deepest shelves wrap a word a line. (DESIGN.md: "Deep trees and the grip (2026-12-14)")
- **Show every free slot while the tree's top-right toggle is on** (`all_slots`, `Settings.tree_slots`, on by default; the user's sketch, 2026-12-11), else only while a node is held (`fill`'s `fits`), but always on the black screen, dimmed where the held node cannot go (the user's, 2026-12-10). An elbow joins each row to its parent (`_draw`). (DESIGN.md: "Empty slots and elbows (2026-12-11)") Ring in solid gold (`RING_WIDE`) on its own edge each shelf it would replace and the node carried, never the root. (DESIGN.md: "The skill tree as a list (2026-12-10)")
- **Flatten the tree while its second toggle is on** (`flat`, `Settings.tree_flat`, beside the slots' toggle; the user's ask, 2026-12-11): no indent, no elbows.
- **Stand the auto-fill's toggle left of those two once the seventh wall is down** (`_tree_auto`, `Settings.tree_auto`, on by default), **all three `TREE_TOGGLE` square and green while on** (`GreenIconButton`; the user's, 2026-12-14). (DESIGN.md: "Empty slots and elbows (2026-12-11)")
- **Build the rows only when the root's slots, the stones, the free slots or the carried node change** (`SkillTreeView.fill`, `_shape`): rebuilding a grown tree at every point made a held press crawl. A rebuild keeps every row whose node looks the same (`_look`, `_kept`), and the bag keeps the tree itself across its redraws (`BagPage._standing_tree`, `_spare_tree`; 2026-12-16), labels being the phone's slow part.
- **Stand the tree in the ordinary bag's doll's place only once the star is pressed, never at a counter** (`BagPage.tree_open`, `_shows_tree`; the user's, 2026-11-05, 2026-11-08). Under the star the tree is the main panel, at most `TREE_MOST` across, and the bag beside it shows only the nodes (`tree_first`), which show nowhere else in a run: no filter tab (the user's, 2026-12-14). With nothing held it spends points; across a window a node's buttons keep to the bag, or they would hide the slots it is open for. (DESIGN.md: "The skill tree during a run (2026-11-05)")
  - **Held upright, give the star's tree two thirds of the sheet** (`TREE_BAG_SHARE`; the user's, 2026-12-09), and **stand Spend all beside its Reset** (`Inventory.fill_tree`, greyed on `why_not_fill`). (DESIGN.md: "The skill tree during a run (2026-11-05)")
- **Grey an inert node's whole shelf at full strength with `-` on its badge** (`grey.gdshader`, `INERT_MARK`; the user's pick over the fade), but not on the black screen, where it is about to wake. Its card says Inert, and a press on it says why (`tell`), its card going so the two never overlap. (DESIGN.md: "The skill tree during a run (2026-11-05)")
- **Say why a node from the bag cannot go in a slot when its tier is the reason** (`SkillTree.too_deep`, `BagPage._tell_too_deep` -> `tell`, at a press and over a drop; the user's ask, 2026-12-11).
- **Dim a shelf to `OrbSlot.DIM` while a node above it is short of full** (`SkillTree.ABOVE`, while spending; the user's, 2026-12-10): no point can go in yet.
- **Mark what something can go into (`_rings`) with a held orb's light round the whole shelf where points are spent** (`_light`, `orb_shine.gdshader` hollow, as `ItemCard.lights`, `LIGHTS`; the user's, 2026-10-10, 2026-12-11) **and a socket or a gold ring where a held node goes** (`RING`); the light shows at every animation level.
  - **Breathe the root's light until the player's first point ever is spent** (`teaching`, `Inventory.FIRST_POINT`), still at `Anim.NONE`.
  - **Flash a node's card as a point goes in** (`SkillsPage.learned` -> `ItemCard.flash`: the node's colour at `POINT_POWER`, no rays; the user's, 2026-10-10), a second light swelling on from where the last had got to; its shelf lit round the same way (`SkillTreeView.shine`, from `SkillsPage.learn`, hollow over the shelf, at `SHINE_POWER` to the orb's sound; the user's, 2026-12-11).
- **Count a press as it lets go** (`slot_pressed`): past `BagPage.DRAG_THRESHOLD` it drags the scroll, and held still it repeats where it is spending points (`repeating`), saved once as it lets go (`hold_ended`).
- **Move a placed node only by its grip, and only on the black screen** (`black`; the user's, 2026-12-14: no grip in a run, the whole shelf spends) (`grip_tapped` -> `BagPage._carry`, a tap then a socket's tap; `lift_asked` -> `_lift`, a drag), into an empty slot, its branch and points with it (`Skills.move`). A drag held near the scroll's edge scrolls it (`_scroll_at_edge`). (DESIGN.md: "The skill tree as a list (2026-12-10)")
- **Replace a node only by a node from the bag** dropped or tapped onto its shelf (`BagPage._put`), during a run too, over a working node as well; what it pushes out goes to the bag awake. (DESIGN.md: "The skill tree as a list (2026-12-10)")

### The other pages
- **Read every number on `CharacterPage` off the fight** (`_numbers`: `Encounter.armed(owner, totals)`, never `wear`, which wants a lineup), as the character panel's are. (DESIGN.md: "character_page.gd")
  - **Write a curse out there, never in a tooltip,** under a heading that never folds (the user's, 2026-12-09).
  - **Name a stat's row for its stat,** say where it comes from in its tooltip (`_sources`), and show one in `ALWAYS` at zero, so a fresh hero's page is never an empty frame.
  - **Mark a number that moved since the page was last put away** (`_change`, `_seen`), never the time played.
- **Change and save nothing from `CharacterPage` or `CollectionPage`;** the pencil only emits `rename_pressed`. (DESIGN.md: "character_page.gd", "collection_page.gd")
- **Write nothing from `TranscendPage`:** `finished` is the main scene's cue for the one write, `lost` stays public for `Inventory.transcended(lost)`, and what is taken lives in `Inventory.pending_curses`, cleared as the screen comes up. (DESIGN.md: "transcend_page.gd")
  - **Make one heirloom a transcension** (`_made`), and ask before Enter the new world (`_on_finish_pressed`): its "Don't show this again" writes `SKIP_CONFIRM + WAY_ON` into `inventory.tips`, but with the heirloom unmade it asks every time, with no tick.
  - **Name a curse's tick box for its id,** and fade a row the skulls cannot pay for (`Curses.fits`, `_budget`) or that cannot stand with a ticked one (`Curses.allowed`).
- **Give `CharacterPanel` no name** (2026-10-03) **and no mouse:** its press is the main scene's `_character_button`, and its widest figures keep clear of the fight's centred column (`test_ui_theme`). (DESIGN.md: "character_panel.gd")
  - **Mirror it by a negative `scale.x`,** its words put back through `_reads`: the kobold is never flipped, and the badge widens to its number, never the frame.
- **Leave what unlocks a unique to its achievement's card under Alt, never the unique's own card,** which says "Not found yet", never "everywhere" or who carries it (the user's call, 2026-09-28). (DESIGN.md: "collection_page.gd")
  - **Write a locked unique's card as its name, its `UniqueTable.hint` and "Locked"** (`CollectionPage.write_hint`), never its stats or rule (the user's, 2026-10-07).
  - **Under Alt, show a trophy's achievement** (`ItemCard.ALT_CARD` = `write_card`; the user's, 2026-10-02).
  - **Draw a missing unique as `ItemSlot.shadow`, never with a ring;** once unlocked, darkened and greyed (`SHADOW`, `GREY`), never darker again (the user's "way too dark").
  - **List the log by name, Starters then Trophies** (the user's, 2026-10-02).
  - **Leave a lair's unique out of the log, square and count, until its boss is beaten** (`shown_ids`; the user's, 2026-12-08).
  - **Glint only a find new to the log or a trophy whose achievement climbed** (`ItemSlot.shine_until_hovered`; `uniques_new`, `achievements_new`), until hovered or the page is closed.
- **Make the log the achievements' page too, with two bars at its foot labelled on the bar** (the user's, 2026-12-11; `tools/qa/collection_bar_m3_a.png`): the ranks earned in green over the finds in gold. No page of their own, no rosette, no damage bonus. (DESIGN.md: "Collection and achievements as one page (2026-12-11)")
  - **Use the item card for an achievement** (`CollectionPage.write_card`; the user's pick, 2026-10-07), with no line naming the unique and no verb.
- **Put every dev tool on the Developer screen and nowhere else** (`SettingsPage._open_dev`, a debug build only); Fullscreen stands only where `Settings.has_window`, Controls not on a phone. (DESIGN.md: "settings_page.gd")
  - **Write `Settings` and its file at every change;** `layout()` emits `laid_out`, the generator being wider than the settings.
  - **Keep `CREDITS` in step with `credits.md`:** `test_ui_theme` holds every name it thanks in bold to a line of it.
- **Draw on `LeaderboardPage` only what the `Cloud` holds,** and keep its name field through every redraw (`_naming`), or the next letters would be the corner's hotkeys; dock it again after each (`layout()`), or held upright it keeps the loading page's height. (DESIGN.md: "leaderboard_page.gd")
  - **Rise its podium only on a fresh read** (`_cheer`, `_cheered`), drawn while no call is out: each `changed` builds the page again and would cut a rise short. (DESIGN.md: "leaderboard_page.gd")
- **Take up a fresh piece after `ItemGenerator.add_to_bag()`,** so the bag's is never crafted on from the generator. (DESIGN.md: "item_generator.gd")
- **Stand the picked hero beside `RosterPage`'s grid, never over it** (`STAGE`): the one left page wider than the bag, a hero up to 125 px tall over the grid having left it two rows of eight. It is as wide as the 324 px a window held upright has, so nothing more goes across; a room narrower still costs the grid columns (`layout`). (DESIGN.md: "roster_page.gd")
  - **Draw the hero shown as the fight's own `CombatActor` and a square as its badge;** dim one not bought, edge the one in use, and write nothing but its name, Buy and Select.
  - **Let `RosterPage` save what it changes** and say `changed`; a press on its grid counts as it lets go, not one that travelled.
- **Write a modifier as one row, its whole sentence** (`ItemDetails.fill`), and one the rarity still has room for as a row holding only `OPEN_ROW`, never on a broken piece. (DESIGN.md: "item_details.gd", "The open modifier row (2026-10-07)")
  - **Write "Broken" and "· Two-handed" in `ItemDetails`,** which the hover card, `DropsView` and a vendor's shelf all fill from.
  - **Pass `deltas(item, against)` an `Array[Item]`,** everything a swap takes off, and find the rarity line by name (`RARITY_LINE`), not by place.
  - **Set a unique's rule between two gold lines** (`_gold_rule`), in `TEXT` ink. (DESIGN.md: "A unique's rule between gold lines (2026-10-07)")

### Effects and animation levels
- **Honour the animation level:** `Juice`'s panel effects run at `LOW`, all but the wash and sparks, and none at `NONE` -- nor a float, a glint, the card's light, the black screen's fade or the cursor's twitch; `shake` none without `Settings.shake`. (DESIGN.md: "juice.gd")
  - **Run `Juice`'s tweens whatever the panel's process mode,** since a tip pauses a fight over its verdict; `pop_out` runs once, and of two `hit_stop`s the one that ends last wins.
  - **Slide a page by its canvas item's transform alone** (`Juice.slides`), so the node is where it settles, and hidden at once, to every check and test; none in a headless run.
- **Draw the loot beam as pixel art:** pixels of `pixel` (`CombatScene._snap`), two strengths, three colours only -- `colour`, `HOT[colour]` (`test_combat`) and white; a line thickness in the shader is `* pixel`. (DESIGN.md: "loot_beam.gd / loot_beam.gdshader")
  - **Keep `orb_shine.gdshader` and `node_glow.gdshader` smooth, not pixel art** (the user's word). (DESIGN.md: "orb_shine.gdshader", "node_glow.gdshader")
- **Multiply by `COLOR` in `shine.gdshader`,** so a modulate still reaches a glinting icon; it has no clock of its own (`ItemSlot._shine`). (DESIGN.md: "shine.gdshader")
- **Spin the coin only in the air** (`Coins.frames()`; `icon()` is still), and never count more than `MOST` (10) coins (`count_for`). (DESIGN.md: "coins.gd")

## Gotchas
- **Give a Control with no themed ancestor `UITheme.theme()` itself** -- anything added straight to a `CanvasLayer` (icon buttons, cards, pages) -- or its type variation means nothing. (DESIGN.md)
- **Never make a floating card a Godot tooltip,** which is its own window and cannot inherit `ui_scale`: place an ordinary Control with `ItemCard.beside`, twice (now and deferred), labels not having laid out on the first pass. (DESIGN.md; the why: "Rules and gotchas")
- **Call `accept_event()` before a press redraws its own Control out of the tree** (the doll, a shelf cell, a spell square, `OrbSlot`, `SkillTreeView`), or the map behind takes the press and the release and selects the tile under it. (DESIGN.md)
- **Turn a mark in its image, never through the node:** a container sets its children's `rotation` and `scale` back whenever it lays them out (`Accordion` draws its caret both ways). (DESIGN.md)
- **Draw no notches on wood:** `_draw_notches` skips a `WoodPanel`, the bag's body turned to wood beside the star's tree. (DESIGN.md: "ui_theme.gd")
- **Add what overhangs last:** tree order is draw order on a `CanvasLayer` (`OrbCard` after the character sheet). (DESIGN.md)
- **Pad a scroll whose first row is squares by `ItemRarity.FRAME_HEAD` (4),** inside the scroll (`TownPage`'s counter, `DropsView`'s grid): a frame stands that far above its square, never past its sides, and a scroll clips. (DESIGN.md)
  - **Pad a scroll by whatever its children draw past their rect** (`SkillsPage`). (DESIGN.md: "Put a panel's long part in `UITheme.scroll()`")
- **Give `CloseButton` its size,** `UITheme.icon_size("CloseButton")`: it has no minimum size of its own. (DESIGN.md)
- **Give a `table_row` a width in a panel that sizes itself:** with none it wraps its name at nothing on the first pass, and the panel never shrinks back from that height (`CloudQuestion.COLUMN`). (DESIGN.md: "cloud_question.gd")
- **Clip a shelf square's price label** (`clip_text`), never let it push: a six-figure price would widen the page into the panel beside it. The whole number is in the tooltip and on the Buy button. (DESIGN.md)
- **Count coins in whole tens, never with `log()`** (`Coins.count_for`): `log(1000)/log(10)` floors to 2. (DESIGN.md)
- **Trust the coin sheet's measured geometry:** `FRAMES` is 9 though the sheet is wider. (DESIGN.md)
- **In a headless test, move `Input`'s mouse for a drag:** a drop lands there, not where a pushed event says (`test_inventory`'s `_mouse_drag`: `Input.parse_input_event`, a frame an event). (DESIGN.md: "Keep drag and drop a mouse's alone")
- **Slide out a picture of a page as it hides** (`Juice._slide_out`): Godot draws nothing of a hidden Control. (DESIGN.md: "juice.gd")
- **Light nothing on the cream in white, a pale grey or gold:** none was seen there, nor the card's `orb_shine` at a node's size -- hence `ROOT_GLOW`, the tree's ring on the shelf's own edge and `node_glow.gdshader`. (DESIGN.md: "skill_tree_view.gd", "node_glow.gdshader")
- **Do not read `TownPage.TAB_REST` as the tabs':** it is the fade a posting wears while another bounty is out, and a curse the skulls cannot pay for. (DESIGN.md: "town_page.gd")
- **Leave a settings slider's `scrollable` off,** so the wheel scrolls the page. (DESIGN.md: "settings_page.gd")

## Files
| File | Contents |
|---|---|
| `ui_theme.gd` (`UITheme`) | Builds the shared `Theme` from `Assets/UI/ui_sheet.json`: type variations, static widget builders, and the window's shape (`pick_scale`, `narrow`, `dock`). |
| `accordion.gd` (`Accordion`) | A section that folds: a heading with a drawn triangle over a `body` the caller fills; no page builds one now, the guide draws its caret. |
| `palette.gd` (`Palette`) | The colours drawn in code, every one in ENDESGA 64. |
| `bag_page.gd` (`BagPage`) | The bag, the doll beside it and the orb tray at its foot; also the heirlooms' page, a transcension's bag and its stones page. |
| `doll.gd` (`Doll`) | The figure on the bag's sheet under its seven socket squares: where each sits, and which is under a point. |
| `skills_page.gd` (`SkillsPage`) | The old skill tree page, with no button, for the reels and the trailer; its statics spend points for the bag's tree. |
| `town_page.gd` (`TownPage`) | The settlement on the right edge, a tab a counter: shelves, smith, bounty board, fortuneteller and her banishing. |
| `smith_swing.gd` (`SmithSwing`) | The smith at `TownPage`'s bench: his portrait, his hammer strike's clock and its sound. |
| `transcend_page.gd` (`TranscendPage`) | The screen between two worlds: a star chart (an heirloom, curses once a skull is had, skill tree) over a nebula, its orb the way into the new world. |
| `bounty_list.gd` (`BountyList`) | The bounty journal on the left edge, and `row`, the card a posting is written out as. |
| `bounty_rewards.gd` (`BountyRewards`) | What the bounty board hands over, each a panel in a screen-wide catch over the town: a claim's verdict (`show_paid`) and a cleared board's three options over the tier's chest (`show_choice`). |
| `leaderboard_page.gd` (`LeaderboardPage`) | The leaderboards on the left edge, a tab a board: the top three on a podium, the table, the player's row lit or pinned, the sign-in and the name. |
| `cloud_question.gd` (`CloudQuestion`) | The cloud's "Keep which save?" over the whole window: the two saves and a button each. |
| `cloud_loading.gd` (`CloudLoading`) | "Loading..." over the whole window while the cloud's save comes down and until the reload. |
| `text_prompt.gd` (`TextPrompt`) | A line of text asked for over the whole window: a field, Cancel and a green verb. |
| `feedback_prompt.gd` (`FeedbackPrompt`) | The feedback popup, "What could be better?": six topics to tap, each opening a small line under it, a labelled line at the foot, Cancel and a green Send, then "Thanks!" or the refusal; and when the question after the first Transcend is owed. |
| `settings_page.gd` (`SettingsPage`) | The settings on the left edge, and its Controls, Credits and Developer screens; with `filter_only`, the item filter's own page. |
| `item_generator.gd` (`ItemGenerator`) | Dev only: a piece made to order and added to the bag. |
| `guide_page.gd` (`GuidePage`) | The guide on the left edge: titles in four groups, each opening its section in the list's place, greyed under a lock until met (`unlocked`), new (the red pip) until opened. |
| `collection_page.gd` (`CollectionPage`) | The collection log on the left edge, the achievements' page too: every unique by name, found, known or locked, a trophy's achievement under Alt, over the achievements' bar and the finds'. |
| `roster_page.gd` (`RosterPage`) | The heroes on the left edge: every one of `Characters` as a square, and beside the grid the picked one standing as a fight draws it, over Buy or Select. |
| `character_panel.gd` (`CharacterPanel`) | The player in the top corner: portrait, level badge, damage line and experience bar. |
| `character_strip.gd` (`CharacterStrip`) | The panel's two damage figures stacked on its band alone, in its corner held upright while a page hides it. |
| `character_page.gd` (`CharacterPage`) | The character sheet on the left edge: name card, the two headline damages, curses, effects and stat tables. |
| `item_details.gd` (`ItemDetails`) | One item written into a `VBoxContainer` as a table (`fill`), and what a swap would change (`deltas`). |
| `item_slot.gd` (`ItemSlot`) | One item as a square: icon on a tan socket under its rarity's frame, with its corner marks. |
| `item_card.gd` (`ItemCard`) | The floating card for the piece under the cursor, the worn piece's under Alt, its key row and its light. |
| `tip_card.gd` (`TipCard`) | Every `tooltip_text` in the game as a cream card beside its Control. |
| `tile_panel.gd` (`TilePanel`) | The selected tile's panel on the right edge: name, kind, level and item level, lands, services, modifiers, runes and a row to pick one from, a wall's unlocks, and the buttons that can be pressed, Apply Rune among them (`fill`, `update_buttons`). |
| `banner.gd` (`Banner`) | What is announced over the map and a fight: the banner (a new unique, a filled bounty, an achievement), the bounty toast and the level-up fanfare. |
| `changelog.gd` (`Changelog`) | `CHANGELOG.md` read into versions (`versions`, `since`) and laid out as the web build's start-up page (`page`); `markdown`, the Markdown it and the guide are drawn from, bold and all (`rich`). |
| `comic.gd` (`Comic`) | The comics a first run (`ID`), the first descent (`REVENGE`), the first wall fight (`WALL`) and the first Transcend (`ONE_THING`) open on, the splash after Gollux first runs (`CHASE`) and the next world's (`SCALY`), over the whole window: a page at a time across, a column of panels held upright, a page of no panels its upright picture alone. |
| `dialogue_box.gd` (`DialogueBox`) | Someone speaking: a box along the window's foot (its top held upright), words coming in beside a portrait. |
| `spotlight.gd` (`Spotlight`) | The window shaded but for the next thing a first step makes the player press; every other press and key eaten. |
| `orb_slot.gd` (`OrbSlot`) | One orb or rune as a square: the bag's tray, a shelf, the tile panel's rune row. |
| `orb_card.gd` (`OrbCard`) | The floating card for the orb under the cursor. |
| `skill_tree_view.gd` (`SkillTreeView`) | The skill tree as a list of wood shelves, a node each: builds, lights and rings them, shows the free slots while a node is held, and takes its presses and grips. |
| `coins.gd` (`Coins`) | The coin's icon and spin, and how many coins an amount is worth. |
| `kill_pips.gd` (`KillPips`) | A row of pips, one an enemy and its shape its tier: the fight's kill bar and a board's row. |
| `health_bar.gd` (`HealthBar`) | The enemy's health: a tier frame of three parts, a drawn fill and a ghost that drains. |
| `loot_beam.gd` (`LootBeam`) / `loot_beam.gdshader` | The beam over a rare-or-better find or a good orb in the arena. |
| `cursors.gd` (`Cursors`) | The mouse cursors, the orb held as one, and what a finger's tap means (`touched`, `applies`). |
| `juice.gd` (`Juice`) | Static effects: sounds, bursts, hit stop, shake, how popups come and go, how side pages slide. |
| `orb_shine.gdshader` | The light `ItemCard.shine` puts behind a card when an orb went into its piece (and holds low while one could), and `SkillTreeView` round a shelf a point can go or went into. |
| `node_glow.gdshader` | The breathing light behind the transcension's orb (a skill node's until 2026-12-11). |
| `nebula.gdshader` | The transcension's sky: a nebula of purples drifting slowly in whole interface pixels, dithered, with twinkling stars. |
| `grey.gdshader` | Greys a piece the collection log knows of and the player has not found. |
| `shine.gdshader` | The diagonal glint `ItemSlot` puts on rare and better. |
