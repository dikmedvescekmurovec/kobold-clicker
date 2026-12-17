# Changelog

## v0.18.0 (2026-12-17)

### Fights and music
- Leftover damage from a killing blow no longer carries into the next enemy on its own. You now need **Whirlwind**, **Dominoes** or a rank IV **Headsman** for that.
- Gollux's cave now gives you 30 seconds for each depth, and the clock starts over every time you beat him. It used to be 60 seconds for the whole trip down.
- The **Hard Lessons** curse now gives your skill node modifiers 25% increased effect. It used to make every skill point worth three times as much.
- Music now fades from one song into the next instead of cutting off.
- The crossed-out chest on each level in your bag is gone, so you now pick up every level's loot. The **Item filter**, unlocked at the sixth ice wall, still leaves loot behind for you.

### Less waiting
- The bag, the skill tree and the map now respond significantly faster, most of all with a big tree or a full bag.
- Fights no longer slow the game down while loot keeps pouring in.
- Games with a lot of charted map now load faster.

### Skill nodes
- Skill nodes now drop much less often: 0.25% from a common enemy, was 1.5%.
- Node tiers now go up one for each ice wall you break: tier I before the first wall, tier II past it, tier III past the second, and so on. They used to climb every few levels, reaching tier IX by level 37.
- Skill node modifiers now grow much more slowly with their tier, and never faster than the same modifier on gear. They were outgrowing gear by far: +1-2 Damage now reaches +3.51-7.02 at tier 10, was +16-32.
- Skill node modifiers now roll with two decimals, and "multiplied by" lines with three, so each tier rolls a little higher than the one before. Nodes you already have get their modifiers rolled again at the same tier.
- New capstone: **Prospector** gives +33% to **Gold Find**, **Orb Find** and **Item Drop Rate**.
- Intelligence nodes no longer roll Orb Find or Item Drop Rate, since those went to the **Prospector**. Nodes you already have get new lines in their place.
- Two new Intelligence node lines: bounties pay more gold and experience, and runes you apply last more kills. Only your best rune line counts.

### Skill tree
- The skill tree no longer jumps back to the top when something in it changes, and its scroll bar is wider and easier to grab.
- The first time you find a tier II node, the game now shows you why it can go deeper and where to put it.
- Capstone badges are redrawn on the node stones, so they match the rest of the tree.
- You can now use orbs on working nodes in your tree during a run. The node goes inert until you transcend, and its skill points come back. The game asks first, and you can turn the question off.

### Crafting
- **Orb of Transmutation** now works on rare and epic items too, turning them magic with new modifiers. The game asks before it lowers a rarity, and you can turn the question off.
- Naming your heirloom now has **Don't show this again**, so you can skip it from then on.

### Comics and feedback
- Your first ice wall fight now opens on a short comic, and so do your first Transcend and the world after it.
- New **Feedback** button, the speech bubble in the corner: tap what could be better, add a few words if you like, and send it straight to us.
- After your first Transcend, the game now asks whether you're enjoying it. One tap answers, and "Could be better" opens the feedback form.

## v0.17.0 (2026-12-15)

### Capstones
- Capstones now cost a single skill point and fit in any slot, however deep. They no longer carry stats or lines, just their effect, and that goes for the ones you already own.
- Three new capstones: **Warlord**, **Duelist** and **Archmage**. Each makes your Strength, Dexterity or Intelligence nodes 10% stronger.
- **Assassin** now finishes off anything you leave under 20% health, up from 10%.
- **Undying** now has a 50% chance to hand back half your time when it runs out, then a quarter the next time, and so on. It used to give you 5 seconds, once a fight.
- **Collector** now makes uniques missing from your collection more likely to drop. It used to make every elite and boss drop an item.
- **Midas** now gives each item a 20% chance to drop as five times its gold value instead. It used to make one gold drop in ten five times bigger.
- **Alchemist** now rolls each orb drop twice and keeps the rarer one. It used to give you a one in four chance of a second orb.

### Nodes and gear
- Every skill node line has new numbers, and some lines moved: crit now rolls on Dexterity nodes, spawn speed and fight clock on Intelligence nodes. Nodes you already have keep their tier and get new numbers.
- **Monster Weakness** and **Tile Weakness** replace Enemy Health Reduction and Tile Modifier Reduction, and they work in points now. 100 points halves a monster's health or a tile's modifiers, and more points keep helping, just less each time.
- **Drop Rate** is now **Item Drop Rate** and only finds you more gear, uniques and skill nodes. Gold and orbs come from **Gold Find** and **Orb Find** alone.
- **Fight Clock** no longer has a cap.

### Also new
- Gollux no longer dies when you beat him. He runs.
- A short comic now plays before your first trip into his cave, and another after you beat him the first time.
- New setting: **Share play statistics**, under Cloud save. While it's on, the game sends your progress (level, gold, fights won and lost) to help balance the beta. Turn it off and it sends nothing.

## v0.16.0 (2026-12-14)

### Less waiting
- Big bags open up significantly faster, and fights no longer stutter when you carry a lot of loot.
- Coming back from a long camp no longer freezes the game. Watch your loot roll in instead.

### Skill tree
- You can now turn **Auto-fill** off and save your points. The switch is at the top right of the tree.
- Skill nodes no longer clutter your bag. Find them next to the skill tree. This also means you can't sell them or take them to the blacksmith.
- Removed the drag icon from placed nodes during a run. You can still replace them mid-run, and move them while transcending.
- Text in deep skill trees is no longer squashed.

### Items
- The green upgrade arrows now disappear after your first ice wall. Checking every item was slowing the game down.
- Fixed roll ranges showing up in the middle of numbers over 999.

## v0.15.2 (2026-12-11)

### Skill tree
- Improved UX for the skill tree

### Cloud save
- The game asks which save to keep only as it loads, and no longer when nothing was played.
- **Load cloud save** in the settings brings the cloud's save to this device.
- A loading screen shows while the cloud's save comes down.

## v0.15.1 (2026-12-11)

### A new start
- The first five nodes are one straight path, with the start village at its end.
- Improved player experience on the first five nodes 

### The map
- Chests are rarer, never stand within three steps of each other or of a town, and never on the first path.

### Interface
- The character sheet's shows attribute tooltips on tap
- The landing page shows the game's version in its corner.

## v0.15.0 (2026-12-11)

### Fights
- A settlement is 10 monsters: an elite at the fifth and an **Enraged** elite last.
- A wound bleeds for one second after the last blow that kept it open.
- Every blow adds a burn of its own, so burns stack.
- Damage, gold and experience keep their fractions: 2.2 damage hits for 3 one blow in five and for 2 the rest. Even a small increase counts.
- Monsters inside the first ice wall grow tougher faster as you go deeper.
- On a farm run, the clock bar stands full over **Farming**.

### Skill tree
- The skill tree is now a nested list
- A skill point can be allocated only once every skill node above is fully allocated
- Skill nodes are stored seperate from your bag
- An Orb of Divinity or Exaltation works on a capstone.
- A node's chest chance line rolls 0.1 to 0.2%.

### Items
- Gear no longer needs strength, dexterity or intelligence. Anyone can wear anything.
- Maces and their Bleed lines bleed twice as much.
- When you pick an orb from the tray, the piece you had open stays open with its card.
- The worn piece's card wears an **Equipped** tag. With both rings on, **1** and **2** (or Alt+1 and Alt+2) choose which ring to compare against.

### Uniques
- **Butcher's Cleaver** needs half as much strength for each 1% Bleed: 10, 7.5, 6 or 5, by rank.
- **Novice's Primer** doubles experience up to level 50, not 20.
- **Giant's Leafwrap** keeps its strength and dexterity but has no special effect, since gear has no requirements left.
- **Patchwork Satchel** loses its rank IV line.

### Collection and achievements
- Achievements live in the collection log, with two bars at its foot: **Achievements** and **Collection**. The rosette button and the **Y** key are gone.
- The collection log no longer adds damage, and the **Forgotten** curse is gone with it.
- **Cold Streak** is now **Venom**: reach 100, 300, 1000 or 3000% crit damage.
- **Into the Dark** ranks at the 3rd, 5th, 10th and 20th ice wall.

### The map
- The start village is three steps along the paths from the start and always sells gear. Charts you already have keep their village.
- A camp finds twice as many items. Its gold and experience stay the same.
- A town's counter tabs stay lit until you open them.

## v0.14.2 (2026-12-10)

### Heroes
- Heroes stand still while idle and no longer jump sideways when they start walking or attacking. The Green Orc, the Samurai, the tengus, the satyrs and the werewolves jumped the most.

### Looks
- The front page has one big **Play now** button. No password, no waiting list. Press Enter to play too.

## v0.14.1 (2026-12-10)

### Uniques
- **Beginner's Luck** sets your crit chance to 33%, up from 25%.
- **Duelist's Buckler** at rank IV: its opening blows deal double damage on every enemy, not just double crit damage on elites and bosses.
- **Brawler's Wraps** gives increased damage instead of more damage: 4, 6, 8 or 12% per point, by rank.
- **Scholar's Grimoire** counts 25, 50, 75 or 100% of your intelligence as strength too, instead of turning it into damage.
- **Sage's Abacus** makes your skills 0.2% stronger for every 500, 300, 200 or 100 intelligence, by rank. At rank IV, every node holding a point works as if it held one point more.

### Items
- A shovel's chest chance stops at 10%.
- Move speed counts up to +400%. Past that, your hero runs no faster.

### Ice walls
- The 7th wall no longer promises Abilities. It opens the auto-fill.

### Looks
- Held upright, a fight shows real earth and cave rock under the backdrop instead of repeated stripes.
- New app icon: the kobold's head and shoulders, moved so a phone's rounded mask doesn't clip the snout.

## v0.14.0 (2026-12-09)

### The map
- **Auto-chart** runs in the dark: the screen goes black under the stars, with the run's tiles, items, orbs, gold and experience counting up as they land, and a song of its own.
- **Terminate** ends a run at the next moment it can. A fight under way is fought out first. Once a run stops by itself, the button turns to **Collect**.

### Items
- The lines an Orb of Alchemy, Augmentation or Exaltation adds or raises shine ice blue for a moment.
- A skill node shows its connectors in the bag: a little peak under the stone for each one.

### Achievements
- Most achievements ask for more at their higher ranks.
- **By a Hair** asks for under a fifth of the wall's clock left, not under a second.
- **Into the Dark** ranks at the 1st, 5th, 10th and 15th ice wall.

## v0.13.0 (2026-12-08)

### Monsters
- Monster health is rebuilt around the ice walls. Each wall is a big step up, and the monsters past it starts at a fair share of the wall 

### The map
- Your hero walks the map twice as fast.
- A beaten boss runs off to his next stop on the map, so you can see where he went.
- A bounty's **Claim** walks you to the town and opens it when you arrive. It is greyed during a fight.
- A bounty board doesn't show impossible bounties
- Runes go on a tile from its panel now, on a phone too
- A small skull button finds the Gollux cave and takes you to it.
- Wearing the Nightwalkers, **Auto-chart** fights up to 5, 10, 20 or 40 stops deeper on its own, through ice walls too. A death ends the run.

### The town
- Blacksmith gets **Refine** option, which allows the player to reroll modifier values
- The fortuneteller's **Hunt** marks the nearest boss you haven't seen. The mark follows him when he runs.
- The fortuneteller's **Dissolve** stops an orb you pick from dropping for the rest of the world, and the others drop more often in its place
- Sell your gear in any town, from any tab, merchant or not.

### Fights
- A lair's boss stands alone, with no other monster in front of him.
- A boss shows all three of his lives as bars: the one you're fighting drains, the ones taken stand empty.
- A lair boss's health is split over his three lives: 20%, then 30%, then 50%. 
- You can now open your character sheet in the middle of a fight, from your character panel.
- While your hero walks to the next monster, the ground slides by at the monster's own pace.
- **Overkill**: the damage left over from a killing blow carries into the next monster, and the next.
- Past the seventh ice wall, every wall you break doubles your damage.
- Pages stay open into and through a fight.

### Items
- Your bag starts with **20** squares
- Stats and modifiers are always listed in the same order, on every item.
- Item lines show the range each modifier rolled in, out of the box. Turn it off in Settings.
- The **Item filter** has a button of its own beside the settings, and the **F** key, once the sixth ice wall is down.
- The item filter's level counts down from the land an item drops on, so **Land -5** keeps up as you go deeper.
- A tile shows its **Item level** under its level: the level of what drops there, and the filter's **Land**.

### Skill tree
- Skill nodes roll lines in the same three forms as gear: **increased**, **to** and **multiplied by**.
- A node's item level alone decides what it can roll: **increased** first, **to** four levels later and **multiplied by** four after that.
- Click, Swing, Elite and First Blow Damage can roll on a node as **increased** or **multiplied by**.
- **Spend all** spends every skill point you can at once.
- From the seventh ice wall, new skill nodes fill the tree on their own, nearest the root first.
- On a phone, the tree takes two thirds of the screen and the nodes the rest.

### Transcending
- You're asked before you step into a new world: **Transcend** or **Cancel**, with **Don't show this again**.

### Leaderboard
- The top three stand on a podium, and the board shows the top 20.
- The boards are **Gollux**, **Icebreaker** (ice walls broken) and **Pathfinder** (deepest tile charted), each with a line saying what it counts.

### Skulls and curses
- Each Gollux depth pays skulls: depth 1 gives one, depth 2 two more, depth 3 three more, and so on. You keep them all.
- Every skull you don't spend on a curse gives you **+10% damage**.
- Curse rewards now multiply, and most are much bigger:

| Curse | Reward |
|---|---|
| Iron Foes | 3 times the gold |
| Short Days | Gear drops 2 times as often |
| No Rest | 2 times the experience |
| Restless | A camp pays 4 times the gold and experience |
| Lean Pickings | One find in 3 is +1, one in 20 +2, one in 100 +3 |
| Pauper | 2 times the experience |
| Wild Tiles | Tile modifiers pay 2 times as much |
| Thick Fog | Uniques drop 4 times as often |
| Hard Lessons | Skill points are worth 3 times as much |
| Pacifist Hands | Swings deal 2 times the damage |
| Berserker's World | Clicks deal 4 times the damage |
| Glass World | 3 times the damage in a fight with a clock |
| Raw Finds | Orbs drop 5 times as often |
| Homeland | At home: gear 3 times as often, 2 times the rarity, uniques 5 times as often |
| Forgotten | Its uniques count 3 times in the log |
| Long Winter | Damage times 1.25 for every ice wall broken |
| Ring of Walls | Damage times 1.25 for every ice wall broken |
| Lone Heir | The heirloom you make is +2 |
| No Second Chances | Gear 2 times as often, 2 times the rarity, gold and experience |

- **Wild Tiles** makes tile modifiers 50% stronger, instead of starting them a wall sooner with one more on every tile.
- **Pacifist Hands** no longer makes your weapon swing twice as fast.
- **Specialist** is gone. In its place, **Gucci Hobo** (3 skulls): you can only wear unique items, heirlooms too, and nothing drops but uniques, skill nodes and orbs, for **10 times the item rarity**.

### Little things
- A red dot marks what's new in the collection log and the achievements.
- Tap a found item's square in a pop up to see its card.
- Tap a bounty reward to see what it is.
- A lair's unique stays out of the collection log until you beat its boss, so the log gives no boss away.
- A wall's unlocks you already have from an earlier world are struck through, no longer greyed out.
- The heroes' button wears a market stall.
- The town's tabs hang down the left side of the counter, like the bag's.

### On a phone
- The bag sits in the middle of the bottom bar, under your thumb.
- The top of the screen keeps clear of the notch.
- Placing an orb on a skill node works on the transcension screen too.

## v0.12.0 (2026-12-04)

### Orbs
- **Transmutation** makes a common item magic, or rerolls a magic item's modifiers. It no longer works on rare or epic items.
- **Alchemy** raises an item's rarity one step, from common up to epic. It keeps the modifiers the item has and adds new ones to match.
- **Divinity** rerolls the tier and value of every modifier, keeping the modifiers themselves.
- **Chaos** replaces every modifier with new ones, keeping the item's rarity.
- **Exaltation** raises a random modifier one tier, and its value rises with it. It never makes an item worse.
- **Augmentation** still adds one more modifier.
- Uniques take only Divinity and Exaltation.

### Items
- Uncommon items are now called **Magic**.

### The map
- The map starts as a single path and widens as you go deeper, up to the first ice wall.
- Stops are kept further apart, so they no longer crowd each other.
- Tap or click near a stop to pick it. You don't have to hit it exactly.
- A charted path is one thin line.

### Achievements
- Improved achievement pop up user experience

### On a phone
- The bag's filter tabs run down its left side.
- The buttons along the bottom and their red dots are bigger.
- Two item cards fit side by side, so you can compare an item with what you're wearing.

## v0.11.0 (2026-11-09)

### The map
- The chart is rebuilt: winding corridors with a bend or two, loops and dead ends, and about 30% more stops than before.
- Every stop beside an ice wall has a path straight to it, on both sides of the wall.
- The fog lifts as one region round everything you've seen, and the light comes only from the paths.
- The map has edges now. Past the top and bottom lies barren land, and the way goes no further.
- A stop's level is now how deep it is: one level for every column. Items show their own **Item level**, which still sets what drops and what things cost.

### Bosses
- Bosses are no pushover any more.
- You have to beat a boss three times. After the first and second time he runs off two stops deeper, and his footprints show the way.
- The tile panel shows his lives as three skulls.

### Towns
- On a phone, the bag and the counter each keep half the screen and stop jumping in size.
- Tapping an item in a shop no longer buys it. Tap to pick it, then press **Buy**. Tap it again to put it back.
- A picked item shows its card, with what you're wearing in its place under it.
- Drag an item from your bag onto the blacksmith to work on it.
- The bounty board scrolls smoothly.
- A bounty kill now counts on stops up to 3 levels shallower than the town that posted it.

### Taps and buttons
- Tap a selected item again to close it.
- Tap a selected stop on the map again to do its main action. That button is green now.
- Holding an orb, tap an item, then tap the item or its card to use the orb. The same goes for putting a point in a skill node.
- On a phone, hold an item for a moment, then drag it.
- Every list scrolls with your finger.
- During a fight on a phone, tapping beside an open page closes it and doesn't swing.
- On a phone, the side buttons, the fight's buttons, and Sell all, Discard and Auto are bigger.
- Typing on a phone works better: the text is selected as you start, and the email field gets the email keyboard.

### Skill tree
- A skill node in your bag has a **Place** button. It opens the skill tree with the node ready to place.
- The skill tree only opens from its own button.
- Tapping an empty slot tells you to find a skill node for it.

### Loot
- Shields and bucklers no longer drop. The ones you have still work.
- Weapons and amulets drop more often, and boots and bags less.

### Progress
- **Farm** now unlocks when you first lose a fight, break your first ice wall or take on a bounty.
- A camp only starts once the game has been closed for 5 minutes.
- Tap an achievement's banner to see the unique it unlocks.
- The **Deepest** leaderboard counts how deep you've charted, stop by stop. Scores already on it were converted.

### The web game
- A new loading screen and a new app icon.
- If the graphics go black after you come back from another app, the game reloads by itself.

### Your save
- The map was rebuilt again, so you start on a fresh chart one more time. Your hero, gear, gold and every wall you ever broke stay with you.

## v0.10.0 (2026-11-06)

### A new map
- The hex map is gone. The world is now a chart of winding paths that branch, loop and dead-end, and you push deeper with every stop you take.
- Monsters get stronger the deeper you go, and only the deeper: a side path is as safe as the main one at the same depth.
- Ice walls are lines across the whole chart. Break through anywhere and the whole wall comes down.
- Held upright on a phone, the chart runs up the screen.
- Paths lead straight into towns. There are no roads any more.

### Your save
- Your old map can't come along: you start on a fresh chart. Your hero, gear, gold and every wall you ever broke stay with you.
- Town boards, runes on tiles and the fortuneteller's chest belonged to the old map's spots, so they start over too.

## v0.9.6 (2026-11-06)

### Modifiers
- New: multiplier lines. "Total Damage is multiplied by 1.08" and the same for crit chance, attack speed, move speed, crit damage, bleed, intelligence, bag slots and chest chance.
- They only roll on gear above item level 10.
- Multipliers go on last, after every flat and increased line. Two of them add up: ×1.1 and ×1.2 make ×1.3.

## v0.9.5 (2026-11-06)

### Fights
- Enemies no longer hit back. Armour, dodge, block, thorns and every other line that answered a blow are gone.
- Gone with them: the Brutal, Frenzied, Piercing, Keen-eyed, Sundering and Miserly tiles, the Bloodthirst curse, and the Phantom and Bastion capstones.
- The Bulwark, Heartwood Shield, Spiked Shield and Fencer's Signet are gone too, with their achievements.

### Uniques
- New: the **Treasure Hunter's Spade**. Every chest you open drops more pieces.
- New: the **Riposte**. Your clicks get a share of your swing damage.
- Each one has an achievement of its own to unlock it.
- Bags, books, parrying daggers, shovels and the new uniques have their real art now.

### Modifiers
- New: more damage for 3 seconds after a click.
- New: being overencumbered doesn't slow you down.
- New: stronger modifiers on your main weapon.
- Double Strike goes past 100% now. Every full 100% is one more guaranteed blow.
- A book's node lines now let nodes of their kind take more skill points.

### Skill tree
- Open the tree from the directly from the bag.
- Capstones are round now, like every other node.
- The tree's panel is wider.

### Guide
- New: the **Guide** (G). Everything the game doesn't tell you, one section at a time. Sections unlock as you get there.

### Crashes
- If your phone takes the game's graphics while you're in another app, the game now reloads by itself. The crash report only shows if it happens again within a few minutes.

## v0.9.4 (2026-11-06)

### Loadouts
- Break the fifth wall to unlock **loadouts**: three gear sets for you and three for your heirlooms, switched with the 1 2 3 buttons over your equipment or keys 1 to 3.

## v0.9.3 (2026-11-05)

### Skill tree
- You can now place skill nodes during a run. 
- A node placed during a run is inert until you transcend
- Orbs work on inert nodes during a run, so you can keep crafting what you've placed.

### Menus
- The menu buttons now stand in three groups: your things, your records, and the settings.

## v0.9.2 (2026-11-05)

### Bounties
- Clearing a board now opens a chest, and the higher the tier you cleared, the better the chest and the brighter its light.
- Skip gives up a board's reward for good
- A full bag no longer stops you taking a board's reward or claiming a bounty that pays gear

## v0.9.1 (2026-11-05)

### Transcending
- The first time you stand in a town with a wall down, the Fortuneteller shows you the way out. Looking costs nothing, and you can still say no.

## v0.9.0 (2026-11-05)

### Gear
- Helmets and body armour are gone. Any you had are gone too, but the uniques among them survive in new forms.
- New: bags. Wear one for more bag slots, up to +40, with rolls for camps, gold, orbs and salvage.
- New off-hands: the Book of Magic (intelligence and stronger skill nodes), the Parrying Dagger (more swing damage) and the Shovel (some tiles you chart turn out to be chests).
- The equipment screen is laid out around the new bag slot.

### Beta testers
- Everyone signed in when this update went live gets a beta tester badge on the leaderboards. Thank you.

## v0.8.3 (2026-10-30)

### Cloud saves
- Improved cloud save frequency

## v0.8.2 (2026-10-30)

### Crashes
- Added crash reporting. A badge in the corner for minor errors and a full page report for big crashes
- If your phone closes the game while you're playing, the report is shown the next time you open it.

## v0.8.1 (2026-10-30)

### Phone
- Your damage stays on screen while gearing up. Open the bag and your character panel slides away, and a slim strip with your click and per-second damage slides in, so you see every upgrade land.

## v0.8.0 (2026-10-30)

### Transcending
- The fortuneteller reads your way out in the stars now. Transcending opens on her star chart, drifting through a nebula.
- Three stars to pick from: Create an heirloom, Take on a curse (once you hold a skull), and the Skill tree.
- Super orbs are gone, and so is upgrading heirlooms with them. Your heirlooms keep everything they already got from them.

### Curses
| Curse | New reward |
|---|---|
| Long Winter | +25% damage for every ice wall broken this world |
| Ring of Walls | +15% damage for every ice wall broken this world |
| No Second Chances | +40% drop rate and +40% item rarity |

### Skill nodes
- Nodes hold a lot more now: tier + 2 skill points before their own line. A tier I node takes 3, a tier IX takes 11.
- A node's card tells you what it takes: "Takes 5 SP".
- The ranks line is now "Takes +N skill points", on top of that.

## v0.7.3 (2026-10-30)

### Settings
- Squinting at your loot? Tick Larger text under Display.

### Map
- On a phone, dragging the map follows your finger now, instead of flinging you halfway across the world.

## v0.7.2 (2026-10-30)

### Loot
- Weapons can now roll +1 Attack Speed. It's the rarest line there is, so good luck.

### Camps
- Once you've found the Broken Sword, camps bring gear back too, even before you've seen your first orb, unique or skill node.

### Map
- Clicking the map while a page or a town is open just closes it. Clicking again picks a tile.
- On a phone, pinching zooms around the middle of the screen, and the map stays still until you let go.

## v0.7.1 (2026-10-29)

### First steps
- Your first Orb of Augmentation shows you what to do with it, just like your first orb did.
- Augment the Broken Sword and it gets +1 Attack Speed. It finally swings on its own.

### Towns
- The blacksmith gets around now. A village has one of the gear merchant, the orb vendor and the smith, a town two of them, a fortress all three.

### Bag
- Rings get Equip left and Equip right, so you always know which finger you're filling. Shift-click still takes the emptier one.

## v0.7.0 (2026-10-29)

### Story
- A new game opens on a comic: how a knight fell to Gollux and woke up a kobold at the ice wall.

### First steps
- Your first item, your first orb and your first level now show you what to do next: the screen darkens around the one thing to press until it is done.
- On a phone, the first orb also lists the three taps of crafting: tap an orb, tap the item, then tap it again to apply.
- Farm now appears after you first lose a fight on a tile.
- Wander five tiles off the road on the way to the first town and the hero will remind you where roads lead.

### Bosses
- The bosses have left the towns. Each one now waits in a lair out on the map at the end of a trail of footprints, and drops a unique of its own.
- Lairs are never close to one another, and their trails are eight tiles long.
- New boss: the Frozen Golem rules the frozen lands.

### Phones
- Held upright, the corner buttons are now a bar along the bottom of the screen.
- Held upright, a town shows your bag on top, with Items and Equipment tabs, over the counter.
- The orb you are holding keeps its card at the top of the screen, clear of your items.
- Spoken tips now appear at the top of the screen.
- The comic reads as one tall column in any window taller than it is wide.
- The bounty board, the journal and every other list now scroll with a finger.
- Entering the Golden door password no longer starts the game at a tiny size while the keyboard is still up.

### Interface
- The tile panel sits in the top right and is only as tall as what it shows.
- Holding Alt over an item that would replace nothing no longer shows an empty card.
- A skill tree slot's tooltip now appears beside the slot, and an empty slot tells you what goes in it.

## v0.6.1 (2026-10-11)

### Front page
- The front page now scrolls: under the cover, nine short films and pictures of what the game is, and the waiting list again at the end.
- Golden door asks for its password once. After that it opens at a press.

### Camps
- A camp now brings back what its monsters dropped, as well as gold and experience. Your item filter and your level rules decide what it keeps.
- A camp lasts one hour to begin with, and one hour longer for every ice wall you have ever broken.
- Camp Earnings on your armour now also means more monsters driven off, and so more finds.
- The Restless curse fills a camp four times sooner.

### Bag
- Your bag holds 10 more items for every ice wall you have ever broken.

## v0.6.0 (2026-10-11)

### Characters
- New page, Characters, behind the helmet button in the corner or the R key: 31 new heroes to buy and play as. Every one is free for now.

### Interface
- Five corner buttons have new pictures, so each shows what it opens: branching nodes for the Skill tree, a gleaming chest for Heirlooms, a tome for the Collection, a rosette for Achievements and a winner on a podium for the Leaderboard.

### Dialogue
- The hero, the fortuneteller and the blacksmith have new lines.

### Fixes
- Closing the game on the black screen between two worlds no longer changes your save: you have not transcended until you enter the new world.
- A tile you won but had not collected yet is charted when you close the game.
- A save the game cannot read is refused with a reason, never replaced by a new game.
- Coming back to what your camp earned no longer makes the cloud ask which save to keep.
- A fight whose clock has run out now ends, whatever your defences give back.
- An enemy already dying when the clock runs out counts as a kill.
- The last kill under a rune is paid with the rune's bonus.
- The loot filter no longer leaves the Masterwork Torch behind.
- The tile panel now shows what the Wild Tiles curse really pays.
- A question answers once, however fast you press its button, and closes with its page.
- The leaderboard's name box keeps your cursor while the board refreshes, and says when a name is taken.
- The back arrow works on the black screen on a phone held upright.
- A fight that opens while someone is speaking waits until they have finished.
- The fortuneteller's appraisal no longer writes "a Iron Sword".

## v0.5.0 (2026-10-10)

### First steps
- The Broken Sword drops within the first 10 kills, an Orb of Transmutation by the 20th, an Orb of Augmentation by the 30th, the Squire's Blade by the 120th and a first skill node by the 170th.
- The first Orb of Transmutation used on the Broken Sword always gives it +1 Damage.
- A new skill tree starts as the root alone

### Fortuneteller
- New spell, Banish: once you have unlocked 24 uniques, the fortuneteller can keep a unique you pick from dropping in this world.

### Map
- Stop, a new button at the foot of the map, cuts a walk short on the next tile.
- Enter town now works from afar on a settlement you have charted: your hero walks there and the town opens on arrival.

### Skill tree
- Improvements to visual clarity

### Phones and tablets
- A tap now selects and the next tap applies, so you can read a thing before you spend on it.
- Tap a skill node to read it, then tap it again to spend a point. Keep your finger on it to automatically spend your skill points
- Tap an orb to pick it up, tap a piece to read it, then tap the piece again to use the orb on it.
- Tap a rune to pick it up, tap a tile to open its panel, then tap the tile again to spend the rune there.
- Hold your finger on an orb or a rune to read what it does.
- A fortuneteller's spell shows what it does on the first tap and is cast on the second. Scour and Return outline the land on the first tap.

### Interface
- The red dot on the bag button now marks a first of its kind: your first item, orb, skill node, unique and rune.

## v0.4.1 (2026-10-09)

### Front page
- Leave your email on the front page to join the waiting list and hear when the game comes out.
- The game now waits behind the Golden door, which asks for a password.

### Fixes
- Typing on a phone now works in every text box: your email, the password and your hero's name.
- The password box no longer slides into the top corner when a phone's keyboard opens.

## v0.4.0 (2026-10-09)

### Runes
- Runes now sit in a row above your orbs in the bag. Pick one up and click a tile on the map to spend it there.
- A rune's effect now lasts 1000 kills instead of 100.
- The arrow in the line above the orbs folds the orbs and runes away, and opens them again.

### World
- Gollux's cave now appears beside the ice wall you just broke: the third in your first world, the first in every world after.
- From the fourth ice wall on, a wall has as much health as 150 enemies of the land just inside it.
- Distant charting collects the loot of every tile you fight through on its own.
- Breaking a later ice wall no longer freezes the game while the new land is made.

### Achievements
- An achievement past rank IV keeps counting, and shows the most you ever reached.

### Skill tree
- Spending points in a large tree no longer stutters.
- The character panel stays in view while the skill tree is open.

### Credits
- Thanks to Benjamin Medvešček Murovec for ideas and testing.

## v0.3.1 (2026-10-09)

### Skill tree
- Hold the mouse button down on a skill node or the root to keep spending points on it, faster the longer you hold.

## v0.3.0 (2026-10-09)

### Skill tree
- The Power, Fortune and Guard trees are gone. Now you build your own skill tree out of skill nodes you find.
- Strength, Dexterity and Intelligence Nodes drop as loot, and each has its own modifiers. An uncommon node carries one modifier, a rare two and an epic three.
- A node's tier, carved on its face from I to IX, is how deep in the tree it can stand. Deeper land drops higher tiers, and higher tiers unlock stronger modifiers.
- A node holds up to three nodes below it. A node that holds none is a leaf.
- Capstones are unique nodes with fixed effects: Assassin, Whirlwind, Titan, Collector, Midas, Alchemist, Phantom, Bastion and Undying.
- You place nodes on the new Skill tree card when you transcend. A node left in the bag, or pushed out by a swap, is lost when the new world starts.
- Spend skill points on placed nodes as you level. The root takes any number of points, and each one gives +1 damage and +1% increased damage.
- Orbs and the blacksmith work on nodes as they do on gear. Capstones can't be changed.
- Zoom the tree with the mouse wheel, a pinch or its − and + buttons, and drag to move around it.
- Helmets that gave Power, Fortune or Guard skill ranks now give Strength, Intelligence or Dexterity Node ranks.
- The Mastery achievement counts the nodes in your tree. The Specialist curse allows points in only one branch.
- Old saves get their skill points back unspent, and their tree starts with a single Dexterity Node.

### What each ice wall unlocks
| Unlock | Wall |
|---|---|
| Orbs of Transmutation and Augmentation | From the start |
| Orbs of Alchemy and Divinity | 1st |
| Orbs of Chaos and Exaltation | 2nd |
| Gollux's cave and runes | 3rd |
| Distant charting | 4th |
| Two more branches off the skill tree's root | 5th |
| Item filter | 6th |
| Abilities (coming later) | 7th |
| One more branch off the root | Each wall from the 8th |

### World
- Each ice wall's panel lists what it unlocks. What you unlock stays unlocked in every world after it.
- The orbs you have unlocked stay unlocked when you transcend.
- Gollux's cave only appears once you have broken the third wall.
- Distant charting lets you chart any tile you can see, fighting your way through every tile between.
- The item filter, in the settings, leaves behind loot below the rarity, material and item level you pick. It can also keep only ascended items.

### Runes
- Runes drop only in Gollux's cave, and Gollux always drops one.
- Spend a rune from a charted tile's panel. Its effect works in farm runs on that tile, not in camps, and lasts 100 kills.
- Rune of Unrest gives the tile a new modifier, and Rune of Stillness takes one away.
- Rune of Shifting rerolls the tiers of those modifiers, and Rune of Upheaval turns them into different ones.
- Rune of Depth makes the tile's enemies a level higher, and stacks.
- Rune of Ascent lets the tile's enemies drop ascended items.
- Runes only change the modifiers runes gave. A tile's own modifiers stay as they are.

### Drag & Drop
- Drag gear between your bag and equipment, and skill nodes from the bag onto the tree. The spots that can't take what you hold go dim, and a gold outline marks where it will land.
- The bag has a new tab for skill nodes.

### Heirlooms
- Name each heirloom when you make it.

### Leaderboards
- Two new boards: the most ice walls broken across all your worlds, and the deepest tile ever charted.
- The leaderboard button appears once you have broken an ice wall.

## v0.2.1 (2026-10-07)
- Changelog formatting

## v0.2.0 (2026-10-07)

### New modifiers
| Modifiers | Rolls on |
|---|---|
| Click Damage, Swing Damage, Elite Damage, First Blow Damage, Double Strike | Weapons |
| Bleed | Maces |
| Gold Find, Orb Find, Time on Hit, Experience, Elite Chance, Crit Chance, Crit Damage | Rings |
| All Attributes, Time on Hit, Armour, Dodge, Bleed | Amulets |
| Experience, Enemy First Blow Delay, Elite Blow Reduction, Tile Modifier Reduction, Enemy Health Reduction, Power, Fortune and Guard Skill Ranks | Helmets |
| Camp Earnings, Enemies per Fight, Thorns, Recoup | Body armour |
| Time on Block | Shields |
| Crit after a Dodge | Bucklers |
| Burn, Move Speed, Experience, Orb Find | Torches |

### Interface
- An item card shows an empty row for every modifier its piece still has room for.
- Filter the bag by slot with the new tabs. A level's bin and Sell all take only what the filter shows.
- Rename your hero with the pencil on the character page.
- Your damage figures flash and show the change when gear, skills or crafting move them.
- The character panel moves to the top right while the bag is open.
- The corner buttons stay up during fights, and a red dot marks one whose page has something new.
- Achievement cards show a bar toward the next rank.

### Towns
- The blacksmith shows the whole piece you hold up to him.
- Your equipment is shown at every town counter.
- Bounty cards always show the land level and the lands an enemy lives in.
- A kill on land too shallow for your bounty tells you so, and Claim takes you to the town.

### World
- A fallen ice wall leaves rubble on the map.
- Pinch a trackpad to zoom the map.
- New sounds for critical hits and for item and orb drops.

## v0.1.0 (2026-10-04)
- The first version.
