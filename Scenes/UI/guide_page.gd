class_name GuidePage
extends Control
## The guide on the left edge, the one page allowed to explain (the user's, 2026-11-06; `DESIGN.md`,
## "guide_page.gd"): a list of section titles under their groups, a press opening a section in the
## list's place with the back arrow at the foot. A section the player has not met yet is its title greyed
## under a lock, and does not open. What counts as met is `unlocked`, read off state the save already
## keeps, or off the two ids the main scene writes into `inventory.tips` (`WALLS_MET`, `LAIR_MET`); a
## section met and not yet read is new (`has_new`, the red pip) until it is opened (`SEEN` + its id, kept in
## `tips`, which outlive a transcension).

signal closed
## A new section was opened, which is now seen and asks the main scene to save.
signal seen

const TITLE := "Guide"
## Written by the main scene: as the first fight against an ice wall opens, and as a lair first comes into view.
const WALLS_MET := "guide_walls"
const LAIR_MET := "guide_lair"
const SEEN := "guide_seen_"
## The list's rows, named for the tests: the section's id after it.
const ROW_NAME := "guide_%s"
const NEW_PIP := "res://Assets/UI/ui_pip_new.png"
## A table's picture: a 32 px piece stepped down 2:1, as the orb tray steps its orbs.
const ICON := 16
const ROW_GAP := 4
const GROUP_GAP := 8
## A padlock where an open title's caret stands, as tall as the caret (`Accordion.CARET_LONG`).
const LOCK: Array[String] = [
	"..ooo..",
	".o...o.",
	".o...o.",
	"ooooooo",
	"ooooooo",
	"ooo.ooo",
	"ooo.ooo",
	"ooooooo",
	"ooooooo",
]

## In the order they stand, under their `group`'s heading. `open` true: there from the first step (the
## user's five, 2026-11-06; Fights, Equipment, Stats, Bag, Uniques, Camps and Menus mine, 2026-11-06).
## `text` is Markdown as `Changelog.markdown` draws it: `**` on a button the player presses and a term where
## it is first explained, a key in backticks, a table row of three cells [picture, name, value] (a path, a
## rune or "env:" and an environment, `_picture`). A change to a concept's rules is a change to its words here too.
const SECTIONS: Array[Dictionary] = [
	{"id": "start", "title": "Getting Started", "group": "Basics", "open": true,
		"text": [
			"You start on a single **charted** tile in the middle of the map. Everything around it is hidden by fog.",
			"- Select a tile next to your charted land and press **Chart** to fight for it.",
			"- Win the fight to chart the tile. The fog clears from the tiles around it.",
			"- Enemies drop gold, items and orbs. Everything goes straight into your bag.",
			"- Open **Items** `I` to equip what you find. Until your first ice wall falls, a green "
			+ "arrow marks an item better than the one you wear.",
			"- Every level you gain gives a skill point for your skill tree.",
			"- Select any charted tile and press **Move here** to walk to it.",
			"Each menu has a hotkey. **Settings > Controls** lists them all."]},
	{"id": "fights", "title": "Fights", "group": "Basics", "open": true,
		"text": [
			"Enemies come at you one at a time. Click an enemy to hit it. Your weapon also attacks on its own, "
					+ "as often as your attack speed allows.",
			"Defeat every enemy before the **fight clock** runs out to win.",
			"Damage past what an enemy has left carries into the next one as it arrives. Enough of it "
					+ "defeats that one too, and the rest carries on.",
			["Fight", "Enemies, time"],
			["Open land or road", "10 in 30s"],
			["Village, town or fortress", "15 in 60s"],
			["Chest (a Mimic)", "1 in 30s"],
			"**Elites** are stronger enemies that drop more and better loot. The last enemy of a fight is an elite, "
					+ "and in a settlement every fifth one is.",
			"### Losing",
			"- If the clock runs out, you lose and return to the tile you came from.",
			"- You keep everything the fight dropped before you lost.",
			"- Press **Retry** to try again, or get stronger on land you have already charted.",
			"- The flag in the top-right corner ends a fight early. You keep what it has dropped so far.",
			"### Farming",
			"- After you lose your first fight, charted tiles get a **Farm** button.",
			"- A farm run has no clock. Enemies keep coming until you press the flag.",
			"- Farming is how you gather gear, gold and experience for harder tiles. Settlements can't be farmed."]},
	{"id": "menus", "title": "Menus", "group": "Basics", "open": true,
		"text": [
			"The buttons in the top-left corner open the menus. Each has a hotkey:",
			["Menu", "Key"],
			["Items", "`I`"],
			["Heirlooms", "`H`"],
			["Skill tree", "`K`"],
			["Bounties", "`J`"],
			["Characters", "`R`"],
			["Collection", "`L`"],
			["Leaderboard", "`P`"],
			["Settings", "`O`"],
			["Guide", "`G`"],
			["Character", "`C`"],
			"- Click your portrait for your **Character** sheet: your stats, where they come from, and your curses.",
			"- **Characters** changes the hero you play as. Every hero plays the same.",
			"- **Heirlooms** appears once you own one.",
			"- **Leaderboard** ranks players by Gollux depth, ice walls broken (**Icebreaker**) and deepest tile "
					+ "charted (**Pathfinder**). "
					+ "Sign in with Google or Discord to join it and keep your save in the cloud."]},
	{"id": "equipment", "title": "Equipment", "group": "Gear", "open": true,
		"text": [
			"You wear seven pieces of gear: a weapon, an offhand, boots, a bag, an amulet and two rings. "
					+ "Boots make you walk faster on the map, and a bag gives you more bag slots.",
			["Weapon", "Known for"],
			["res://Assets/Gear/Iron Sword.png", "Sword", "Balance"],
			["res://Assets/Gear/Iron Dagger.png", "Dagger", "Speed, crits"],
			["res://Assets/Gear/Iron Mace.png", "Mace", "Bleed"],
			["res://Assets/Gear/Iron Claymore.png", "Greatsword", "Big hits"],
			"A greatsword takes both hands, so you can't hold an offhand with it.",
			["Offhand", "Gives"],
			["res://Assets/Gear/Iron Shield.png", "Shield", "Crit Damage"],
			["res://Assets/Gear/Iron Buckler.png", "Buckler", "Crit Chance"],
			["res://Assets/Gear/Wooden Torch.png", "Torch", "Sight"],
			["res://Assets/Gear/Tattered Book of Magic.png", "Book", "Intelligence"],
			["res://Assets/Gear/Masterwork Parrying Dagger.png", "Parrying dagger", "Swing Damage"],
			["res://Assets/Gear/Iron Shovel.png", "Shovel", "Chest Chance"],
			"### Materials",
			"Most gear comes in five **materials**. Each is stronger than the last, and the better ones only drop "
					+ "on deeper tiles.",
			["Material", "Drops from"],
			["res://Assets/Gear/Wooden Sword.png", "Wooden", "Item level 1"],
			["res://Assets/Gear/Iron Sword.png", "Iron", "Item level 3"],
			["res://Assets/Gear/Steel Sword.png", "Steel", "Item level 5"],
			["res://Assets/Gear/Golden Sword.png", "Golden", "Item level 7"],
			["res://Assets/Gear/Masterwork Sword.png", "Masterwork", "Item level 9"],
			"Boots, bucklers and daggers use other names for the same steps. Torches, books, parrying daggers, "
					+ "shovels and bags come in three materials, from item levels 1, 5 and 9. Rings and amulets come in one.",
			"### Attributes",
			"Gear above item level 5 needs **Strength**, **Dexterity** or **Intelligence** to equip. "
					+ "Rings, amulets and bags need none.",
			"Attributes come from gear and skill nodes, and every point gives a small bonus:",
			["Attribute", "Each point"],
			["Strength", "+0.2% damage"],
			["Dexterity", "+0.2% attack speed"],
			["Intelligence", "+0.2% experience"],
			"Gear you already wear keeps working if your attributes drop."]},
	{"id": "crafting", "title": "Crafting", "group": "Gear", "open": true,
		"text": [
			"Every item has an **item level**, a **rarity** and **modifiers**: the extra lines under its base stats.",
			"### Item level",
			"- An item's level is rolled up to the item level of the tile it dropped on. Elites can drop items up to "
					+ "2 levels higher, and bosses up to 3.",
			"- The rarer an item, the closer its level is to that limit.",
			"- A higher item level means higher base stats and stronger modifiers.",
			"### Rarity",
			"Rarity only decides how many modifiers an item has. An epic sword has the same base stats as a common one.",
			["Rarity", "Modifiers"],
			["Common", "0"],
			["Magic", "1-2"],
			["Rare", "3-4"],
			["Epic", "5-6"],
			["Unique", "Fixed"],
			"### Tiers",
			"Most modifiers roll a **tier**, from 1 up to the item's level. Higher tiers roll higher values.",
			"### Orbs",
			"Click an orb in your bag to pick it up, then click an item to use it. On a phone, tap the item to see "
					+ "its card, then tap the card to use it. Each tap on the card uses another orb. Right-click or press Escape to "
					+ "put it down.",
			["Orb", "Effect"],
			["res://Assets/Orbs/Orb of Transmutation.png", "Transmutation", "To magic"],
			["res://Assets/Orbs/Orb of Augmentation.png", "Augmentation", "+1 modifier"],
			["res://Assets/Orbs/Orb of Alchemy.png", "Alchemy", "+1 rarity"],
			["res://Assets/Orbs/Orb of Divinity.png", "Divinity", "New tiers"],
			["res://Assets/Orbs/Orb of Chaos.png", "Chaos", "New modifiers"],
			["res://Assets/Orbs/Orb of Exaltation.png", "Exaltation", "+1 tier"],
			"- Transmutation works only on common and magic items.",
			"- Alchemy keeps an item's modifiers and adds new ones for its new rarity. It stops at epic.",
			"- Augmentation adds a modifier if the item's rarity has room for one.",
			"- Divinity rerolls every modifier's tier and value, keeping the modifiers themselves. "
					+ "Chaos replaces every modifier, keeping the rarity.",
			"- Exaltation raises one random modifier a tier, and its value rises with it.",
			"- Divinity and Exaltation are the only orbs that work on uniques.",
			"- You start with Transmutation and Augmentation. The first and second ice walls unlock two more orbs each.",
			"### Ascended items",
			"An **ascended** item (+1, +2 and so on) rolls its modifiers as if it were 3 levels higher for each +1. "
					+ "Its base stats stay the same."]},
	{"id": "bag", "title": "Bag", "group": "Gear", "open": true,
		"text": [
			"Your bag holds 20 items, plus what your equipped bag adds.",
			"Past that you are **overencumbered**: you can't start a fight and you walk at half speed. "
					+ "Loot still drops into a full bag, but you can't buy anything.",
			"### Sorting",
			"Items are grouped by item level. The tabs at the top show one kind of item at a time. "
					+ "Each level's heading has two buttons:",
			"- The crossed-out chest stops you collecting that level's loot. New drops of that level are left behind, but never skill nodes.",
			"- The bin discards every item of that level. In a town with a gear merchant, it sells them instead.",
			"Mark an item **Never sell** to keep it out of the bin. **Settings** decides whether the bin asks about "
					+ "uniques, sells them or keeps them.",
			"### Shortcuts",
			["Key", "Does"],
			["Shift-click", "Equip or unequip"],
			["Ctrl-click", "Sell, or discard"],
			["Hold Alt", "Compare"],
			"### Item filter",
			"From the sixth ice wall, the **Item filter** `F` leaves behind drops below the rarity or material you "
					+ "choose, or too many levels under the land they drop on. Uniques and skill nodes are never left "
					+ "behind."]},
	{"id": "tree", "title": "Skill Tree", "group": "Gear", "open": true,
		"text": [
			"Every level after the first gives one **skill point**. Spend points in the **Skill tree** `K`.",
			"The tree is a list: each node sits under the one it hangs off, a step further in. Its badge shows the "
					+ "points in it out of the most it takes.",
			"Click or tap anywhere on a node's row, not just its icon, to put a point in it. Hold to keep spending.",
			"**Spend all** puts every free point into the nodes, nearest the root first, each as full as it goes. "
					+ "From the seventh ice wall, **Auto-fill** does this every time you level up. "
					+ "Switch it off at the tree's top right.",
			"### The root",
			"The **root** takes as many points as you like. Each point adds +1 damage and 1% increased damage.",
			"The root starts with one **skill branch**, a slot for a node below it. Ice walls add more.",
			"### Skill nodes",
			"**Skill nodes** drop from enemies. They wait beside the skill tree and take no room in "
					+ "the bag. Place one in an open slot to grow the tree.",
			"- Each node is a Strength, Dexterity or Intelligence node, and gives that attribute.",
			"- Its **tier** (I to IX) is how far from the root it can stand. A tier III node fits up to three steps out.",
			"- Its **connectors** are the slots it opens below it, from none to three.",
			"- A node takes tier + 2 skill points, more if a modifier on it says so.",
			"- Each point in a node adds its stats and modifiers once more.",
			"- A node only takes points once every node above it is full.",
			"Nodes are crafted with orbs, like gear. Rarer nodes have more modifiers, and the best modifiers only roll "
					+ "on high tiers. High tiers drop on high-level tiles.",
			"### Capstones",
			"**Capstones** are rare nodes with a special effect and nothing else. They take one skill point, fit at any "
					+ "depth, have no connectors, and orbs can't change them.",
			"### Placing nodes",
			"Each free slot sits under the node it hangs from, one for each of that node's connectors. The button at "
					+ "the tree's top right shows or hides them; hidden, they appear while you hold a node.",
			"Drag a skill node onto the tree. Drop it on a free slot to place it, or on a node to "
					+ "replace that node. Slots too far from the root for its tier are dimmed.",
			"You can also click or tap a node, then a free slot or a placed node.",
			"You can move a placed node only while you transcend: drag it by the grip on its right, or tap the grip, "
					+ "then a free slot. Everything under it moves with it.",
			"A skill node you place during a run remains **inert** and can't accept skill points until you transcend. "
					+ "A node you replace goes back to your bag. Points in nodes that lose the node above them come back "
					+ "to you.",
			"When you transcend, the nodes you take out go to your bag, which you leave behind.",
			"### Reset",
			"**Reset** refunds every point you have spent, for gold. The higher your level, the more it costs.",
			"Your nodes stay in the tree when you transcend. Your points start over with your level."]},
	{"id": "stats", "title": "Stats", "group": "Gear", "open": true,
		"text": [
			"Your **Character** sheet `C` lists every stat you have. Hover a stat to see where it comes from.",
			"### Offence",
			"- **Damage**: how hard each click and swing hits.",
			"- **Attack Speed**: how many times a second your weapon swings on its own.",
			"- **Crit Chance**: the chance a hit is critical.",
			"- **Crit Damage**: the extra damage a critical hit deals. At +50%, a crit deals one and a half times "
					+ "the damage.",
			"- **Bleed**: a hit that doesn't kill leaves a wound that deals this share of the hit every second, "
					+ "for one second after the last hit. Only the deepest wound counts.",
			"- **Burn**: every hit burns for this share of its damage over 3 seconds, and the burns stack.",
			"- **Bleed Speed** and **Burn Speed**: the same damage, dealt faster.",
			"- **Click Damage** and **Swing Damage**: more damage from your clicks, or from your weapon's own swings.",
			"- **Elite Damage**: more damage against elites and bosses.",
			"- **First Blow Damage**: more damage on your first hit against each enemy.",
			"- **Damage after a Click**: more damage for 3 seconds after you click.",
			"- **Double Strike Chance**: the chance a hit strikes twice. Every full 100% adds a sure extra hit.",
			"- **Main Weapon Modifiers**: makes the modifiers on your weapon stronger.",
			"- **Monster Weakness**: enemies have less health. 100 points is half.",
			"### Defence",
			"- **Fight Clock**: extra seconds on the fight clock, up to 8.",
			"- **Tile Weakness**: tile modifiers are weaker. 100 points is half.",
			"### Rewards",
			"- **Item Drop Rate**: more items, uniques and skill nodes.",
			"- **Item Rarity**: rarer items, and more uniques.",
			"- **Gold Find**, **Orb Find** and **Experience**: more of each.",
			"- **Elite Chance**: the chance a normal enemy appears as an elite.",
			"- **Chest Chance**: the chance a Chart fight turns out to be a chest.",
			"- **Salvage**: items you discard pay this share of their sale price.",
			"- **Camp Earnings**: camps pay more gold and experience.",
			"### Utility",
			"- **Bag Slots**: room for more items.",
			"- **Unburdened**: an overfull bag doesn't slow you down.",
			"- **Spawn Speed**: enemies reach you faster.",
			"- **Move Speed**: you walk faster on the map.",
			"- **Sight**: how far the fog clears around a tile you chart.",
			"- **Enemies per Fight**: more or fewer enemies in each fight.",
			"- **Node Skill Points** and **Node Power**: skill nodes of one attribute take more points, or grow "
					+ "stronger."]},
	{"id": "environments", "title": "Environments", "group": "World", "open": true,
		"text": [
			"The land is split into six environments, each with enemies of its own:",
			["Environment", ""],
			["env:grass", "Grassland", ""],
			["env:forest", "Forest", ""],
			["env:dirt", "Barrens", ""],
			["env:desert", "Desert", ""],
			["env:mountains", "Mountains", ""],
			["env:ice", "Ice", ""],
			"### Tile level",
			"Every tile has a **level**, shown when you select it: how many steps out from the start it lies. Higher "
					+ "levels mean tougher enemies and more gold.",
			"Every four levels, a tile's **item level** goes up by one. It decides how good the loot there is.",
			"### Fog",
			"Charting a tile clears the fog for 2 tiles around it. A torch clears more.",
			"### Tile modifiers",
			"Past the second ice wall, tiles carry **modifiers** that change their fight and reward you for it. "
					+ "Select a tile to read them.",
			"- Tiles further out carry more modifiers.",
			"- A numeral after a modifier (II, III) means it is stronger.",
			"- Farm runs and camps only carry four of them: Thick-skinned, Elite Ground, Barren and Gilded.",
			"### Chests",
			"Some tiles hold a **chest**. Charting one is a fight against a Mimic. Defeat it and the chest holds "
					+ "a unique half of the time, otherwise four items.",
			"The fortuneteller can mark the nearest chest you haven't seen, and a shovel gives your Chart fights "
					+ "a chance to turn up a chest."]},
	{"id": "towns", "title": "Towns", "group": "World", "open": true,
		"text": [
			"Villages, towns and fortresses are **settlements**. Select one you have charted and press **Enter town** "
					+ "to walk there and interact with its NPCs.",
			"Every settlement has a bounty board and a fortuneteller. The bigger it is, the more traders "
					+ "it has, out of the gear merchant, the orb vendor and the blacksmith.",
			["Settlement", "Traders"],
			["Village", "1"],
			["Town", "2"],
			["Fortress", "3"],
			"### Gear merchant",
			"- Sells items and buys yours.",
			"- **Restock** fills the shelf with new items. Each restock costs twice as much as the last.",
			"### Orb vendor",
			"- Sells orbs, and trades three of an orb for one of the next orb in your tray. Orbs can't be sold.",
			"### Blacksmith",
			"- **Upgrade** raises an item's level by one and improves its base stats. Its modifiers stay as they are.",
			"- Every upgrade has a 5% chance to break the item instead, and you pay either way. A broken item "
					+ "can't be upgraded, crafted or locked, and sells for less.",
			"- A blacksmith can upgrade items up to the item level of the land just inside the next ice wall.",
			"- **Lock** fixes one random modifier on an item. No orb can change it. An item can only have one lock.",
			"### Bounty board",
			"- The board posts three bounties, each asking you to kill a number of one enemy.",
			"- You can accept one bounty at a time. Kills only count on tiles of the level on its card or higher.",
			"- Return to the same town and press **Claim** for gold, experience and orbs, and sometimes an item.",
			"- Claim all three to clear the board and pick one of three rewards. **Skip** gives the reward up for "
					+ "good. Closing it any other way keeps it waiting in that town.",
			"- A cleared board comes back at a higher tier, up to III, with bigger bounties and better rewards.",
			"- **Bounties** `J` shows the bounty you are working on.",
			"### Fortuneteller",
			"Sells spells, shown as pictures. Hover one to see what it does:",
			"- Reveal every settlement in your region, and the tiles around each.",
			"- Mark the nearest chest you haven't seen.",
			"- Mark the nearest boss you haven't seen. The mark follows him if he runs.",
			"- **Appraise** the open item: every modifier it can roll, with its range and its odds.",
			"- Reveal a tile and the two rings of tiles around it.",
			"- Move to a settlement or the Gollux cave you have charted.",
			"The last two are **great spells**: each settlement casts them only once.",
			"She can also **dissolve** an orb you pick: it stops dropping for the rest of the world, and the "
					+ "others drop more often in its place. Dissolve as many as you like: the first costs 10M, and "
					+ "each other one ten times the last. Bringing one back is free.",
			"Once an ice wall has fallen, the fortuneteller can also help you transcend. With 24 uniques "
					+ "unlocked, you can **banish** a unique from your drops for the rest of the world. "
					+ "Each banishment costs twice as much as the last."]},
	{"id": "uniques", "title": "Uniques", "group": "World", "open": true,
		"text": [
			"**Uniques** are named items with fixed modifiers and an effect no other item has. Any enemy can drop "
					+ "one once you have made 100 kills.",
			"### Collection",
			"Every unique you find is recorded in your **Collection** `L`, whether you keep it or not.",
			"### Achievements",
			"Only a few uniques can drop at first. Each **achievement** you earn unlocks another one. Hold `Alt` "
					+ "over a unique in your Collection to see its achievement.",
			"- Achievements have four ranks. Each rank makes its unique stronger.",
			"- At rank IV, the unique gains an extra effect.",
			"Your collection and achievements are kept when you transcend."]},
	{"id": "camps", "title": "Camps", "group": "World", "open": true,
		"text": [
			"While the game is closed, your hero sets up **camp** on the farthest tile you can farm and keeps "
					+ "fighting there.",
			"When you come back, the camp pays out the gold, experience and loot it earned.",
			"- A camp holds 1 hour, plus 1 more for every ice wall you have ever broken. Time past that earns nothing.",
			"- Camps don't count toward bounties or achievements."]},
	{"id": "bosses", "title": "Bosses", "group": "World",
		"text": [
			"Every environment has its own **boss**. Bosses wait in **lairs** on open land, and a trail of "
					+ "footprints leads to each one. The fortuneteller can mark the nearest one you haven't seen.",
			"A lair is a single fight against the boss, with 60 seconds on the clock.",
			"A defeated boss always drops its own unique, which nothing else drops. The lair is then gone for "
					+ "the rest of the world.",
			["Environment", "Boss"],
			["env:grass", "Grassland", "Huge Knight"],
			["env:forest", "Forest", "Cerberus"],
			["env:dirt", "Barrens", "Minotaur"],
			["env:desert", "Desert", "Cyclops"],
			["env:mountains", "Mountains", "Dragon"],
			["env:ice", "Ice", "Frozen Golem"],
			"Boss uniques don't need an achievement to drop, and they have no ranks."]},
	{"id": "walls", "title": "Ice Walls", "group": "Endgame",
		"text": [
			"A ring of **ice walls** surrounds the land. Each wall is one fight against the wall itself, "
					+ "with 60 seconds on the clock.",
			"Break through and the map grows by twelve rings of land, with tougher enemies and better loot. "
					+ "The next wall stands at its edge.",
			"Every wall you break unlocks something for good. Unlocks carry over when you transcend.",
			["Unlock", "Wall"],
			["Orbs of Alchemy and Divinity", "1st"],
			["Orbs of Chaos and Exaltation", "2nd"],
			["Gollux, runes", "3rd"],
			["Distant charting", "4th"],
			["Loadouts", "5th"],
			["Item filter", "6th"],
			["Auto-fill", "7th"],
			["+1 skill branch each", "8th on"],
			["x2 damage each", "8th on"],
			["+1 camp hour", "Every wall"],
			"**Distant charting** lets you chart any tile you can see. You fight for each tile on the way there, "
					+ "one after another.",
			"Select a wall tile to see what breaking it unlocks."]},
	{"id": "transcend", "title": "Transcendence", "group": "Endgame",
		"text": [
			"**Transcending** ends your world and starts a new one. Once an ice wall has fallen, the fortuneteller "
					+ "in any settlement offers it for gold.",
			"### Kept",
			"- Your skill tree. Inert nodes become active.",
			"- Your heirlooms.",
			"- Your collection, achievements and characters.",
			"- Everything your ice walls have unlocked, and your Gollux depth.",
			"### Lost",
			"- The map, your bag, your equipment, gold, orbs and runes.",
			"- Your level and skill points. You earn points again as you level up.",
			"### Heirlooms",
			"- When you transcend, you can make one item you own an **heirloom**. It moves to the **Heirlooms** menu "
					+ "`H`, which has equipment slots of its own, and goes on there by itself if its slot is free.",
			"- Heirlooms you wear count alongside the rest of your gear.",
			"- In each new world, heirlooms drop to level 1 and climb back up as you chart higher-level land, up to "
					+ "the level they had.",
			"- Heirlooms can't be sold, and skill nodes can't become heirlooms.",
			"The transcension screen is also where you rearrange your skill tree and choose curses."]},
	{"id": "gollux", "title": "Gollux", "group": "Endgame",
		"text": [
			"Breaking the third ice wall opens a **cave** beside it. In every world after that, the cave appears "
					+ "beside the first wall you break. A red glow at the edge of the screen points toward it.",
			"Select the cave and press **Enter cave** to start a descent. The skull button under the corner "
					+ "buttons finds the cave on the map.",
			"### The descent",
			"- The cave is made of **depths** of 15 enemies each. One 60-second clock runs for the whole descent.",
			"- **Gollux** waits at the bottom of every depth. Beat him and he runs deeper: only then is the depth won.",
			"- When the clock runs out, the descent ends. You lose nothing.",
			"- Your deepest depth is kept across worlds, and every descent starts at the next one.",
			"- Depth 1 gives you a **skull**, depth 2 two more, depth 3 three more, and so on. You keep them all.",
			"- Enemies in the cave drop only **runes**: no gold, items or experience. Gollux always drops one.",
			"### Runes",
			"Select a charted tile you can farm, pick a rune under its **Runes** and press **Apply Rune**. The rune "
					+ "stays picked until you run out or press it again. Its effect lasts for 1,000 kills on that tile, "
					+ "counted in farm runs.",
			["Rune", "Effect"],
			[RuneTable.UNREST, "Unrest", "Adds a modifier"],
			[RuneTable.STILLNESS, "Stillness", "Removes a modifier"],
			[RuneTable.SHIFTING, "Shifting", "Rerolls tiers"],
			[RuneTable.UPHEAVAL, "Upheaval", "Rerolls modifiers"],
			[RuneTable.DEPTH, "Depth", "Enemies +4 levels"],
			[RuneTable.ASCENT, "Ascent", "Ascended drops"],
			"Runes never change a tile's own modifiers, only the ones runes added."]},
	{"id": "curses", "title": "Curses", "group": "Endgame",
		"text": [
			"Every **skull** you have gives you %d%% more damage. Each time you transcend, you can spend skulls "
					% Curses.SKULL_DAMAGE + "on **curses** for the next world.",
			"- A skull spent on a curse gives no damage in that world.",
			"- Each curse costs 1 to 3 skulls. It makes the world harder in one way and multiplies a reward in another.",
			"- For example, Pauper halves the gold enemies drop, and doubles their experience.",
			"- A curse lasts for one world. Your skulls are all yours again the next time you transcend.",
			"- Some curses can't be taken together.",
			"- Your **Character** sheet lists the curses on your current world."]},
]

var inventory: Inventory
var area := Rect2()
## The map's tiles, for an environment's swatch (`HexTileset.env_icon`); without it a swatch is blank.
var tileset: HexTileset
var _ui_scale: float
var _panel: VBoxContainer
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _foot: HBoxContainer
var _previous: Button
var _next: Button
## The section on the page, or "" for the list.
var _reading := ""
var _press := Vector2.INF
static var _lock: ImageTexture


func _init(player_inventory: Inventory, ui_scale: float, map_tileset: HexTileset = null) -> void:
	inventory = player_inventory
	tileset = map_tileset
	_ui_scale = ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel(TITLE, "Close the guide", closed.emit)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	_scroll = UITheme.scroll()
	UITheme.body_of(_panel).add_child(_scroll)
	_rows = UITheme.vbox(ROW_GAP)
	_scroll.add_child(_rows)
	_foot = HBoxContainer.new()
	var back := UITheme.back_button("Back to the guide")
	back.pressed.connect(open)
	_foot.add_child(back)
	var rest := Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(rest)
	_previous = UITheme.button("", "BrownIconButton", "")
	_previous.icon = load(BagPage.HIDE_ICON)
	_previous.pressed.connect(func() -> void: read(neighbour(_reading, -1)))
	_foot.add_child(_previous)
	_next = UITheme.button("", "BrownIconButton", "")
	_next.icon = load(BagPage.SHOW_ICON)
	_next.pressed.connect(func() -> void: read(neighbour(_reading, 1)))
	_foot.add_child(_next)
	UITheme.body_of(_panel).add_child(_foot)
	open()


## Whether the player has met the section `id`'s concept.
static func unlocked(player: Inventory, id: String) -> bool:
	var walls := int(player.tally.get("walls", 0)) > 0 or player.walls_credited > 0
	match id:
		"walls":
			return WALLS_MET in player.tips or walls
		"transcend":
			return walls or int(player.tally.get("transcended", 0)) > 0
		"bosses":
			return LAIR_MET in player.tips or player.uniques_found.any(UniqueTable.is_lair)
		"gollux":
			return "first_cave" in player.tips or player.dungeon_floors > 0 or player.dungeon_depth > 0
		"curses":
			return player.dungeon_depth > 0
	return true


static func is_new(player: Inventory, section: Dictionary) -> bool:
	return (not section.get("open", false) and unlocked(player, section["id"])
			and SEEN + str(section["id"]) not in player.tips)


static func has_new(player: Inventory) -> bool:
	return SECTIONS.any(func(section: Dictionary) -> bool: return is_new(player, section))


static func section_of(id: String) -> Dictionary:
	for section: Dictionary in SECTIONS:
		if section["id"] == id:
			return section
	return {}


## The section met `step` places from `id` in the list's order (-1 the one before), or "" past either end.
func neighbour(id: String, step: int) -> String:
	var met := SECTIONS.filter(func(section: Dictionary) -> bool: return unlocked(inventory, section["id"]))
	var at := met.find(section_of(id)) + step
	return str(met[at]["id"]) if at >= 0 and at < met.size() else ""


## The list of titles, which is where every opening of the page starts.
func open() -> void:
	_reading = ""
	_draw()


## The section `id` in the list's place; a new one is seen from here on.
func read(id: String) -> void:
	var section := section_of(id)
	if section.is_empty() or not unlocked(inventory, id):
		return
	if is_new(inventory, section):
		inventory.tips.append(SEEN + id)
		seen.emit()
	_reading = id
	_draw()


func reading() -> String:
	return _reading


func _draw() -> void:
	UITheme.clear(_rows)
	_rows.custom_minimum_size.x = BagPage.WIDTH
	_scroll.scroll_vertical = 0
	_foot.visible = not _reading.is_empty()
	if _reading.is_empty():
		UITheme.title_of(_panel).text = TITLE
		_list()
	else:
		var section := section_of(_reading)
		UITheme.title_of(_panel).text = str(section["title"])
		_step_button(_previous, neighbour(_reading, -1), "Previous: %s", "This is the first section")
		_step_button(_next, neighbour(_reading, 1), "Next: %s", "This is the last section")
		_rows.add_child(Changelog.markdown(section["text"], BagPage.WIDTH, _picture))
	if is_inside_tree():
		layout.call_deferred()


## Greyed past either end, saying so; else naming the section it goes to.
func _step_button(button: Button, to: String, named: String, none: String) -> void:
	button.disabled = to.is_empty()
	button.tooltip_text = none if to.is_empty() else named % section_of(to)["title"]


func _list() -> void:
	var group := ""
	for section: Dictionary in SECTIONS:
		if section["group"] != group:
			group = section["group"]
			var heading := MarginContainer.new()
			heading.add_theme_constant_override("margin_top", 0 if _rows.get_child_count() == 0 else GROUP_GAP)
			heading.add_child(UITheme.section(group))
			_rows.add_child(heading)
		_rows.add_child(_title_row(section))


## One title: its caret to say it opens, the red pip while it is new, or greyed under a lock until it is met.
func _title_row(section: Dictionary) -> HBoxContainer:
	var id := str(section["id"])
	var met := unlocked(inventory, id)
	var row := HBoxContainer.new()
	row.name = ROW_NAME % id
	row.add_theme_constant_override("separation", 4)
	row.add_child(UITheme.label(str(section["title"]), Palette.TEXT if met else UITheme.DISABLED_FONT_COLOR))
	if is_new(inventory, section):
		var pip := TextureRect.new()
		pip.texture = load(NEW_PIP)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pip)
	var rest := Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rest)
	var mark := TextureRect.new()
	mark.texture = Accordion.caret() if met else _lock_mark()
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	for child: Control in row.get_children():
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.mouse_filter = Control.MOUSE_FILTER_STOP if met else Control.MOUSE_FILTER_IGNORE
	if met:
		Cursors.wear(row, Cursors.HAND)
		row.gui_input.connect(_on_row_input.bind(id))
	return row


## Counted as it lets go, and not after a drag, which scrolled the list instead.
func _on_row_input(event: InputEvent, id: String) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_press = press.global_position
		return
	var still := _press.distance_to(press.global_position) <= BagPage.DRAG_THRESHOLD * _ui_scale
	_press = Vector2.INF
	if still:
		# Before the redraw takes the row out of the tree, or the map behind would take the release.
		accept_event()
		read(id)


static func _lock_mark() -> ImageTexture:
	if _lock == null:
		_lock = ImageTexture.create_from_image(UITheme.stamp(LOCK, {"o": UITheme.DISABLED_FONT_COLOR}))
	return _lock


## A table row's picture: an environment's swatch, a rune's mark, or a piece's art at half its size.
func _picture(key: String) -> Control:
	if key.begins_with("env:"):
		if tileset == null:
			var blank := Control.new()
			blank.custom_minimum_size = Vector2(ICON, ICON)
			return blank
		return tileset.env_icon(key.trim_prefix("env:"))
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = RuneTable.icon(key) if RuneTable.has(key) else load(key)
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## The bag's width in every window (the user's, 2026-11-06); held upright its whole room's height.
func layout() -> void:
	UITheme.dock(_panel, area, _ui_scale, UITheme.Dock.LEFT, layout, false, true)
