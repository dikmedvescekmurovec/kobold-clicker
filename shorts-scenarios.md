# Kobold Clicker: 100 Shorts

The best 100 Shorts out of a pool of 211 ideas, built on `shorts-guidelines.md`. The pool was the first 50 plus 161
new ideas; how they were scored and cut is at the end of this file. Twelve are already scripted
(`tools/clip_video.py <name>`, marked **Exists**); the rest are new, most on `tests/short.gd`.

Each heading carries its score out of 10: hook (0–3), payoff (0–3), how fresh it is next to the rest (0–2), and how
much the feature matters to the game (0–2).

---

## Rules for all 100

1. **Every number on screen comes from the recording.** `{dps}`, `{n}` and the like are filled from what the game
   showed, never typed in. If the roll or the fight doesn't give the payoff, change the seed, not the caption.
2. **No game words in the first 2 seconds.** Transcend, heirloom, ice wall, Gollux, rune, node, Divinity mean
   nothing to someone who has never played. The hook uses plain words; the game's name for a thing can appear once
   the picture has shown what it is.
3. **Hand-built heroes are fine for showing a mechanic** (as the existing Shorts do), but progress is labelled by
   walls broken, never by hours played, unless the footage is from a real save.
4. **Loop and end card together:** the payoff frame holds, the logo, the link and the store icon drop in for about
   1.5 s, fall away, and the Short cuts back to frame 0 (as `craft_short` already does). Rule 14 asks for the Google
   Play icon: use the web link, as the current Shorts do, until the store page is live.
5. **Captions:** Montserrat Bold, all caps, in the middle of the screen, 6 words or fewer for the hook, 2 lines at
   most. The voice is the reels' voice: short, cocky, talking to the player ("Trash.", "FINALLY.", "NOPE.").
6. **Frame:** record narrow (360x640 at `ui_scale` 1, 3x to 1080x1920) or crop in. On an upright window the nav
   bar sits along the foot, where YouTube's title also sits: crop or zoom so the action is above it.
7. **Hashtags:** `#gaming #idlegame #koboldclicker`. **Pinned comment:** the link, then the Short's comment
   question.
8. **Say what the game does, never why it was made that way,** unless the user has said why.

---

## The 100

Hook types: **End** (start at the end), **Question**, **Extreme**, **Mid-action**, **Challenge**, **Time-lapse**.

Ranked best first; the rank is also the order to post them in, except that two of one series should not go out back to back.

### Scored 10

#### 1. Never trust a chest · 10
`FREE LOOT?` · Chests on the map are mimics · Mid-action · ~18 s · New
- **Shows:** the cursor taps a chest on the map, the chest becomes a huge mimic: "NOPE." A frantic fight on the
  ordinary clock. **Payoff:** the mimic falls and a unique beam drops (half of mimics pay a unique, half four pieces
  of gear): "WORTH IT." **Loop:** another chest on the map.
- **Title:** Never open the chest · **Comment:** "Would you open it?"

### Scored 9

#### 2. One click, ten kills · 9
`ONE CLICK.` · Overkill · Extreme · ~15 s · New
- **Shows:** one huge number, then ten monsters falling down the line. Replayed slowed down, the leftover damage
  travels from body to body, shrinking ("{left} →"). **Payoff:** the last one dies to a tiny leftover: "KILLED BY
  {n}." **Loop:** the cursor over the first monster.
- **Title:** One click killed all ten · **Comment:** "Should overkill carry into the boss?"

#### 3. Stronger naked · 9
`STRONGER NAKED?` · Ascetic's Cord (more damage per empty slot) · Question · ~20 s · New
- **Shows:** full gear, then one item off per cut, the headline moving with each. **Payoff:** only the cord on, at
  {dps}: "NAKED. STRONGER." **Loop:** full gear.
- **Title:** My kobold is stronger naked · **Comment:** "Would you run it?"
- **Check:** post only if the recording ends higher; otherwise the hook is "HOW CLOSE?".

#### 4. It might break · 9
`IT MIGHT BREAK.` · The blacksmith's upgrade (5% chance to break the piece) · Mid-action · ~18 s · New
- **Shows:** the best weapon held up to the smith, one hammer swing per upgrade, sparks, "+1. +2. +3...", the tension
  growing with each. **Payoff:** whatever the seed gives: "BROKEN." or the top of the town's cap. **Loop:** the
  hammer raised.
- **Title:** Every hit has a 5% chance to break it · **Comment:** "When would you stop?"

#### 5. Trash to this? · 9
**Exists:** `craft_short` · Orbs · End

#### 6. I deleted everything · 9
**Exists:** `transcend_short` · Transcending · End
- **Alternative hook (rule 32):** `SAME MONSTER.` A world-one hero loses the first fight, then the same fight after
  transcending is cleared in one click.

#### 7. Uniques only · 9
`ONLY UNIQUES.` · The Gucci Hobo curse · Extreme · ~20 s · New
- **Shows:** "3 SKULLS." The gear comes off: "NO NORMAL GEAR." Only gold beams drop and the doll fills with one
  unique per cut. **Payoff:** a full doll of uniques: "DRIPPED." **Loop:** the naked start.
- **Title:** Uniques only. Nothing else. · **Comment:** "Best-dressed kobold?"
- **Risk:** the curse is named after a real brand. The title and hook avoid the name; whether it's shown on the
  curse's card is the user's call.

#### 8. One more orb · 9
`IT WAS PERFECT.` · Orb gambling, Chaos and Divinity · End · ~20 s · New
- **Shows:** a near-perfect card at {dps}, a Chaos orb over it: "ONE MORE..." The lines change and the damage drops in
  red, "AGAIN.", each press a cut. **Payoff:** whatever the seed gives: "WORTH IT." or "NEVER AGAIN." **Loop:** the
  card framed like the first.
- **Title:** It was perfect. Then I used one more orb · **Comment:** "Would you have stopped?"

#### 9. Trash, trash, FINALLY · 9
**Exists:** `unique_short` · Uniques, the grind · Mid-action
- **Alternative hook (rule 32):** the unique beam first: "1 IN {n} KILLS." **Comment:** "What's the best drop
  you've had?"

### Scored 8

#### 10. My first sword was broken · 8
`MY FIRST SWORD IS BROKEN.` · The opening: the Broken Sword, the first orbs · End · ~20 s · New
- **Shows:** the Broken Sword drops in the first kills; it doesn't swing on its own. The first Orb of Transmutation
  gives it +1 Damage, then an Orb of Augmentation gives it +1 Attack Speed. **Payoff:** "IT SWINGS." The sword
  moves by itself for the first time. **Loop:** the sword on the ground.
- **Title:** My first sword couldn't even swing · **Comment:** "What was your first weapon in any game?"

#### 11. No clicking, whole wall · 8
`NO CLICKING. WHOLE WALL.` · The Hands Off achievement (break a wall without clicking) · Challenge · ~20 s · New
- **Shows:** the hand lifted off the mouse, the wall's health bar full. The sword alone chips at it, with a clock and
  the bar in close-up. **Payoff:** the wall breaks and the Hands Off banner drops. **Loop:** the hand lifting off.
- **Title:** I broke the wall without clicking · **Comment:** "Could you keep your hands off?"

#### 12. What comes after a trillion? · 8
`WHAT COMES AFTER A TRILLION?` · Big-number damage and its suffixes · Question · ~15 s · New
- **Shows:** one damage figure across a run of heroes, one per cut: 123K, 1.23M, 45.6B, 789T, then Qa, Qi, Sx, Sp, Oc,
  No. **Payoff:** "Dc." **Loop:** back to "K".
- **Title:** What comes after a trillion? · **Comment:** "What's your biggest hit?"
- **Check:** what `BigNumber` writes past Dc, before claiming more.

#### 13. Every monster in my game · 8
`EVERY MONSTER. ONE CLICK EACH.` · The enemy roster (40+), the six lands · Extreme · ~25 s · New
- **Shows:** one monster per cut, about 0.5 s each, from slimes and rats to the Headless Horseman, Medusa and the
  Dragon, each felled by one click. **Payoff:** Gollux last. **Loop:** the first slime.
- **Title:** Every monster in my game in 25 seconds · **Comment:** "Which one's the coolest?"

#### 14. I died a knight · 8
`I DIED A KNIGHT.` · The intro comic, Gollux · Question · ~20 s · New
- **Shows:** the knight falling to Gollux, panel by panel, until he wakes as a kobold at the ice wall: "NOW I'M THIS."
  **Payoff:** Gollux in his cave, the cursor over him: "REMATCH." **Loop:** the knight.
- **Title:** I died a knight. Woke up a kobold. · **Comment:** "Revenge or run?"

#### 15. Left or right? · 8
`LEFT OR RIGHT?` · A fork in the fog · Question · ~15 s · New
- **Shows:** the fork, a 1.5 s freeze on "PICK." Left: a dead end with a chest. Right: a town. **Payoff:** "LEFT: A
  MIMIC. RIGHT: A TOWN." **Loop:** the fork.
- **Title:** Left or right? Pick fast · **Comment:** "Which did you pick?"
- A series, with a new fork in each episode.

#### 16. He ran away · 8
`COME BACK HERE.` · A boss's three lives, footprints, the lair · Mid-action · ~22 s · New
- **Shows:** a boss on his last sliver runs, his footprints two stops deeper. The chase, the second life, the lair
  with three bars. **Payoff:** the third life down and the lair's unique beam. **Loop:** footprints.
- **Title:** The boss ran away. Twice. · **Comment:** "Would you chase him?"

#### 17. Five curses at once · 8
`I TOOK 5 CURSES.` · Stacking curses on the skull budget · Extreme · ~22 s · New
- **Shows:** skulls spent one curse at a time on the black screen, each reward stamping. The world played under all
  of them. **Payoff:** the rewards multiplied on one drop or one fight. **Loop:** the skull budget full.
- **Title:** I stacked five curses on purpose · **Comment:** "Which five would you take?"

#### 18. One life · 8
`ONE LOSS. WORLD OVER.` · The No Second Chances curse · Challenge · ~22 s · New
- **Shows:** the curse picked; every fight played with the clock close; double loot. A fight goes down to the last
  second. **Payoff:** won ("STILL ALIVE.") or lost ("WORLD OVER."), whichever the run gave. **Loop:** the curse card.
- **Title:** One loss and my whole world ends · **Comment:** "Would you risk it?"

#### 19. Gold is damage · 8
`MORE GOLD. MORE DAMAGE.` · Hoardheart (+10% a digit of gold) with The Tithe (gold, no gear) · Extreme · ~20 s · New
- **Shows:** fights drop only gold, and each new digit stamps "+10%". **Payoff:** "{digits} DIGITS. +{total}%."
  **Loop:** the counter rolling over.
- **Title:** My gold is my damage · **Comment:** "Spend it or keep it?"

#### 20. Click or don't? · 8
`CLICK OR DON'T CLICK?` · Metronome vs Berserker's Band · Question · ~22 s · New
- **Shows:** Metronome on: "CLICKS DEAL ZERO." Zeros float up while the sword hits for {times}x. Berserker's Band on:
  "SWORD NEVER SWINGS." Frantic clicking. Same land, same clock. **Payoff:** "{a}s VS {b}s.", the winner stamped.
  **Loop:** a cursor hovering, not clicking.
- **Title:** Never click again? · **Comment:** "Team click or team swing?"

#### 21. No weapon, ice wall · 8
`NO WEAPON. ICE WALL.` · The Bare Knuckles achievement (break a wall with no weapon) · Challenge · ~20 s · New
- **Shows:** the doll's weapon slot emptied, the kobold punching the wall, the bar barely moving. Fast cuts of
  clicking. **Payoff:** it falls with the clock nearly out, and the Bare Knuckles banner drops. **Loop:** the empty
  weapon slot.
- **Title:** I punched through a wall of ice · **Comment:** "What would you take off next?"

#### 22. The rarest line in the game · 8
`THE RAREST LINE.` · +1 Attack Speed on a weapon · Extreme · ~18 s · New
- **Shows:** weapon after weapon, each card's lines zoomed and skipped: "NO." "NO." "NO." **Payoff:** "+1 ATTACK
  SPEED." on a card, then the sword visibly swinging faster. **Loop:** the next card.
- **Title:** The rarest line in my game · **Comment:** "How many weapons before you'd give up?"

#### 23. How far without me? · 8
`HOW FAR WITHOUT ME?` · Auto-chart (Nightwalkers) · Question · ~25 s · New
- **Shows:** Auto-chart at 40, the hands lifting away, the map panning, a wall falling on its own: "IT BROKE A WALL."
  **Payoff:** "DEAD AT {n}." or "40/40." **Loop:** the button pressed.
- **Title:** I let my boots play for me · **Comment:** "Guess how far before you watch again."

#### 24. The biggest tree · 8
`ZOOM OUT.` · A huge late-game skill tree (the Mastery achievement) · Extreme · ~12 s · New
- **Shows:** one node close up, then a long zoom out over branch after branch. **Payoff:** the whole tree on screen
  and "{n} NODES." **Loop:** the one node.
- **Title:** My skill tree has {n} nodes · **Comment:** "How big is yours?"

#### 25. Clutch · 8
`4 SECONDS. 6 LEFT.` · Last Gasp (triple damage at the end of the clock) · Mid-action · ~15 s · New
- **Shows:** the clock at 0:04 in red with six standing. "TRIPLE DAMAGE." One kill per hard cut. **Payoff:** the last
  kill at 0:00.{x}, "CLUTCH.", then the card. **Loop:** the clock back at 0:04.
- **Title:** 4 seconds left. 6 monsters. · **Comment:** "Would you wear this?"
- **Check:** time the land so the win really comes in the last seconds.

#### 26. Thirty seconds, ten monsters · 8
`30 SECONDS. 10 MONSTERS.` · The fight clock, clicks vs the auto swing · Mid-action · ~18 s · New (extend the
`click` reel)
- **Shows:** the clock starts at 0:30 and the sword swings on its own, slowly: one kill by 0:20, "TOO SLOW." The cursor
  starts clicking ("CLICK."), and each kill fills a pip with a hard cut. **Payoff:** the tenth pip fills with under a
  second left: "{t} LEFT." **Loop:** the next fight's clock at 0:30.
- **Title:** 30 seconds. 10 monsters. Go. · **Comment:** "How fast can you click?"

#### 27. Keep one item · 8
`YOU KEEP ONE.` · Heirlooms, naming one · Challenge · ~20 s · New
- **Shows:** a bag of epic gear fading to black but one piece. The star chart, the pick, the name typed in ("{name}").
  **Payoff:** the named heirloom carrying the new world's first fight. **Loop:** the bag fading.
- **Title:** Lose everything. Keep one item. · **Comment:** "What would you name yours?"

#### 28. This started at one · 8
`THIS STARTED AT {start}.` · Long-run progression · End · ~25 s · New
- **Shows:** the same panel at walls 0, 1, 3, 5, 7 and 10, one cut each: the number counting up, gear changing, the
  land changing. **Payoff:** "AND IT KEEPS GOING." **Loop:** the big number.
- **Title:** From {start} damage to {end} · **Comment:** "What's your number?"

#### 29. Later... · 8
**Exists:** `wall_short` · The wall's health bar · Challenge

#### 30. How far can you go? · 8
**Exists:** `explore_short` · The chart, the fog, the bands · Question

#### 31. Gollux · 8
**Exists:** `gollux_short` · The descent · Mid-action

#### 32. Eight hours, nobody clicking · 8
**Exists:** `camp_short` · Offline camps · Time-lapse
- **Add:** the comment question "How long were you gone?"

### Scored 7

#### 33. Speedrun to the first wall · 7
`FIRST WALL: HOW FAST?` · A real run from a new game to the first wall · Challenge · ~30 s · New (a real run)
- **Shows:** a timer in the corner from the first frame of a new game. Fast cuts of the first fights, the first
  sword, the first orb, the walk to the wall. **Payoff:** the wall falls and the timer stops at {t}. **Loop:** the new
  game.
- **Title:** New game to first ice wall in {t} · **Comment:** "Beat my time."

#### 34. Three weird things in my game · 7
`3 WEIRD THINGS IN MY GAME.` · A compilation: stronger naked, a bag in a bag, a mushroom hero · Extreme · ~20 s ·
New (footage from 3, 36 and 35)
- **Shows:** three cuts, about 5 s each, numbered. **Payoff:** "#1" is the one that tested best of the three, then
  the end card. **Loop:** "#3".
- **Title:** 3 weird things in my game · **Comment:** "Which is weirdest?"

---

#### 35. I'm a mushroom · 7
`I'M A MUSHROOM NOW.` · The heroes page, the Huge Mushroom · Extreme · ~12 s · New
- **Shows:** the kobold, then the heroes page and the Huge Mushroom picked. The mushroom fighting a boss. **Payoff:**
  the mushroom's killing blow. **Loop:** the kobold.
- **Title:** I'm playing as a mushroom · **Comment:** "Which hero would you pick?"

#### 36. A bag for my bag · 7
`I EQUIPPED A BAG.` · Bags as gear (up to +40 squares) · Extreme · ~15 s · New
- **Shows:** a full bag, then a bag item worn in the bag socket. The grid grows by {n} squares at once. **Payoff:**
  the new squares filling with loot. **Loop:** the full bag.
- **Title:** I put a bag in my bag · **Comment:** "Bag or weapon slot?"

#### 37. Bugs I fixed this month · 7
`MY FUNNIEST BUGS.` · Real fixed bugs from the changelog · Challenge · ~20 s · New
- **Shows:** one bug per cut, recreated or from old builds: the fortuneteller saying "a Iron Sword", the password box
  sliding into the corner, the game starting tiny behind the phone's keyboard, the map flinging the hero halfway
  across the world. **Payoff:** the fixed game running clean. **Loop:** the first bug.
- **Title:** The funniest bugs in my game · **Comment:** "Which one's worst?"
- **Check:** only bugs listed in `CHANGELOG.md`, as they actually looked.

#### 38. Never sell anything · 7
`NEVER SELL ANYTHING.` · Packmule's Harness (more damage per item carried) · Extreme · ~15 s · New
- **Shows:** an empty bag and weak hits, then the bag filling one item per cut, the headline climbing. **Payoff:** a
  stuffed bag and {dps}. **Loop:** an empty bag.
- **Title:** My hoarding is my damage · **Comment:** "Hoarder or seller?"

#### 39. Only works on grass · 7
`USELESS. USELESS. USELESS. GRASS.` · The six land uniques (Meadowstriders and the rest) · Mid-action · ~18 s · New
- **Shows:** Meadowstriders worn across the lands, normal damage in each: "USELESS." **Payoff:** on grassland, the hits
  are {times}x. **Loop:** the desert again.
- **Title:** These boots only work on grass · **Comment:** "Would you swap boots every land?"

#### 40. Break it here, it falls everywhere · 7
`HIT IT HERE.` · An ice wall is one line across the whole chart · End · ~15 s · New
- **Shows:** the map zoomed out with the wall drawn edge to edge, the hero at one point of it. The fight. **Payoff:**
  the crack running the whole width of the chart and the whole wall falling. **Loop:** the zoomed-out map.
- **Title:** I broke one spot. The whole wall fell. · **Comment:** "Where would you break it?"

#### 41. Every hit a gamble · 7
`EVERY HIT IS A GAMBLE.` · Gambler's Die (from almost nothing to {top}x) · Extreme · ~15 s · New
- **Shows:** tiny numbers, tiny, medium, tiny. **Payoff:** a {top}x blow one-shots the boss: "JACKPOT." **Loop:** the
  tiny numbers.
- **Title:** Every hit is a coin flip · **Comment:** "Would you gamble every swing?"

#### 42. Guess the drop · 7
`GUESS THE DROP.` · Rarities as a guessing game · Question · ~12 s · New
- **Shows:** a beam frozen before its colour shows. "3... 2... 1..." **Payoff:** the colour and the card. **Loop:**
  the next frozen beam.
- **Title:** Guess the drop before it lands · **Comment:** "Did you guess it?"
- A series: one beam per episode.

#### 43. Guess the damage · 7
`GUESS THE DAMAGE.` · The character panel · Question · ~12 s · New
- **Shows:** the doll's gear, one piece per cut, with the headline hidden. "3... 2... 1..." **Payoff:** the number.
  **Loop:** the doll.
- **Title:** Guess my damage from my gear · **Comment:** "How close were you?"
- A series, with a new doll in each episode.

#### 44. Sell all · 7
`{n} PIECES OF TRASH.` · Selling, gold · Extreme · ~15 s · New
- **Shows:** a full bag of junk, Sell all pressed, squares emptying in a wave, the gold rolling up. **Payoff:** the
  counter settles on {gold}. **Loop:** loot filling the bag again.
- **Title:** Selling {n} pieces of junk at once · **Comment:** "Sell everything or hoard?"

#### 45. Every loot beam · 7
`WAIT FOR GOLD.` · Rarities, the loot beam · End · ~18 s · New
- **Shows:** a gold beam cut away at its peak. Then one drop per rarity, worst to best, about 2 s each. **Payoff:** the
  unique's beam in full slow motion, then its card. **Loop:** the gold beam.
- **Title:** Every loot beam, worst to best · **Comment:** "Which colour makes you stop scrolling?"
- **Check:** which rarities throw a beam.

#### 46. Paid for bad luck · 7
`NO CRIT. NO CRIT. NO CRIT.` · Achievements unlocking uniques (Cold Streak → Serpent's Eye) · End · ~20 s · New
- **Shows:** the streak climbing, the Cold Streak banner, a tap showing Serpent's Eye, its red dot in the log. Worn,
  it raises crit chance with every miss. **Payoff:** one giant crit. **Loop:** "NO CRIT".
- **Title:** The game paid me for bad luck · **Comment:** "Worst luck you've ever had?"

#### 47. I banned an orb · 7
`DELETED FROM THE WORLD.` · The fortuneteller's Dissolve · Extreme · ~18 s · New
- **Shows:** the spell at "10M.", the commonest orb picked and gone. Then every other orb dropping more. **Payoff:**
  "{n} EXALTATIONS." **Loop:** the orb dissolving.
- **Title:** I banned an orb from my world · **Comment:** "Which orb would you ban?"

#### 48. The town pays in chests · 7
`CLEAR THE BOARD.` · The bounty board, tiers, chests · Mid-action · ~20 s · New
- **Shows:** bounty cards ticking off, Claim walking the hero to town, the chests by tier: dim, brighter, blinding.
  **Payoff:** the tier III chest's three rewards. Pick one. **Loop:** the chest's light.
- **Title:** This town paid me in chests · **Comment:** "Which reward would you take?"

#### 49. Monsters don't hit back · 7
`THEY DON'T HIT BACK.` · No enemy strikes: the clock is the only enemy · Question · ~15 s · New
- **Shows:** a monster swinging and nothing happening. ARMOUR, DODGE, BLOCK, THORNS struck out: "GONE." **Payoff:** the
  clock hitting 0:00 on an unfinished fight: "THE ONLY WAY TO LOSE." **Loop:** the swing.
- **Title:** My monsters don't hit back. On purpose. · **Comment:** "Good call or mistake?"

#### 50. I deleted my map · 7
`DELETING MY WHOLE MAP.` · The Delve chart that replaced the hex map · Mid-action · ~20 s · New
- **Shows:** the old hex map, "GONE.", the new chart: winding paths, loops, dead ends, the fog, a wall across it all.
  **Payoff:** a zoom out over the new chart. **Loop:** the hex map.
- **Title:** I deleted my game's whole map · **Comment:** "Old or new?"
- **Check:** footage of the hex map, from an older commit or from screenshots kept from then.

#### 51. I deleted helmets · 7
`I DELETED HELMETS.` · Helmets and body armour gone, bags and new off-hands in · Mid-action · ~15 s · New
- **Shows:** the old doll with a helmet and armour, both slots struck out, the new doll with a bag socket, a book, a
  parrying dagger and a shovel. **Payoff:** the new doll's damage headline. **Loop:** the old doll.
- **Title:** I deleted helmets from my game · **Comment:** "What slot would you cut?"
- **Check:** footage of the old doll from an older commit.

#### 52. Bleed that stacks · 7
`NO CLICKS. JUST BLEED.` · Labrys, the Minotaur's unique · Extreme · ~18 s · New
- **Shows:** without Labrys the bleed holds one value; with it, every swing adds a stack. "HANDS OFF." **Payoff:** a
  boss melting from bleed alone. **Loop:** the cursor leaving the screen.
- **Title:** This club makes bleed stack · **Comment:** "Bleed or crit?"
- **Check:** bleed ticks show as numbers; if not, zoom on the bar.

#### 53. Closed the game, got this · 7
`CLOSED THE GAME. GOT THIS.` · The camp's return, the Restless curse · End · ~18 s · New
- **Shows:** the welcome-back pop-up. Rewind: Restless picked ("CAMP x4."), the game closed, the sky turning.
  **Payoff:** the haul one item at a time, the best last. **Loop:** the pop-up.
- **Title:** I closed the game. My kobold didn't stop. · **Comment:** "Best thing your camp brought back?"

#### 54. The sky follows your clock · 7
`PLAYING AT 3 AM?` · Skies by the real time of day · Question · ~15 s · New
- **Shows:** the same fight at 6:00, 12:00, 18:00 and 21:00, with a clock overlay. **Payoff:** 3:00, the starry sky:
  "IT KNOWS." **Loop:** the night fight.
- **Title:** The sky follows your real clock · **Comment:** "When do you play?"
- **Check:** the recording needs a way to set the hour (`combat_scene.gd` reads the system clock).

#### 55. Too weak to wear it · 7
`TOO WEAK TO WEAR IT.` · Attribute requirements, Giant's Leafwrap (the Cyclops's unique) · End · ~18 s · New
- **Shows:** a great piece refused for its requirement, greyed. The Cyclops falls and drops the Leafwrap ("YOU MEET
  EVERY REQUIREMENT."). **Payoff:** the refused piece goes on. **Loop:** the refusal.
- **Title:** Too weak to equip it. Not anymore. · **Comment:** "Worth a unique slot?"

#### 56. Collecting is damage · 7
`EVERY FIND MAKES ME STRONGER.` · The collection log's damage bonus · Time-lapse · ~18 s · New
- **Shows:** the empty log, then uniques landing in it one per cut, the damage headline ticking up with each.
  **Payoff:** the full page and the bonus "+{n}%". **Loop:** the empty log.
- **Title:** My collection makes me stronger · **Comment:** "How many have you found?"

#### 57. Rerolling a legend · 7
`REROLLING A LEGEND.` · Divinity and Exaltation on a unique · Mid-action · ~15 s · New
- **Shows:** a unique's card with its rolled values; Divinity presses rerolling them, then Exaltations stepping them
  up. **Payoff:** the unique's damage headline at its best. **Loop:** the unique's card.
- **Title:** Even uniques can be rerolled · **Comment:** "Which unique would you perfect?"

#### 58. Click there · 7
`CLICK THERE.` · Distant charting · Mid-action · ~15 s · New
- **Shows:** a tap deep in the fog; the hero runs, and every stop in between is a 0.7 s fight cut. **Payoff:** "{n}
  STOPS. {m} DROPS." **Loop:** the tap.
- **Title:** One click, {n} fights · **Comment:** "Lazy or genius?"

#### 59. What's behind each wall · 7
`WHAT'S BEHIND EACH WALL?` · The unlock ladder, the damage doubling past the seventh wall · Question · ~25 s · New
- **Shows:** one wall per cut, each stamping its unlock: ALCHEMY + DIVINITY, CHAOS + EXALTATION, A CAVE AND RUNES,
  CHART ANYWHERE, 3 LOADOUTS, LOOT FILTER, THE TREE FILLS ITSELF. **Payoff:** walls 8, 9, 10: "x2. x4. x8." **Loop:**
  the next wall standing.
- **Title:** What's behind every ice wall · **Comment:** "Which unlock matters most?"
- **Check:** every stamp read from `WallUnlocks`. Abilities are not built: leave them out.

#### 60. The clock that never runs out · 7
`THE CLOCK NEVER RUNS OUT?` · Hourglass Amulet (each kill gives a second back) · Question · ~18 s · New
- **Shows:** a long run where every kill puts +1 s back on the clock, which hovers near the same number while the kill
  count climbs. **Payoff:** "{n} KILLS. {t} LEFT." **Loop:** the clock at the same number.
- **Title:** Every kill buys me a second · **Comment:** "How long could you keep it going?"

#### 61. Curse tier list · 7
`RATE MY CURSES.` · Six curses and what they pay · Challenge · ~25 s · New (the board is an edit overlay)
- **Shows:** one card per curse, downside then reward: Iron Foes (tougher enemies → 3x gold), Glass World (a faster
  clock → 3x damage), Berserker's World (no swings → clicks x4), Thick Fog (-2 Sight → uniques x4), Hungry Mimics
  (3x mimic health → 6 items), No Second Chances (one loss ends the world → x2 everything). **Payoff:** the last card
  into S. **Loop:** the empty board.
- **Title:** I rated every curse in my game · **Comment:** "Wrong order? Fight me."

#### 62. Six lands, six bosses · 7
`6 LANDS. 6 BOSSES.` · Lair bosses · Challenge · ~22 s · New
- **Shows:** Huge Knight (grassland), Cerberus (forest), Minotaur (dirt), Cyclops (desert) and Frozen Golem (ice),
  one per cut, each with a name stamp and its unique's icon. **Payoff:** the Dragon (mountains) falls and drops
  Hoardheart. **Loop:** the Dragon landing.
- **Title:** Every boss in my game · **Comment:** "Which one's the hardest?"

#### 63. The game is behind a door · 7
`THE GAME IS BEHIND A DOOR.` · The landing page, the Golden door · Question · ~12 s · New
- **Shows:** the landing page's cover loop and the Golden door asking for a password, then the game opening behind
  it. **Payoff:** "JOIN THE LIST." with the email field. **Loop:** the closed door.
- **Title:** My game is behind a locked door · **Comment:** "Want the key?"
- **Risk:** showing or giving out the password is the user's call. As written, the Short shows neither.

#### 64. Is it worth it? · 7
**Exists:** `worth_short` · Comparing items with Shift-click · Question

#### 65. Which one are you? · 7
**Exists:** `roster_short` · The 31 heroes · Question

#### 66. I built this · 7
**Exists:** `grow_short` · Growing the tree from dropped nodes · End

#### 67. 94 points · 7
**Exists:** `spend_short` · Spending skill points · Extreme

#### 68. God node · 7
**Exists:** `node_short` · Crafting a skill node · End

### Scored 6

#### 69. Everyone gets this by kill 120 · 6
`KILL 120. GET THIS.` · Squire's Blade, the first unique · Challenge · ~15 s · New
- **Shows:** a kill counter racing up with trash drops along the way. **Payoff:** Squire's Blade's beam at or before
  120 and its card. **Loop:** the counter at 0.
- **Title:** Every player gets this by kill 120 · **Comment:** "Did you get yours early?"

#### 70. The chest got hungry · 6
`THE CHEST GOT HUNGRY.` · The Hungry Mimics curse (3x mimic health, six items not four) · Challenge · ~18 s · New
- **Shows:** a mimic with a health bar three times longer. A long, frantic fight. **Payoff:** six pieces in a
  fountain. **Loop:** the chest sitting still.
- **Title:** I made the chests three times harder · **Comment:** "Worth the risk?"

#### 71. I dug up a monster · 6
`I DUG UP A MONSTER.` · The shovel (some stops turn out to be chests) · Mid-action · ~15 s · New
- **Shows:** a shovel in the off-hand, a chest popping out of a stop the hero has just charted, the mimic springing
  out of it. **Payoff:** the haul. **Loop:** the shovel.
- **Title:** My shovel keeps digging up monsters · **Comment:** "Shovel or shield?"

#### 72. Uniques in the dark · 6
`I CAN'T SEE ANYTHING.` · The Thick Fog curse (-2 Sight, uniques x4), the torch · Mid-action · ~18 s · New
- **Shows:** a chart in near-total darkness, only the Broken Torch's small light. Fights in the dark, gold beams
  dropping. **Payoff:** a pile of uniques. **Loop:** the dark.
- **Title:** I played blind for 4x the uniques · **Comment:** "Worth going blind?"

#### 73. Everything drops white · 6
`EVERYTHING DROPS WHITE.` · The Raw Finds curse (gear all common, orbs x5) · Extreme · ~15 s · New
- **Shows:** every drop common, "WHITE. WHITE. WHITE." Then the orbs: a shower of them. **Payoff:** a white sword
  crafted up the rarities with the curse's orbs. **Loop:** a white drop.
- **Title:** Every drop is junk. On purpose. · **Comment:** "Would you craft everything?"

#### 74. Everything faster · 6
`EVERYTHING FASTER. 3x DAMAGE.` · The Glass World curse (a third faster clock, 3x damage) · Mid-action · ~15 s · New
- **Shows:** the same fight before and after, side by side in time: the clock racing, the numbers tripled.
  **Payoff:** cleared with less time but bigger hits. **Loop:** the fast clock.
- **Title:** Faster clock, triple damage · **Comment:** "Good trade?"

#### 75. All in on strength · 6
`ALL STRENGTH. NOTHING ELSE.` · The Fanatic achievement (one attribute, none in the other two) · Challenge · ~18 s ·
New
- **Shows:** dexterity and intelligence gear taken off, strength stacked, the sheet's numbers moving. **Payoff:** the
  Fanatic banner and the unique it unlocks. **Loop:** the balanced sheet.
- **Title:** I put everything into strength · **Comment:** "Strength, dex or int?"
- **Check:** which unique Fanatic unlocks.

#### 76. Two items that hate each other · 6
`THESE TWO HATE EACH OTHER.` · Purist's Seal vs Patchwork Satchel · Question · ~20 s · New
- **Shows:** Patchwork on: more damage per attribute line worn. Purist on: more damage per item without one. The doll
  swaps in both directions. **Payoff:** both totals side by side. **Loop:** the two cards facing off.
- **Title:** These two items hate each other · **Comment:** "Purist or patchwork?"

#### 77. Built for one job · 6
`BUILT FOR ONE JOB.` · Mason's Chisel (triple damage against the ice wall), the Frozen Golem's unique · Extreme ·
~15 s · New
- **Shows:** ordinary monsters, ordinary hits. Then the wall: triple numbers. **Payoff:** the wall down in {t}.
  **Loop:** an ordinary monster.
- **Title:** This chisel only hits walls · **Comment:** "One-job items: yes or no?"

#### 78. Three heads, three hits · 6
`THREE HEADS. THREE HITS.` · Three-Headed Torc (on-hit effects three times), Cerberus · Extreme · ~15 s · New
- **Shows:** Cerberus falls and the Torc drops. Bleed and other on-hit effects each land three times per hit.
  **Payoff:** a bleed number three times as fast. **Loop:** Cerberus.
- **Title:** A three-headed dog dropped this · **Comment:** "Best on-hit build?"

#### 79. Every monster an elite · 6
`ALL ELITES.` · Banner of Challenge (the Huge Knight's unique), elites · Extreme · ~18 s · New
- **Shows:** the banner on, commons swapped for elites in one cut, a tight clock. **Payoff:** the last elite in the
  last second. **Loop:** the elites walking in.
- **Title:** This shield makes every monster elite · **Comment:** "Why would anyone wear this?"

#### 80. Dies at {share}% · 6
`HE DIDN'T EVEN FINISH.` · Headsman (a blow leaving an enemy under {share}% kills it) · Extreme · ~15 s · New
- **Shows:** health bars snapping from {share}% to nothing, one per cut, with "EXECUTED." stamps. **Payoff:** a boss
  executed at {share}%. **Loop:** a bar snapping.
- **Title:** This axe skips the last {share}% · **Comment:** "Execute or crit?"

#### 81. Stronger every kill · 6
`STRONGER EVERY KILL.` · Snowball (2% more damage a kill, up to double) · Time-lapse · ~15 s · New
- **Shows:** a meter in the corner climbing with each kill, the hits getting bigger. **Payoff:** "x2." and the last
  enemy one-shot. **Loop:** the meter at zero.
- **Title:** My damage doubles every fight · **Comment:** "Slow start or steady?"

#### 82. Three hits every blow · 6
`3 HITS. EVERY BLOW.` · Double Strike past 100% · Extreme · ~12 s · New
- **Shows:** the stat on the sheet: 100%, then 200%. Every swing lands two, then three blows. **Payoff:** a triple hit
  that kills. **Loop:** a single blow.
- **Title:** 200% double strike = 3 hits · **Comment:** "How high would you take it?"

#### 83. Click faster, hit harder · 6
`FASTER. FASTER. FASTER.` · Knucklebone Ring (each quick click adds to your clicks) · Mid-action · ~15 s · New
- **Shows:** slow clicks with small numbers. Then rapid clicking: the numbers grow click by click, with the ring's
  bonus counted on screen. **Payoff:** the bonus maxed at {most}% and a one-click kill. **Loop:** a slow click.
- **Title:** This ring rewards fast fingers · **Comment:** "How many clicks a second can you do?"

#### 84. I lost, now I farm · 6
`I LOST.` · Farm (unlocked by the first loss), farm runs · End · ~18 s · New
- **Shows:** a fight lost on the clock, then the Farm button appearing. The run: monsters coming forever, loot
  piling into the bag. **Payoff:** the bag full of loot and a level-up. **Loop:** the lost fight.
- **Title:** Losing unlocked the best button · **Comment:** "Farm or push?"

#### 85. The ruthless loot filter · 6
`FILTER OFF.` · Item filter · Challenge · ~20 s · New
- **Shows:** drops spraying and the bag filling up ("FULL."). F, set to Rare and up at Land -5: "FILTER ON." Kills,
  nothing, nothing, one rare beam. **Payoff:** a bag of only what's worth having. **Loop:** the spray.
- **Title:** My loot filter is ruthless · **Comment:** "What do you filter out?"

#### 86. Lock the good line · 6
`KEEP THIS. REROLL THE REST.` · The smith's lock, then Chaos · Mid-action · ~15 s · New
- **Shows:** one great line locked, then Chaos spammed: every other line changes, the locked one stays. **Payoff:**
  the full card all offence. **Loop:** the lock clicking shut.
- **Title:** Lock one line, reroll the rest · **Comment:** "Which line would you lock?"

#### 87. Reroll the shop · 6
`REROLL THE SHOP.` · The vendor's shelf and its paid rerolls · Mid-action · ~15 s · New
- **Shows:** a shelf of meh, rerolled one press at a time, the price ticking up. **Payoff:** the one piece worth
  buying, and Buy. **Loop:** the meh shelf.
- **Title:** Rerolling the shop until it's good · **Comment:** "How much would you pay?"

#### 88. x1.08 or +40%? · 6
`x1.08 OR +40%?` · Multiplier lines vs increased lines · Question · ~15 s · New
- **Shows:** two amulets, one with "Total Damage multiplied by 1.08", one with "+40% increased damage", each tried on
  with Shift-click. **Payoff:** the panel's own verdict. **Loop:** the two cards.
- **Title:** x1.08 or +40%? Guess. · **Comment:** "Did you guess right?"
- **Check:** use whatever lines and values the recording's pieces really have.

#### 89. Rate my build · 6
`RATE MY BUILD.` · The character sheet, gear, the tree · Question · ~15 s · New
- **Shows:** the doll, the sheet's headline, three standout lines, the tree zoomed out, one cut each. **Payoff:** the
  build's one-click kill. **Loop:** the doll.
- **Title:** Rate my build out of 10 · **Comment:** "Out of 10?"

#### 90. Horde · 6
`MORE MONSTERS. SAME CLOCK.` · Tile modifiers: Horde · Challenge · ~15 s · New
- **Shows:** the tile panel's "Horde: {n} more enemies", then a screen packed with monsters on the same clock.
  **Payoff:** the last one down and the tile's bigger pay. **Loop:** the panel.
- **Title:** More monsters, same time limit · **Comment:** "Would you take this tile?"

#### 91. The world has an edge · 6
`THE WORLD ENDS HERE.` · The chart's edges, the barren land past them · Question · ~12 s · New
- **Shows:** the camera following a path toward the top of the chart until the land turns barren and the paths
  stop. **Payoff:** the hero standing at the edge. **Loop:** the camera rising.
- **Title:** I found the edge of the world · **Comment:** "What should be past it?"

#### 92. She found him · 6
`WHERE DID HE GO?` · The fortuneteller's Hunt (the mark follows a fleeing boss) · Question · ~18 s · New
- **Shows:** Hunt cast, a badge pinned at the screen's edge, the map panning to it in the fog. He runs and the mark
  follows. **Payoff:** the mark on his lair and the last life falling. **Loop:** the badge appearing.
- **Title:** I paid a fortune teller to find a boss · **Comment:** "Worth the gold?"

#### 93. Every skull, +10% · 6
`KEEP THE SKULLS?` · Skulls from the depths · Question · ~18 s · New
- **Shows:** depth 1 pays 1 skull, depth 2 two more, depth 3 three more, the pile growing 1, 3, 6, 10, the damage
  climbing. **Payoff:** "{n} SKULLS. +{n×10}% DAMAGE." (They add, per `Curses.SKULL_DAMAGE`.) **Loop:** the counter.
- **Title:** Every skull is +10% damage · **Comment:** "Spend them on curses, or keep them?"

#### 94. My second kobold · 6
`I HAVE TWO OF ME.` · The heirloom doll · End · ~15 s · New
- **Shows:** the heirloom doll beside the hero's, filled over several worlds, one heirloom per cut. **Payoff:** both
  dolls full and the headline. **Loop:** the empty heirloom doll.
- **Title:** My old worlds still fight for me · **Comment:** "What would you pass down?"

#### 95. The town wants rats · 6
`THE TOWN WANTS {n} RATS.` · A bounty card · Challenge · ~15 s · New
- **Shows:** the card: a portrait and "{n}". A montage of rat kills, the counter ticking. **Payoff:** Claim and the
  reward. **Loop:** the card.
- **Title:** The town paid me to kill {n} rats · **Comment:** "Weirdest quest you've done?"
- **Check:** use whichever monster a real board posts.

#### 96. Can you beat #1? · 6
`CAN YOU BEAT #1?` · Leaderboards: Gollux, Icebreaker, Pathfinder · Challenge · ~15 s · New
- **Shows:** the podium, the three boards flipping, our own row lit and climbing. **Payoff:** our row at {rank}.
  **Loop:** the podium.
- **Title:** Can you beat #1? · **Comment:** "What's your depth?"
- **Check:** real board data only. Blur names unless their owners agreed.

#### 97. Three builds, one button · 6
`PRESS 1. 2. 3.` · Loadouts · Mid-action · ~15 s · New
- **Shows:** 1 a click build, 2 a swing build, 3 a gold build, the panel's numbers flashing with each press.
  **Payoff:** a swap mid-fight finishes the boss. **Loop:** pressing 1.
- **Title:** Three builds on one button · **Comment:** "Which build do you main?"

#### 98. Harder on purpose · 6
`HARDER. ON PURPOSE.` · Runes (Depth stacks, Ascent), tile modifiers · Question · ~20 s · New
- **Shows:** three Runes of Depth on one stop, the level stamping "+1. +1. +1.", then the Rune of Ascent, and a farm
  run. **Payoff:** an ascended item drops. **Loop:** "+1".
- **Title:** I made this level harder on purpose · **Comment:** "Why would anyone do this?"

#### 99. PC to phone · 6
`STARTED ON PC. FINISHED ON THE BUS.` · Cloud saves, playing on a phone · Mid-action · ~15 s · New
- **Shows:** a fight on a PC, the window closing, a phone opening the game on the same hero, the same bag, the fight
  carried on with taps. **Payoff:** the kill on the phone. **Loop:** the PC.
- **Title:** Same save on PC and phone · **Comment:** "Phone or PC?"

#### 100. Pick your weapon · 6
`PICK YOUR WEAPON.` · Sword, dagger (crits), mace (bleed), greatsword (big hits) · Challenge · ~20 s · New
- **Shows:** about 4 s each on the same monster under one word (the guide's "Known for"): BALANCE / CRITS / BLEED /
  BIG HITS. All four common, same item level. **Payoff:** the four kill times, the fastest stamped. **Loop:** the
  greatsword's hit.
- **Title:** Pick your weapon. Choose wisely. · **Comment:** "Which one do you main?"

---

## Coverage

| Feature | Shorts |
|---|---|
| Clicking, the clock, the auto swing | 11, 20, 21, 25, 26, 49, 60, 83 |
| Overkill | 2 |
| Big numbers | 12, 28 |
| Weapons, crit, bleed, double strike, execute | 22, 46, 52, 78, 80, 82, 100 |
| Farm runs | 84 |
| Rarities, loot beams | 9, 42, 45 |
| Uniques | 3, 7, 9, 19, 20, 25, 38, 39, 41, 46, 52, 55, 57, 60, 69, 76, 77, 78, 79, 80, 81 |
| Mimic chests | 1, 15, 70, 71 |
| Selling, gold | 19, 44 |
| Item filter | 85 |
| The opening, the first sword | 10, 33, 69 |
| Bags, off-hands | 36, 51, 71 |
| Collection log | 46, 56 |
| Orbs | 5, 8, 10, 47, 57, 73, 86 |
| Blacksmith | 4, 86 |
| Vendor | 44, 87 |
| Attributes, requirements | 55, 75, 76 |
| Comparing items, multiplier lines | 43, 64, 88 |
| Ice walls and their unlocks | 11, 21, 23, 29, 33, 40, 59, 77 |
| The chart and the fog | 15, 30, 50, 58, 91 |
| Distant charting, Auto-chart | 23, 58 |
| Lands, skies, monsters | 13, 39, 54, 62 |
| Tile modifiers, runes | 90, 98 |
| Bosses, lairs | 16, 62, 78, 92 |
| Elites | 79 |
| Gollux, skulls | 14, 31, 93 |
| Curses | 7, 17, 18, 53, 61, 70, 72, 73, 74, 93 |
| Transcending, heirlooms | 6, 27, 94 |
| The skill tree | 24, 66, 67, 68 |
| Camps | 32, 53 |
| Bounty board | 48, 95 |
| Fortuneteller | 47, 92 |
| Achievements | 11, 21, 24, 46, 75 |
| Heroes, story | 14, 35, 65 |
| Leaderboards | 96 |
| Loadouts | 97 |
| Phone, cloud saves | 99 |
| Landing page | 63 |
| Dev diary | 37, 49, 50, 51 |

**Left out on purpose:** settings, the guide page, crash reports, drag and drop, larger text: no payoff for a viewer.

## Series that repeat

Rule-breaking uniques (3, 19, 38, 39, 41, 52, 76, 77, 78, 79) · Is it worth it? (64, 88) · Guess (42, 43) · Left or right?
(15) · Can I break the wall...? (11, 21, 77) · I left it running (23, 32, 53) · Curses (7, 17, 18, 61, 72, 73, 74) · Dev diary (37, 49, 50, 51).

## Bench (good, but outside the 100)

Refine (the smith rerolling values; lost its place to 4, the break chance) · the seven capstones (their effects are
still in flux) · the transcension star chart · Banish · Duelist's Buckler · Worry Stone · Travelling Light · Tier IX
nodes · the six slimes · Iron Foes · Lone Heir.

---

## How the 100 were picked

### Round A: 161 new ideas (150 asked for)
I reread the code for what the first pass hadn't used: the achievements (Hands Off, Bare Knuckles, Fanatic, By a
Hair...), the remaining uniques, the tile modifiers, the curses' downsides, the smith's break chance, the shop's
rerolls, big-number suffixes, the hero list, the changelog's fixed bugs, and formats the first 50 lacked: guessing
games, a speedrun, a compilation, rate my build. That gave the 161 listed below.

### Round B: the four critics again
The same four critics as the first loop (the guidelines, an outsider, truth and feasibility, the whole portfolio)
went through the 161. What the truth critic caught this time:
- **"Code draws my backgrounds":** the art's provenance is unchecked and invites the wrong argument.
- **"My game's first name was a typo":** nothing shows "Incremendal" was a typo rather than a pun.
- **"Gear materials, worst to best":** I found no materials list in the code to check it against.
- **"Every hero is free":** true only "for now".
- **"The beta tester badge":** no longer earnable.
- **"Elites rain loot":** checked earlier, and false.
- **"The smith's upgrade can break it":** survived; checked at `BREAK_CHANCE` 0.05.
- **"Stack five curses":** survived; curses fit a skull budget.
- **"After a trillion":** survived; `BigNumber.SUFFIXES` runs K to Dc.

### Round C: scoring all 211
All 211 were scored on the same four parts: hook 0–3, payoff 0–3, fresh 0–2, the feature's weight 0–2. The cut line
fell at 6. Ties at 6 went to whichever covered a feature nothing else did (the filter, Horde, the world's edge,
cloud saves). One of the first 50 fell below the line: **Refine** (the smith rerolling values), beaten by **It might
break**, which has a real gamble. Six from the first loop's bench rose above it: Hunt, x1.08 or +40%, the shovel,
Packmule, Thick Fog and Mason's Chisel.

**The 100 are:** 49 of the first 50, 6 from the first bench, and 45 of the 161 new ideas.

### The 116 new ideas that were cut

| Why | Ideas |
|---|---|
| **Already covered** by a kept Short, with no new angle | By a Hair; Time to Spare; Drumroll; 1 click vs 1M clicks; Four drops off one body; Alchemy white to purple; Exaltation the safe orb; 1,000 Chaos orbs; Orb rain; Hold to spend; Inert nodes; Spend all; The funnel start; The fog lifting; The footprint trail; The Dragon's Hoardheart; Gollux's 15 floors; Skulls per depth; Revenge on Gollux; Berserker's World; Pacifist Hands; A funny heirloom name; Left or right #2; POV your first unique; Is the Tithe worth it; Is the shovel worth an off-hand; Is +1 attack speed worth a slot; The hex map dev diary; The overkill dev diary; Shields stopped dropping; Travelling Light; Unadorned; Starter uniques; Camp finds obey the filter; Treasure Hunter's Spade; Dead-end chests; Wall rubble; The black screen between worlds; The way out; Lone Heir |
| **No payoff you can see in 2 seconds** | Riposte; Elite vs First Blow damage; First Blow Damage; Lucky Wound; Magpie's Band; The tile's item level; Two-handers; The Book of Magic; Book node lines; Scholar's Grimoire; Zealot's Brand; Pendant of Accord; Butcher's Cleaver; Camp Earnings; Heirlooms climb with land; Orbs stay unlocked; Achievement ranks; The vendor's favourable roll; Masterwork bases; Rush and spawn speed; Courier's Boots; Worry Stone; Duelist's Buckler; Tier IX nodes; The lair's health split; Wild Tiles; Homeland; Long Winter; Ring of Walls; Iron Foes; No Rest; Camp hours per wall; Lean Pickings' +3 |
| **Interface, not a payoff** | The Stop button; Walk speed; The skull button; The tree on a phone; Crafting in three taps; The rotated phone layout; Dragging onto the smith; Selling in any town; Claim walks you there; Renaming your hero; The tutorial spotlight; Screen shake; Village, town and fortress; The Pathfinder board; The Icebreaker board; The Gollux board |
| **Untrue, temporary or unchecked** | The beta tester badge; Every hero is free; Code draws my backgrounds; My game's first name was a typo; Gear materials worst to best; Gollux drops rocks; Same seed, two players; Rare monsters you meet once |
| **Breaks a guideline** | Crit-sound ASMR (needs sound); 60 s of loot ASMR (too long, needs sound); The blacksmith roasts you (text-heavy); The cover made from sprites (no payoff); A waitlist ad (a call to action, not a Short); Balance by hand (nothing to see); Where the sounds came from (nothing to see); The phone typing bug (joined 37) |
| **Weak beside a kept neighbour** | The six slimes; The Frozen Golem's reveal; The cave's endless lineup; My 10th world; The star chart; Hell Knight vs kobold; The Goblin King; Strength, dex or int tree; All points in the root; Gilded and Barren tiles; The barrens |
