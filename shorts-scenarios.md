# Kobold Clicker: 100 Shorts

The best 100 Shorts out of a pool of 211 ideas, built on `shorts-guidelines.md`. The pool was the first 50 plus 161
new ideas; how they were scored and cut is at the end of this file. Twelve are already scripted
(`tools/clip_video.py <name>`, marked **Exists**); the rest are new, most on `tests/short.gd`.

Each heading carries its score out of 10: hook (0–3), payoff (0–3), how fresh it is next to the rest (0–2), and how
much the feature matters to the game (0–2).

---

## Rules for all 100

1. **Every number on screen comes from the recording.** `{dps}`, `{n}` and the like are filled from what the game
   showed, never typed in. If the roll or the fight doesn't give the payoff, change the seed, not the caption. Where
   a payoff card gives two versions ("if it broke: ..."), use the one the recording earned.
2. **No game words in the first 2 seconds.** Transcend, heirloom, ice wall, Gollux, rune, node, Divinity mean
   nothing to someone who has never played. The hook uses plain words; the game's name for a thing can appear once
   the picture has shown what it is.
3. **Hand-built heroes are fine for showing a mechanic** (as the existing Shorts do), but progress is labelled by
   walls broken, never by hours played, unless the footage is from a real save.
4. **Loop and end card together:** the payoff frame holds, the logo, the link and the Google Play badge drop in for
   about 1.5 s, fall away, and the Short cuts back to frame 0 (as `craft_short` already does). Leave the badge out
   until the store page is live.
5. **Captions** follow "On-screen text" in `shorts-guidelines.md`: Montserrat Bold, lowercase, in the middle of the
   screen, 2 lines at most. **Cards** is the whole of a Short's text: **Shows** adds no stamps or labels of its own.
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
Chests on the map are mimics · Mid-action · ~18 s · New
- **Cards:** [0–1s] "a chest!! unguarded!!" → [reveal] *no text* → [fight] "bonk it anyway" → [payoff] "gambler's die. mine now. teeth and all" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "free loot. nobody looking" · "finders keepers"
- **Shows:** the cursor taps a chest on the map, the chest becomes a huge mimic. A frantic fight on the
  ordinary clock. **Payoff:** the mimic falls and a unique beam drops (half of mimics pay a unique, half four pieces
  of gear). **Loop:** another chest on the map.
- **Title:** Never open the chest · **Comment:** "Would you open it?"

### Scored 9

#### 2. One click, ten kills · 9
**Exists:** `overkill_short` · Overkill · Extreme · ~15 s · New
- **Cards:** [0–1s] "i'm clicking once. ONCE" → [reveal] *no text* → [payoff] "the last one died to {n} damage. embarrassing" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "ten monsters, one finger" · "lazy plan: click once"
- **Shows:** one huge number, then ten monsters falling down the line. Replayed slowed down, the leftover damage
  travels from body to body, shrinking ("{left} →"). **Payoff:** the last one dies to a tiny leftover: "killed by
  {n}." **Loop:** the cursor over the first monster.
- **Title:** One click killed all ten · **Comment:** "Should overkill carry into the boss?"

#### 3. Stronger naked · 9
**Exists:** `naked_short` · Ascetic's Cord (more damage per empty slot) · Question · ~20 s · New
- **Cards:** [0–1s] "the cord says lose the clothes" → [build-up] "don't look" → [reveal] *no text* → [payoff] "{dps} a second. just the cord. it's cold" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my armour is holding me back" · "i trust the cord"
- **Shows:** full gear, then one item off per cut, the headline moving with each. **Payoff:** only the cord on, at
  {dps}. **Loop:** full gear.
- **Title:** My kobold is stronger naked · **Comment:** "Would you run it?"
- **Check:** post only if the recording ends higher; otherwise use the hook "is it close?"

#### 4. It might break · 9
**Exists:** `smith_short` · The blacksmith's upgrade (5% chance to break the piece) · Mid-action · ~18 s · New
- **Cards:** [0–1s] "5% chance it breaks. tiny number" → [build-up] "just one more" → [reveal] *no text* → [payoff] "+{n}. never doubted it" *(if it broke: "it was a good sword")* → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "95% safe is basically safe" · "one more hit can't hurt"
- **Shows:** the best weapon held up to the smith, one hammer swing per upgrade, sparks, "+1. +2. +3..", the tension
  growing with each. **Payoff:** whatever the seed gives: the piece breaks, or it reaches the town's cap. **Loop:** the
  hammer raised.
- **Title:** Every hit has a 5% chance to break it · **Comment:** "When would you stop?"

#### 5. Trash to this? · 9
**Exists:** `craft_short` · Orbs · End
- **Cards:** [0–1s] "nobody wants this sword. mine" → [build-up] "it just needs a little love" → [reveal] *no text* → [payoff] "{dps} a second. still my garbage" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the shop wouldn't even buy this" · "this sword is garbage. for now"

#### 6. I deleted everything · 9
**Exists:** `transcend_short` · Transcending · End
- **Cards:** [0–1s] "level 60. throwing it all away" → [reveal] *no text* → [after] "new world. same greedy kobold" → [payoff] "{dps} a second. should've done it sooner" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "goodbye, beautiful sword" · "the fortune teller said delete it all"
- **Alternative hook (rule 32):** "same monster." A world-one hero loses the first fight, then the same fight after
  transcending is cleared in one click.

#### 7. Uniques only · 9
The Gucci Hobo curse · Extreme · ~20 s · New
- **Cards:** [0–1s] "fancy clothes only. it's a curse" → [build-up] "plain gear is beneath me now" → [payoff] "{n} uniques at once. never looked better" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "cursed, and dressed for it" · "only the nicest stuff from now on"
- **Shows:** the gear comes off. Only gold beams drop and the doll fills with one
  unique per cut. **Payoff:** a full doll of uniques. **Loop:** the naked start.
- **Title:** Uniques only. Nothing else. · **Comment:** "Best-dressed kobold?"
- **Risk:** the curse is named after a real brand. The title and hook avoid the name; whether it's shown on the
  curse's card is the user's call.

#### 8. One more orb · 9
Orb gambling, Chaos and Divinity · End · ~20 s · New
- **Cards:** [0–1s] "it's perfect. i have one more orb" → [build-up] "that's fine. there are more orbs" → [reveal] *no text* → [payoff] "{orbs} orbs later: {dps}. told you" *(if worse: "it was perfect")* → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i should stop. i won't" · "perfect is a starting point"
- **Shows:** a near-perfect card at {dps}, a Chaos orb over it. The lines change and the damage drops in
  red, each press a cut. **Payoff:** whatever the seed gives: better than the start, or far worse. **Loop:** the
  card framed like the first.
- **Title:** It was perfect. Then I used one more orb · **Comment:** "Would you have stopped?"

#### 9. Trash, trash, FINALLY · 9
**Exists:** `unique_short` · Uniques, the grind · Mid-action
- **Cards:** [0–1s] "fourteen kills. nothing good yet" → [build-up] "keeping the socks anyway" → [reveal] *no text* → [payoff] "sage's abacus. no idea what it does. love it" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "kill fifteen is the lucky one" · "one more monster. then bed"
- **Alternative hook (rule 32):** the unique beam first: "1 in {n} kills." **Comment:** "What's the best drop
  you've had?"

### Scored 8

#### 10. My first sword was broken · 8
The opening: the Broken Sword, the first orbs · End · ~20 s · New
- **Cards:** [0–1s] "free sword. slightly broken" → [build-up] "it can't swing yet. i believe in it" → [reveal] *no text* → [payoff] "+1 attack speed. it swings by ITSELF" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my first sword is broken. i love it" · "one orb for damage, one for hope"
- **Shows:** the Broken Sword drops in the first kills; it doesn't swing on its own. The first Orb of Transmutation
  gives it +1 Damage, then an Orb of Augmentation gives it +1 Attack Speed. **Payoff:** The sword
  moves by itself for the first time. **Loop:** the sword on the ground.
- **Title:** My first sword couldn't even swing · **Comment:** "What was your first weapon in any game?"

#### 11. No clicking, whole wall · 8
The Hands Off achievement (break a wall without clicking) · Challenge · ~20 s · New
- **Cards:** [0–1s] "not clicking. not even once" → [build-up] "paws off. this is torture" → [payoff] "wall down. zero clicks. paws still clean" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "who needs fingers" · "the sword can handle this one"
- **Shows:** the hand lifted off the mouse, the wall's health bar full. The sword alone chips at it, with a clock and
  the bar in close-up. **Payoff:** the wall breaks and the Hands Off banner drops. **Loop:** the hand lifting off.
- **Title:** I broke the wall without clicking · **Comment:** "Could you keep your hands off?"

#### 12. What comes after a trillion? · 8
Big-number damage and its suffixes · Question · ~15 s · New
- **Cards:** [0–1s] "what comes after a trillion?" → [build-up] "qa? qi? who names these" → [payoff] "{n}dc. i've run out of fingers" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "a trillion is small now" · "my damage needs a bigger word"
- **Shows:** one damage figure across a run of heroes, one per cut: 123K, 1.23M, 45.6B, 789T, then Qa, Qi, Sx, Sp, Oc,
  No. **Payoff:** "Dc." **Loop:** back to "K".
- **Title:** What comes after a trillion? · **Comment:** "What's your biggest hit?"
- **Check:** what `BigNumber` writes past Dc, before claiming more.

#### 13. Every monster in my game · 8
The enemy roster (40+), the six lands · Extreme · ~25 s · New
- **Cards:** [0–1s] "everyone here gets one click" → [build-up] "the horseman had no head. made it easier" → [payoff] "{n} monsters. not one got a second click" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "nothing out here is safe" · "they lined up. bad idea"
- **Shows:** one monster per cut, about 0.5 s each, from slimes and rats to the Headless Horseman, Medusa and the
  Dragon, each felled by one click. **Payoff:** Gollux last. **Loop:** the first slime.
- **Title:** Every monster in my game in 25 seconds · **Comment:** "Which one's the coolest?"

#### 14. I died a knight · 8
The intro comic, Gollux · Question · ~20 s · New
- **Cards:** [0–1s] "i used to be a tall knight" → [build-up] "then i went into that cave" → [reveal] *no text* → [payoff] "gollux, {hp} hp. he owes me my height" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "this is how i got short" · "i had armour once. and dignity"
- **Shows:** the knight falling to Gollux, panel by panel, until he wakes as a kobold at the ice wall.
  **Payoff:** Gollux in his cave, the cursor over him. **Loop:** the knight.
- **Title:** I died a knight. Woke up a kobold. · **Comment:** "Revenge or run?"

#### 15. Left or right? · 8
A fork in the fog · Question · ~15 s · New
- **Cards:** [0–1s] "left or right? quick" → [reveal] *no text* → [payoff] "left had teeth. right had three shops" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "both paths smell like loot" · "i always go left"
- **Shows:** the fork, a 1.5 s freeze on Left: a dead end with a chest. Right: a town. **Payoff:** "left: a
  mimic. right: a town." **Loop:** the fork.
- **Title:** Left or right? Pick fast · **Comment:** "Which did you pick?"
- A series, with a new fork in each episode.

#### 16. He ran away · 8
A boss's three lives, footprints, the lair · Mid-action · ~22 s · New
- **Cards:** [0–1s] "come back!! we weren't done" → [build-up] "his footprints lead home. rookie mistake" → [reveal] *no text* → [payoff] "{unique}. shouldn't have run" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "a boss just ran from me" · "he left footprints. big mistake"
- **Shows:** a boss on his last sliver runs, his footprints two stops deeper. The chase, the second life, the lair
  with three bars. **Payoff:** the third life down and the lair's unique beam. **Loop:** footprints.
- **Title:** The boss ran away. Twice. · **Comment:** "Would you chase him?"

#### 17. Five curses at once · 8
Stacking curses on the skull budget · Extreme · ~22 s · New
- **Cards:** [0–1s] "more curses, more loot. all of them" → [build-up] "everything is faster and angrier. good" → [payoff] "x{gold} gold off one fight. i regret nothing" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "five skulls to spend" · "five curses. on purpose"
- **Shows:** skulls spent one curse at a time on the black screen, each reward stamping. The world played under all
  of them. **Payoff:** the rewards multiplied on one drop or one fight. **Loop:** the skull budget full.
- **Title:** I stacked five curses on purpose · **Comment:** "Which five would you take?"

#### 18. One life · 8
The No Second Chances curse · Challenge · ~22 s · New
- **Cards:** [0–1s] "lose once and my world is gone" → [build-up] "{t} seconds left. don't look at me" → [reveal] *no text* → [payoff] "still alive after {n} fights. double loot" *(if lost: "world over. i'd do it again")* → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "no second chances" · "double loot. one life"
- **Shows:** the curse picked; every fight played with the clock close; double loot. A fight goes down to the last
  second. **Payoff:** won or lost, whichever the run gave. **Loop:** the curse card.
- **Title:** One loss and my whole world ends · **Comment:** "Would you risk it?"

#### 19. Gold is damage · 8
Hoardheart (+10% a digit of gold) with The Tithe (gold, no gear) · Extreme · ~20 s · New
- **Cards:** [0–1s] "my ring loves money" → [build-up] "no gear drops. just gold. fine by me" → [payoff] "{digits}-digit gold pile: +{total}% damage. don't spend it" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "every coin is a punch" · "rich kobolds hit harder"
- **Shows:** fights drop only gold, and each new digit stamps "+10%". **Payoff:** "{digits} digits. +{total}%."
  **Loop:** the counter rolling over.
- **Title:** My gold is my damage · **Comment:** "Spend it or keep it?"

#### 20. Click or don't? · 8
Metronome vs Berserker's Band · Question · ~22 s · New
- **Cards:** [0–1s] "click or don't click?" → [build-up] "this sword hates my clicks" → [build-up] "this ring hates my sword" → [payoff] "{a}s vs {b}s. my fingers have opinions" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "to click or not to click" · "my fingers are confused"
- **Shows:** Metronome on: clicks deal zero, and zeros float up while the sword hits for {times}x. Berserker's Band on: the sword never
  swings, and the clicking turns frantic. Same land, same clock. **Payoff:** "{a}s vs {b}s", the winner stamped.
  **Loop:** a cursor hovering, not clicking.
- **Title:** Never click again? · **Comment:** "Team click or team swing?"

#### 21. No weapon, ice wall · 8
The Bare Knuckles achievement (break a wall with no weapon) · Challenge · ~20 s · New
- **Cards:** [0–1s] "no sword. just paws" → [build-up] "ice is just hard water" → [payoff] "wall down. {t}s left. paws numb" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i left my sword at home. on purpose" · "punching a wall. a big one"
- **Shows:** the doll's weapon slot emptied, the kobold punching the wall, the bar barely moving. Fast cuts of
  clicking. **Payoff:** it falls with the clock nearly out, and the Bare Knuckles banner drops. **Loop:** the empty
  weapon slot.
- **Title:** I punched through a wall of ice · **Comment:** "What would you take off next?"

#### 22. The rarest line in the game · 8
+1 Attack Speed on a weapon · Extreme · ~18 s · New
- **Cards:** [0–1s] "one line is rarer than the rest" → [build-up] "i will check every sword in this world" → [payoff] "+1 attack speed. weapon {n}. i'm not crying" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the perfect sword exists somewhere" · "{n} weapons checked so far..."
- **Shows:** weapon after weapon, each card's lines zoomed and skipped. **Payoff:** "+1 attack
  speed." on a card, then the sword visibly swinging faster. **Loop:** the next card.
- **Title:** The rarest line in my game · **Comment:** "How many weapons before you'd give up?"

#### 23. How far without me? · 8
Auto-chart (Nightwalkers) · Question · ~25 s · New
- **Cards:** [0–1s] "these boots walk themselves. nap time" → [build-up] "they broke a wall without me. good boots" → [payoff] "{n} stops deep. didn't touch a thing" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "40 stops, zero effort" · "the boots know the way"
- **Shows:** Auto-chart at 40, the hands lifting away, the map panning, a wall falling on its own.
  **Payoff:** "dead at {n}." or "40/40." **Loop:** the button pressed.
- **Title:** I let my boots play for me · **Comment:** "Guess how far before you watch again."

#### 24. The biggest tree · 8
A huge late-game skill tree (the Mastery achievement) · Extreme · ~12 s · New
- **Cards:** [0–1s] "my tree got a little big" → [reveal] *no text* → [payoff] "{n} nodes. ripped each one off a monster" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "it started as one node" · "i might have a tree problem"
- **Shows:** one node close up, then a long zoom out over branch after branch. **Payoff:** the whole tree on screen
  and "{n} nodes." **Loop:** the one node.
- **Title:** My skill tree has {n} nodes · **Comment:** "How big is yours?"

#### 25. Clutch · 8
Last Gasp (triple damage at the end of the clock) · Mid-action · ~15 s · New
- **Cards:** [0–1s] "four seconds, six monsters. easy" → [build-up] "the last seconds hit three times harder" → [payoff] "0.{x}s left. i planned that" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "plenty of time..." · "i work best under pressure"
- **Shows:** the clock at 0:04 in red with six standing. One kill per hard cut. **Payoff:** the last
  kill at 0:00.{x}, then the card. **Loop:** the clock back at 0:04.
- **Title:** 4 seconds left. 6 monsters. · **Comment:** "Would you wear this?"
- **Check:** time the land so the win really comes in the last seconds.

#### 26. Thirty seconds, ten monsters · 8
The fight clock, clicks vs the auto swing · Mid-action · ~18 s · New (extend the
`click` reel)
- **Cards:** [0–1s] "thirty seconds. ten monsters. slow sword" → [build-up] "fine. i'll do it myself" → [payoff] "ten down, {t}s to spare. sword's fired" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the sword is napping" · "ten monsters, thirty seconds"
- **Shows:** the clock starts at 0:30 and the sword swings on its own, slowly: one kill by 0:20. The cursor
  starts clicking, and each kill fills a pip with a hard cut. **Payoff:** the tenth pip fills with under a
  second left: "{t} left." **Loop:** the next fight's clock at 0:30.
- **Title:** 30 seconds. 10 monsters. Go. · **Comment:** "How fast can you click?"

#### 27. Keep one item · 8
Heirlooms, naming one · Challenge · ~20 s · New
- **Cards:** [0–1s] "i can keep one thing. ONE" → [build-up] "the sword? the boots? the amulet??" → [reveal] *no text* → [payoff] "{name}, +{n}. you're coming with me" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "everything goes but one" · "goodbye, stuff"
- **Shows:** a bag of epic gear fading to black but one piece. The star chart, the pick, the name typed in ("{name}").
  **Payoff:** the named heirloom carrying the new world's first fight. **Loop:** the bag fading.
- **Title:** Lose everything. Keep one item. · **Comment:** "What would you name yours?"

#### 28. This started at one · 8
Long-run progression · End · ~25 s · New
- **Cards:** [0–1s] "this used to be {start} damage" → [build-up] "one wall at a time" → [payoff] "{end} a second at wall {n}. not done" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i started with a broken sword" · "{start}. that was me once"
- **Shows:** the same panel at walls 0, 1, 3, 5, 7 and 10, one cut each: the number counting up, gear changing, the
  land changing. **Payoff:** the last panel, the number still climbing. **Loop:** the big number.
- **Title:** From {start} damage to {end} · **Comment:** "What's your number?"

#### 29. Later... · 8
**Exists:** `wall_short` · The wall's health bar · Challenge
- **Cards:** [0–1s] "my sword vs a wall of ice" → [build-up] "a scratch is a start" → [payoff] "wall {n} down. {unlock} is mine" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "it has a health bar, so it can die" · "the world stops here. i don't"

#### 30. How far can you go? · 8
**Exists:** `explore_short` · The chart, the fog, the bands · Question
- **Cards:** [0–1s] "the map is one path" → [build-up] "then it splits. and splits" → [reveal] *no text* → [payoff] "{n} bands and no end. my legs hate this" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "how far does this go" · "i keep walking. it keeps going"

#### 31. Gollux · 8
**Exists:** `gollux_short` · The descent · Mid-action
- **Cards:** [0–1s] "whatever shrank me lives down here" → [build-up] "deeper. it's getting cold" → [payoff] "depth {depth} won. +{n} skulls. who's short now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "something down here owes me a rematch" · "the cave goes deeper than i thought"

#### 32. Eight hours, nobody clicking · 8
**Exists:** `camp_short` · Offline camps · Time-lapse
- **Cards:** [0–1s] "game closed. kobold still working" → [build-up] "good kobold. don't wait up" → [payoff] "8 hours: {gold} gold, level {lvl}. i was asleep" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "see you in the morning, little guy" · "goodnight. keep hunting"
- **Add:** the comment question "How long were you gone?"

### Scored 7

#### 33. Speedrun to the first wall · 7
A real run from a new game to the first wall · Challenge · ~30 s · New (a real run)
- **Cards:** [0–1s] "new game. timer's on" → [build-up] "an orb already?? we're flying" → [payoff] "first ice wall in {t}. personal best" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "how fast can a kobold break a wall" · "timer's on and i'm already lost"
- **Shows:** a timer in the corner from the first frame of a new game. Fast cuts of the first fights, the first
  sword, the first orb, the walk to the wall. **Payoff:** the wall falls and the timer stops at {t}. **Loop:** the new
  game.
- **Title:** New game to first ice wall in {t} · **Comment:** "Beat my time."

#### 34. Three weird things in my game · 7
A compilation: stronger naked, a bag in a bag, a mushroom hero · Extreme · ~20 s ·
New (footage from 3, 36 and 35)
- **Cards:** [0–1s] "three rules here make no sense" → [build-up] "#3: a bag in my bag" → [build-up] "#2: i'm a mushroom" → [payoff] "#1: naked me hits harder. {dps} vs {dps2}" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "three things i still don't get" · "who made these rules"
- **Shows:** three cuts, about 5 s each, numbered. **Payoff:** "#1" is the one that tested best of the three, then
  the end card. **Loop:** "#3".
- **Title:** 3 weird things in my game · **Comment:** "Which is weirdest?"

---

#### 35. I'm a mushroom · 7
The heroes page, the Huge Mushroom · Extreme · ~12 s · New
- **Cards:** [0–1s] "i could be anyone. i picked mushroom" → [build-up] "a mushroom with a grudge" → [payoff] "{dps} a second. respect the fungus" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i'm a mushroom now. it's fine" · "new hero: mushroom"
- **Shows:** the kobold, then the heroes page and the Huge Mushroom picked. The mushroom fighting a boss. **Payoff:**
  the mushroom's killing blow. **Loop:** the kobold.
- **Title:** I'm playing as a mushroom · **Comment:** "Which hero would you pick?"

#### 36. A bag for my bag · 7
Bags as gear (up to +40 squares) · Extreme · ~15 s · New
- **Cards:** [0–1s] "bag full. solution: more bag" → [reveal] *no text* → [payoff] "+{n} squares. a bag inside a bag. genius" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "nowhere left to put my loot" · "i need more pockets"
- **Shows:** a full bag, then a bag item worn in the bag socket. The grid grows by {n} squares at once. **Payoff:**
  the new squares filling with loot. **Loop:** the full bag.
- **Title:** I put a bag in my bag · **Comment:** "Bag or weapon slot?"

#### 37. Bugs I fixed this month · 7
Real fixed bugs from the changelog · Challenge · ~20 s · New
- **Cards:** [0–1s] "the dev keeps breaking my world" → [build-up] ""a iron sword". a!!" → [payoff] "{n} fixes in v{version}. i'm watching you, dev" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "things that went wrong in my world" · "the map once threw me across the world"
- **Shows:** one bug per cut, recreated or from old builds: the fortuneteller saying "a Iron Sword", the password box
  sliding into the corner, the game starting tiny behind the phone's keyboard, the map flinging the hero halfway
  across the world. **Payoff:** the fixed game running clean. **Loop:** the first bug.
- **Title:** The funniest bugs in my game · **Comment:** "Which one's worst?"
- **Check:** only bugs listed in `CHANGELOG.md`, as they actually looked.

#### 38. Never sell anything · 7
Packmule's Harness (more damage per item carried) · Extreme · ~15 s · New
- **Cards:** [0–1s] "the shop wants my stuff. no" → [build-up] "every sock makes me hit harder" → [payoff] "{n} items carried. +{x}% damage. my back hurts" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "selling is for quitters" · "i'm keeping everything. forever"
- **Shows:** an empty bag and weak hits, then the bag filling one item per cut, the headline climbing. **Payoff:** a
  stuffed bag and {dps}. **Loop:** an empty bag.
- **Title:** My hoarding is my damage · **Comment:** "Hoarder or seller?"

#### 39. Only works on grass · 7
The six land uniques (Meadowstriders and the rest) · Mid-action · ~18 s · New
- **Cards:** [0–1s] "best boots ever. somewhere" → [build-up] "i'll try every land if i have to" → [reveal] *no text* → [payoff] "grass. x{times} damage. never leaving" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "best boots ever, one land only" · "i'll find where these work"
- **Shows:** Meadowstriders worn across the lands, normal damage in each. **Payoff:** on grassland, the hits
  are {times}x. **Loop:** the desert again.
- **Title:** These boots only work on grass · **Comment:** "Would you swap boots every land?"

#### 40. Break it here, it falls everywhere · 7
An ice wall is one line across the whole chart · End · ~15 s · New
- **Cards:** [0–1s] "i only need one tiny piece" → [reveal] *no text* → [payoff] "{n} stops of wall. one fight. oops" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "just this one spot..." · "one crack. how bad can it be"
- **Shows:** the map zoomed out with the wall drawn edge to edge, the hero at one point of it. The fight. **Payoff:**
  the crack running the whole width of the chart and the whole wall falling. **Loop:** the zoomed-out map.
- **Title:** I broke one spot. The whole wall fell. · **Comment:** "Where would you break it?"

#### 41. Every hit a gamble · 7
Gambler's Die (from almost nothing to {top}x) · Extreme · ~15 s · New
- **Cards:** [0–1s] "every hit is a dice roll" → [build-up] "come on, luck" → [reveal] *no text* → [payoff] "{top}x. boss gone in one roll" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "feeling lucky today" · "every swing is a coin flip"
- **Shows:** tiny numbers, tiny, medium, tiny. **Payoff:** a {top}x blow one-shots the boss. **Loop:** the
  tiny numbers.
- **Title:** Every hit is a coin flip · **Comment:** "Would you gamble every swing?"

#### 42. Guess the drop · 7
Rarities as a guessing game · Question · ~12 s · New
- **Cards:** [0–1s] "guess the colour. i say gold" → [reveal] *no text* → [payoff] "{rarity}. {item}. close enough" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "guess before it lands" · "something's falling and i want it"
- **Shows:** a beam frozen before its colour shows. "3.. 2.. 1.." **Payoff:** the colour and the card. **Loop:**
  the next frozen beam.
- **Title:** Guess the drop before it lands · **Comment:** "Did you guess it?"
- A series: one beam per episode.

#### 43. Guess the damage · 7
The character panel · Question · ~12 s · New
- **Cards:** [0–1s] "guess my damage. go" → [build-up] "the amulet looks expensive. that helps" → [reveal] *no text* → [payoff] "{dps} a second. did you guess higher?" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "how hard do i hit? no idea" · "all this gear has to add up"
- **Shows:** the doll's gear, one piece per cut, with the headline hidden. "3.. 2.. 1.." **Payoff:** the number.
  **Loop:** the doll.
- **Title:** Guess my damage from my gear · **Comment:** "How close were you?"
- A series, with a new doll in each episode.

#### 44. Sell all · 7
Selling, gold · Extreme · ~15 s · New
- **Cards:** [0–1s] "this is all junk. valuable junk" → [payoff] "{n} pieces of junk, {gold} gold. bye, junk" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "one button, all of it" · "time to sell my treasures"
- **Shows:** a full bag of junk, Sell all pressed, squares emptying in a wave, the gold rolling up. **Payoff:** the
  counter settles on {gold}. **Loop:** loot filling the bag again.
- **Title:** Selling {n} pieces of junk at once · **Comment:** "Sell everything or hoard?"

#### 45. Every loot beam · 7
Rarities, the loot beam · End · ~18 s · New
- **Cards:** [0–1s] "waiting for the gold one" → [build-up] "not gold... not gold..." → [reveal] *no text* → [payoff] "{unique}. gold. finally" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "every colour is good. gold is better" · "come on, gold"
- **Shows:** a gold beam cut away at its peak. Then one drop per rarity, worst to best, about 2 s each. **Payoff:** the
  unique's beam in full slow motion, then its card. **Loop:** the gold beam.
- **Title:** Every loot beam, worst to best · **Comment:** "Which colour makes you stop scrolling?"
- **Check:** which rarities throw a beam.

#### 46. Paid for bad luck · 7
Achievements unlocking uniques (Cold Streak → Serpent's Eye) · End · ~20 s · New
- **Cards:** [0–1s] "{n} hits. zero crits" → [build-up] "the game felt sorry for me" → [reveal] *no text* → [payoff] "serpent's eye. missing is my plan now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my luck is so bad it's a reward" · "crit. please. just one"
- **Shows:** the streak climbing, the Cold Streak banner, a tap showing Serpent's Eye, its red dot in the log. Worn,
  it raises crit chance with every miss. **Payoff:** one giant crit. **Loop:** the streak counter at zero.
- **Title:** The game paid me for bad luck · **Comment:** "Worst luck you've ever had?"

#### 47. I banned an orb · 7
The fortuneteller's Dissolve · Extreme · ~18 s · New
- **Cards:** [0–1s] "i don't like this orb. gone" → [build-up] "ten million gold. no regrets" → [payoff] "{n} exaltations from {kills} kills. good riddance" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "this orb is banned from my world" · "one less orb, more good ones"
- **Shows:** the spell's 10M price, the commonest orb picked and gone. Then every other orb dropping more. **Payoff:**
  "{n} exaltations." **Loop:** the orb dissolving.
- **Title:** I banned an orb from my world · **Comment:** "Which orb would you ban?"

#### 48. The town pays in chests · 7
The bounty board, tiers, chests · Mid-action · ~20 s · New
- **Cards:** [0–1s] "the town pays in chests" → [build-up] "chores. ugh. but chests" → [reveal] *no text* → [payoff] "tier iii. three prizes. i want all three" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the bounty board loves me" · "i do chores for chests"
- **Shows:** bounty cards ticking off, Claim walking the hero to town, the chests by tier: dim, brighter, blinding.
  **Payoff:** the tier III chest's three rewards. Pick one. **Loop:** the chest's light.
- **Title:** This town paid me in chests · **Comment:** "Which reward would you take?"

#### 49. Monsters don't hit back · 7
No enemy strikes: the clock is the only enemy · Question · ~15 s · New
- **Cards:** [0–1s] "monsters here never hit back" → [build-up] "the only thing i fear is the clock" → [reveal] *no text* → [payoff] "{n} defence stats deleted in v0.9.5. nobody misses them" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i've never been hit. not once" · "no armour needed. nobody swings"
- **Shows:** a monster swinging and nothing happening. Armour, dodge, block and thorns struck out. **Payoff:** the
  clock hitting 0:00 on an unfinished fight. **Loop:** the swing.
- **Title:** My monsters don't hit back. On purpose. · **Comment:** "Good call or mistake?"

#### 50. I deleted my map · 7
The Delve chart that replaced the hex map · Mid-action · ~20 s · New
- **Cards:** [0–1s] "the dev deleted my map" → [build-up] "now it's loops and dead ends" → [reveal] *no text* → [payoff] "30% more stops. fine. i'll walk" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "they took my hexes" · "my map is gone"
- **Shows:** the old hex map wiped away, then the new chart: winding paths, loops, dead ends, the fog, a wall across it all.
  **Payoff:** a zoom out over the new chart. **Loop:** the hex map.
- **Title:** I deleted my game's whole map · **Comment:** "Old or new?"
- **Check:** footage of the hex map, from an older commit or from screenshots kept from then.

#### 51. I deleted helmets · 7
Helmets and body armour gone, bags and new off-hands in · Mid-action · ~15 s · New
- **Cards:** [0–1s] "i had a helmet. had" → [build-up] "they gave me a shovel instead??" → [payoff] "bag slot: +40 squares. head's cold, pockets full" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my head feels cold" · "no armour. a bag slot though"
- **Shows:** the old doll with a helmet and armour, both slots struck out, the new doll with a bag socket, a book, a
  parrying dagger and a shovel. **Payoff:** the new doll's damage headline. **Loop:** the old doll.
- **Title:** I deleted helmets from my game · **Comment:** "What slot would you cut?"
- **Check:** footage of the old doll from an older commit.

#### 52. Bleed that stacks · 7
Labrys, the Minotaur's unique · Extreme · ~18 s · New
- **Cards:** [0–1s] "hands off. let it bleed" → [reveal] *no text* → [payoff] "labrys. {n} stacks, {dps} a second. i'm just watching" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "one cut, then another, then another" · "i'm not clicking. it's bleeding"
- **Shows:** without Labrys the bleed holds one value; with it, every swing adds a stack. **Payoff:** a
  boss melting from bleed alone. **Loop:** the cursor leaving the screen.
- **Title:** This club makes bleed stack · **Comment:** "Bleed or crit?"
- **Check:** bleed ticks show as numbers; if not, zoom on the bar.

#### 53. Closed the game, got this · 7
The camp's return, the Restless curse · End · ~18 s · New
- **Cards:** [0–1s] "closed the game. look what came back" → [build-up] "camp x4. sorry, camp" → [reveal] *no text* → [payoff] "{gold} gold and a {item}. good camp" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "back from a nap, bag's full" · "my kobold doesn't sleep"
- **Shows:** the welcome-back pop-up. Rewind: Restless picked ("camp x4."), the game closed, the sky turning.
  **Payoff:** the haul one item at a time, the best last. **Loop:** the pop-up.
- **Title:** I closed the game. My kobold didn't stop. · **Comment:** "Best thing your camp brought back?"

#### 54. The sky follows your clock · 7
Skies by the real time of day · Question · ~15 s · New
- **Cards:** [0–1s] "it's 3am. the sky knows" → [build-up] "it matches my window" → [payoff] "{n} skies, all on the real clock. go to bed" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "what time is it in my game? the real time" · "night shift kobold"
- **Shows:** the same fight at 6:00, 12:00, 18:00 and 21:00, with a clock overlay. **Payoff:** 3:00, the starry sky.
  **Loop:** the night fight.
- **Title:** The sky follows your real clock · **Comment:** "When do you play?"
- **Check:** the recording needs a way to set the hour (`combat_scene.gd` reads the system clock).

#### 55. Too weak to wear it · 7
Attribute requirements, Giant's Leafwrap (the Cyclops's unique) · End · ~18 s · New
- **Cards:** [0–1s] "this piece says i'm too weak. rude" → [build-up] "the cyclops had a fix" → [reveal] *no text* → [payoff] "giant's leafwrap. {dps} a second. who's weak now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "too weak? we'll see" · "requirements are a suggestion"
- **Shows:** a great piece refused for its requirement, greyed. The Cyclops falls and drops the Leafwrap ("you meet
  every requirement."). **Payoff:** the refused piece goes on. **Loop:** the refusal.
- **Title:** Too weak to equip it. Not anymore. · **Comment:** "Worth a unique slot?"

#### 56. Collecting is damage · 7
**Retired 2026-12-11:** the collection log no longer adds damage, and `collection_short_video.gd` is gone.
The collection log's damage bonus · Time-lapse · ~18 s · New
- **Cards:** [0–1s] "every new find makes me stronger" → [build-up] "the log keeps score" → [payoff] "{n} uniques logged: +{x}% damage. hobbies pay" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "collecting is my whole personality" · "one more for the log"
- **Shows:** the empty log, then uniques landing in it one per cut, the damage headline ticking up with each.
  **Payoff:** the full page and the bonus "+{n}%". **Loop:** the empty log.
- **Title:** My collection makes me stronger · **Comment:** "How many have you found?"

#### 57. Rerolling a legend · 7
Divinity and Exaltation on a unique · Mid-action · ~15 s · New
- **Cards:** [0–1s] "my best unique rolled badly" → [build-up] "one more roll. one more" → [reveal] *no text* → [payoff] "{line}: {a} to {b}. now it's a legend" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "even legends need a tune-up" · "perfect is close"
- **Shows:** a unique's card with its rolled values; Divinity presses rerolling them, then Exaltations stepping them
  up. **Payoff:** the unique's damage headline at its best. **Loop:** the unique's card.
- **Title:** Even uniques can be rerolled · **Comment:** "Which unique would you perfect?"

#### 58. Click there · 7
Distant charting · Mid-action · ~15 s · New
- **Cards:** [0–1s] "i want to be over there" → [build-up] "everything in the way: one fight" → [payoff] "{n} stops, {m} drops. didn't even walk" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "way over there looks nice" · "skipping the walk"
- **Shows:** a tap deep in the fog; the hero runs, and every stop in between is a 0.7 s fight cut. **Payoff:** "{n}
  stops. {m} drops." **Loop:** the tap.
- **Title:** One click, {n} fights · **Comment:** "Lazy or genius?"

#### 59. What's behind each wall · 7
The unlock ladder, the damage doubling past the seventh wall · Question · ~25 s · New
- **Cards:** [0–1s] "every wall here hides something" → [build-up] "i want all of it" → [payoff] "after wall seven: x2. x4. x8. not stopping" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "what's behind the ice?" · "the walls keep the good stuff"
- **Shows:** one wall per cut, each stamping its unlock: alchemy + divinity, chaos + exaltation, a cave and runes,
  chart anywhere, 3 loadouts, loot filter, the tree fills itself. **Payoff:** walls 8, 9, 10: "x2. x4. x8." **Loop:**
  the next wall standing.
- **Title:** What's behind every ice wall · **Comment:** "Which unlock matters most?"
- **Check:** every stamp read from `WallUnlocks`.

#### 60. The clock that never runs out · 7
Hourglass Amulet (each kill gives a second back) · Question · ~18 s · New
- **Cards:** [0–1s] "the clock can't end this fight" → [build-up] "each kill buys a second" → [payoff] "{n} kills, clock still at {t}. who's in charge now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "time is running out. or not" · "i'll stop when i'm done"
- **Shows:** a long run where every kill puts +1 s back on the clock, which hovers near the same number while the kill
  count climbs. **Payoff:** "{n} kills. {t} left." **Loop:** the clock at the same number.
- **Title:** Every kill buys me a second · **Comment:** "How long could you keep it going?"

#### 61. Curse tier list · 7
Six curses and what they pay · Challenge · ~25 s · New (the board is an edit overlay)
- **Cards:** [0–1s] "ranking curses by greed" → [build-up] "every curse hurts. some pay" → [payoff] "s tier: {curse}, {reward}. fight me" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my curses, worst to best" · "which curse is greediest"
- **Shows:** one card per curse, downside then reward: Iron Foes (tougher enemies → 3x gold), Glass World (a faster
  clock → 3x damage), Berserker's World (no swings → clicks x4), Thick Fog (-2 Sight → uniques x4), Hungry Mimics
  (3x mimic health → 6 items), No Second Chances (one loss ends the world → x2 everything). **Payoff:** the last card
  into S. **Loop:** the empty board.
- **Title:** I rated every curse in my game · **Comment:** "Wrong order? Fight me."

#### 62. Six lands, six bosses · 7
Lair bosses · Challenge · ~22 s · New
- **Cards:** [0–1s] "six bosses. six things they owe me" → [payoff] "the dragon's hoardheart. mine. so is his gold" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "six bosses owe me loot" · "every land has a big guy"
- **Shows:** Huge Knight (grassland), Cerberus (forest), Minotaur (dirt), Cyclops (desert) and Frozen Golem (ice),
  one per cut, each with a name stamp and its unique's icon. **Payoff:** the Dragon (mountains) falls and drops
  Hoardheart. **Loop:** the Dragon landing.
- **Title:** Every boss in my game · **Comment:** "Which one's the hardest?"

#### 63. The game is behind a door · 7
The landing page, the Golden door · Question · ~12 s · New
- **Cards:** [0–1s] "the game's behind a locked door" → [build-up] "i tried "kobold". i tried "loot"" → [reveal] *no text* → [payoff] "{n} already on the list. i'm not one of them" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "there's a door and i want in" · "knock knock"
- **Shows:** the landing page's cover loop and the Golden door asking for a password, then the game opening behind
  it. **Payoff:** the waiting list's email field. **Loop:** the closed door.
- **Title:** My game is behind a locked door · **Comment:** "Want the key?"
- **Risk:** showing or giving out the password is the user's call. As written, the Short shows neither.

#### 64. Is it worth it? · 7
**Exists:** `worth_short` · Comparing items with Shift-click · Question
- **Cards:** [0–1s] "two amulets. one is better" → [build-up] "this one. no, this one" → [reveal] *no text* → [payoff] "{winner}. +{dps} a second. i knew it" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the shiny one has to be better" · "math is hard. shift-click is easy"

#### 65. Which one are you? · 7
**Exists:** `roster_short` · The 31 heroes · Question
- **Cards:** [0–1s] "i could be any of these" → [build-up] "samurai? werewolf? the mushroom??" → [payoff] "31 heroes. same greed" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "who should i be today" · "new face, same greed"

#### 66. I built this · 7
**Exists:** `grow_short` · Growing the tree from dropped nodes · End
- **Cards:** [0–1s] "this was one grey root" → [build-up] "one node per monster" → [reveal] *no text* → [payoff] "{n} nodes, {dps} a second. i'm a gardener now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i grew this from nothing" · "monsters keep dropping my tree"

#### 67. 94 points · 7
**Exists:** `spend_short` · Spending skill points · Extreme
- **Cards:** [0–1s] "{n} points to spend. hold me back" → [build-up] "ok one more. ok one more" → [payoff] "{dps} to {dps2}. no notes" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "saved up a few points..." · "points burning a hole in my pocket"

#### 68. God node · 7
**Exists:** `node_short` · Crafting a skill node · End
- **Cards:** [0–1s] "this thing is common. so was i" → [build-up] "it just needs orbs. lots" → [reveal] *no text* → [payoff] "{line}, {line2}. placed. perfect" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "common now. not for long" · "everything can be crafted"

### Scored 6

#### 69. Everyone gets this by kill 120 · 6
Squire's Blade, the first unique · Challenge · ~15 s · New
- **Cards:** [0–1s] "everyone gets this by kill 120" → [build-up] "kill 90. it's coming. i can smell it" → [reveal] *no text* → [payoff] "kill {n}. squire's blade. right on time" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "120 kills for a free sword" · "my first unique is coming"
- **Shows:** a kill counter racing up with trash drops along the way. **Payoff:** Squire's Blade's beam at or before
  120 and its card. **Loop:** the counter at 0.
- **Title:** Every player gets this by kill 120 · **Comment:** "Did you get yours early?"

#### 70. The chest got hungry · 6
The Hungry Mimics curse (3x mimic health, six items not four) · Challenge · ~18 s · New
- **Cards:** [0–1s] "i made the chests angrier. on purpose" → [build-up] "three times the health. why" → [payoff] "6 pieces, not 4. the bites were fine" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the chests bite harder now" · "angrier chest, bigger reward"
- **Shows:** a mimic with a health bar three times longer. A long, frantic fight. **Payoff:** six pieces in a
  fountain. **Loop:** the chest sitting still.
- **Title:** I made the chests three times harder · **Comment:** "Worth the risk?"

#### 71. I dug up a monster · 6
The shovel (some stops turn out to be chests) · Mid-action · ~15 s · New
- **Cards:** [0–1s] "got a shovel. kobolds love digging" → [build-up] "found a chest!!" → [reveal] *no text* → [payoff] "{n} pieces from one hole. keep digging" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "dig dig dig" · "something's buried here"
- **Shows:** a shovel in the off-hand, a chest popping out of a stop the hero has just charted, the mimic springing
  out of it. **Payoff:** the haul. **Loop:** the shovel.
- **Title:** My shovel keeps digging up monsters · **Comment:** "Shovel or shield?"

#### 72. Uniques in the dark · 6
The Thick Fog curse (-2 Sight, uniques x4), the torch · Mid-action · ~18 s · New
- **Cards:** [0–1s] "can't see a thing. thrilled" → [build-up] "the good stuff hides in the dark" → [payoff] "{n} uniques in one run. who needs eyes" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "lights out, loot on" · "it's dark. that's the point"
- **Shows:** a chart in near-total darkness, only the Broken Torch's small light. Fights in the dark, gold beams
  dropping. **Payoff:** a pile of uniques. **Loop:** the dark.
- **Title:** I played blind for 4x the uniques · **Comment:** "Worth going blind?"

#### 73. Everything drops white · 6
The Raw Finds curse (gear all common, orbs x5) · Extreme · ~15 s · New
- **Cards:** [0–1s] "every drop is plain. on purpose" → [build-up] "but the orbs!! so many orbs" → [reveal] *no text* → [payoff] "plain sword to {rarity} in {n} orbs. not plain now" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "plain loot, fancy plans" · "boring drops, exciting orbs"
- **Shows:** every drop common. Then the orbs: a shower of them. **Payoff:** a white sword
  crafted up the rarities with the curse's orbs. **Loop:** a white drop.
- **Title:** Every drop is junk. On purpose. · **Comment:** "Would you craft everything?"

#### 74. Everything faster · 6
The Glass World curse (a third faster clock, 3x damage) · Mid-action · ~15 s · New
- **Cards:** [0–1s] "the clock got faster. so did i" → [payoff] "3x damage. cleared with {t}s left. barely" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the clock is in a hurry" · "fast clock, big hits"
- **Shows:** the same fight before and after, side by side in time: the clock racing, the numbers tripled.
  **Payoff:** cleared with less time but bigger hits. **Loop:** the fast clock.
- **Title:** Faster clock, triple damage · **Comment:** "Good trade?"

#### 75. All in on strength · 6
The Fanatic achievement (one attribute, none in the other two) · Challenge · ~18 s ·
New
- **Cards:** [0–1s] "dex and int are for nerds" → [build-up] "more strength. MORE" → [payoff] "{n} strength, 0 brains. {unique} unlocked" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "strength is the only stat" · "all in on muscles"
- **Shows:** dexterity and intelligence gear taken off, strength stacked, the sheet's numbers moving. **Payoff:** the
  Fanatic banner and the unique it unlocks. **Loop:** the balanced sheet.
- **Title:** I put everything into strength · **Comment:** "Strength, dex or int?"
- **Check:** which unique Fanatic unlocks.

#### 76. Two items that hate each other · 6
Purist's Seal vs Patchwork Satchel · Question · ~20 s · New
- **Cards:** [0–1s] "these two can't stand each other" → [build-up] "one loves stats. one hates them" → [payoff] "patchwork {a}, purist {b}. keeping both anyway" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "picking a side" · "two items, one me"
- **Shows:** Patchwork on: more damage per attribute line worn. Purist on: more damage per item without one. The doll
  swaps in both directions. **Payoff:** both totals side by side. **Loop:** the two cards facing off.
- **Title:** These two items hate each other · **Comment:** "Purist or patchwork?"

#### 77. Built for one job · 6
Mason's Chisel (triple damage against the ice wall), the Frozen Golem's unique · Extreme ·
~15 s · New
- **Cards:** [0–1s] "this chisel is useless. on monsters" → [reveal] *no text* → [payoff] "x3 on walls. down in {t}s. one job, done" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "one job and it's great at it" · "made for walls"
- **Shows:** ordinary monsters, ordinary hits. Then the wall: triple numbers. **Payoff:** the wall down in {t}.
  **Loop:** an ordinary monster.
- **Title:** This chisel only hits walls · **Comment:** "One-job items: yes or no?"

#### 78. Three heads, three hits · 6
Three-Headed Torc (on-hit effects three times), Cerberus · Extreme · ~15 s · New
- **Cards:** [0–1s] "the three-headed dog dropped this" → [reveal] *no text* → [payoff] "every hit lands three times. good dog" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "three heads, one necklace" · "the dog's gift"
- **Shows:** Cerberus falls and the Torc drops. Bleed and other on-hit effects each land three times per hit.
  **Payoff:** a bleed number three times as fast. **Loop:** Cerberus.
- **Title:** A three-headed dog dropped this · **Comment:** "Best on-hit build?"

#### 79. Every monster an elite · 6
Banner of Challenge (the Huge Knight's unique), elites · Extreme · ~18 s · New
- **Cards:** [0–1s] "this banner makes everything angry" → [build-up] "all elites. my idea. bad idea" → [payoff] "10 elites, {t}s to spare. good idea after all" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "only the big ones today" · "harder monsters, on purpose"
- **Shows:** the banner on, commons swapped for elites in one cut, a tight clock. **Payoff:** the last elite in the
  last second. **Loop:** the elites walking in.
- **Title:** This shield makes every monster elite · **Comment:** "Why would anyone wear this?"

#### 80. Dies at {share}% · 6
Headsman (a blow leaving an enemy under {share}% kills it) · Extreme · ~15 s · New
- **Cards:** [0–1s] "i don't finish them. they give up" → [reveal] *no text* → [payoff] "under {share}%? dead. close enough" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "close enough is dead enough" · "they just fall over"
- **Shows:** health bars snapping from {share}% to nothing, one per cut, with stamps. **Payoff:** a boss
  executed at {share}%. **Loop:** a bar snapping.
- **Title:** This axe skips the last {share}% · **Comment:** "Execute or crit?"

#### 81. Stronger every kill · 6
Snowball (2% more damage a kill, up to double) · Time-lapse · ~15 s · New
- **Cards:** [0–1s] "every kill makes me hit harder" → [build-up] "this could get silly" → [payoff] "x2 damage after {n} kills. the last one never stood a chance" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "slow start, big finish" · "i get stronger every kill"
- **Shows:** a meter in the corner climbing with each kill, the hits getting bigger. **Payoff:** "x2." and the last
  enemy one-shot. **Loop:** the meter at zero.
- **Title:** My damage doubles every fight · **Comment:** "Slow start or steady?"

#### 82. Three hits every blow · 6
Double Strike past 100% · Extreme · ~12 s · New
- **Cards:** [0–1s] "200% double strike. what happens?" → [reveal] *no text* → [payoff] "three hits every swing. math is great" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "doubling the double" · "more strikes than i can count"
- **Shows:** the stat on the sheet: 100%, then 200%. Every swing lands two, then three blows. **Payoff:** a triple hit
  that kills. **Loop:** a single blow.
- **Title:** 200% double strike = 3 hits · **Comment:** "How high would you take it?"

#### 83. Click faster, hit harder · 6
Knucklebone Ring (each quick click adds to your clicks) · Mid-action · ~15 s · New
- **Cards:** [0–1s] "slow clicks are sad clicks" → [build-up] "faster. my paw hurts" → [payoff] "+{most}% click damage. paw retired" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "click like you mean it" · "my finger is a blur"
- **Shows:** slow clicks with small numbers. Then rapid clicking: the numbers grow click by click, with the ring's
  bonus counted on screen. **Payoff:** the bonus maxed at {most}% and a one-click kill. **Loop:** a slow click.
- **Title:** This ring rewards fast fingers · **Comment:** "How many clicks a second can you do?"

#### 84. I lost, now I farm · 6
Farm (unlocked by the first loss), farm runs · End · ~18 s · New
- **Cards:** [0–1s] "i lost. then i got a present" → [build-up] "they never stop coming. perfect" → [payoff] "{n} items, level {a} to {b}. losing rules" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "losing was the best thing that happened" · "monsters forever"
- **Shows:** a fight lost on the clock, then the Farm button appearing. The run: monsters coming forever, loot
  piling into the bag. **Payoff:** the bag full of loot and a level-up. **Loop:** the lost fight.
- **Title:** Losing unlocked the best button · **Comment:** "Farm or push?"

#### 85. The ruthless loot filter · 6
Item filter · Challenge · ~20 s · New
- **Cards:** [0–1s] "junk every five seconds" → [build-up] "now the junk stays on the floor" → [reveal] *no text* → [payoff] "{n} kills, one drop kept: {item}. only the best" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "too much loot is a real problem" · "i only want the good stuff"
- **Shows:** drops spraying and the bag filling up. The filter (F) set to Rare and up at Land -5. Kills,
  nothing, nothing, one rare beam. **Payoff:** a bag of only what's worth having. **Loop:** the spray.
- **Title:** My loot filter is ruthless · **Comment:** "What do you filter out?"

#### 86. Lock the good line · 6
The smith's lock, then Chaos · Mid-action · ~15 s · New
- **Cards:** [0–1s] "one perfect line. the rest can go" → [build-up] "chaos, chaos... it stays put" → [reveal] *no text* → [payoff] "{locked} kept, {n} damage lines. all offence" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "lock the good one, reroll the rest" · "keeping this one line"
- **Shows:** one great line locked, then Chaos spammed: every other line changes, the locked one stays. **Payoff:**
  the full card all offence. **Loop:** the lock clicking shut.
- **Title:** Lock one line, reroll the rest · **Comment:** "Which line would you lock?"

#### 87. Reroll the shop · 6
The vendor's shelf and its paid rerolls · Mid-action · ~15 s · New
- **Cards:** [0–1s] "this shop sells garbage" → [build-up] "paying them to try again. and again" → [reveal] *no text* → [payoff] "{item}: {gold} gold, {n} rerolls. bargain" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "new stock please" · "the shop owes me something good"
- **Shows:** a shelf of meh, rerolled one press at a time, the price ticking up. **Payoff:** the one piece worth
  buying, and Buy. **Loop:** the meh shelf.
- **Title:** Rerolling the shop until it's good · **Comment:** "How much would you pay?"

#### 88. x1.08 or +40%? · 6
Multiplier lines vs increased lines · Question · ~15 s · New
- **Cards:** [0–1s] "x1.08 or +40%? guess" → [reveal] *no text* → [payoff] "{winner}. +{dps} a second. math is weird" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "small number, big number" · "the bigger number has to win"
- **Shows:** two amulets, one with "Total Damage multiplied by 1.08", one with "+40% increased damage", each tried on
  with Shift-click. **Payoff:** the panel's own verdict. **Loop:** the two cards.
- **Title:** x1.08 or +40%? Guess. · **Comment:** "Did you guess right?"
- **Check:** use whatever lines and values the recording's pieces really have.

#### 89. Rate my build · 6
The character sheet, gear, the tree · Question · ~15 s · New
- **Cards:** [0–1s] "my build is perfect. agree" → [build-up] "these are very good boots" → [payoff] "{dps} a second, one click a monster. 10/10" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "my build, rated by me: 10" · "be honest. no, be nice"
- **Shows:** the doll, the sheet's headline, three standout lines, the tree zoomed out, one cut each. **Payoff:** the
  build's one-click kill. **Loop:** the doll.
- **Title:** Rate my build out of 10 · **Comment:** "Out of 10?"

#### 90. Horde · 6
Tile modifiers: Horde · Challenge · ~15 s · New
- **Cards:** [0–1s] "more monsters, same clock. more loot" → [build-up] "that's... a lot" → [payoff] "+{n} monsters, x{x} pay. crowds are loot" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "they brought friends" · "a crowd is just loot standing close"
- **Shows:** the tile panel's "Horde: {n} more enemies", then a screen packed with monsters on the same clock.
  **Payoff:** the last one down and the tile's bigger pay. **Loop:** the panel.
- **Title:** More monsters, same time limit · **Comment:** "Would you take this tile?"

#### 91. The world has an edge · 6
The chart's edges, the barren land past them · Question · ~12 s · New
- **Cards:** [0–1s] "i walked until the world ran out" → [reveal] *no text* → [payoff] "depth {n}. the edge. just dirt. rude" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "what's past the edge of the map" · "i went as far as you can go"
- **Shows:** the camera following a path toward the top of the chart until the land turns barren and the paths
  stop. **Payoff:** the hero standing at the edge. **Loop:** the camera rising.
- **Title:** I found the edge of the world · **Comment:** "What should be past it?"

#### 92. She found him · 6
The fortuneteller's Hunt (the mark follows a fleeing boss) · Question · ~18 s · New
- **Cards:** [0–1s] "a boss ran off with my loot" → [build-up] "the fortune teller marked him" → [reveal] *no text* → [payoff] "{unique}. you can't hide from her" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "where did he go" · "you can run, boss"
- **Shows:** Hunt cast, a badge pinned at the screen's edge, the map panning to it in the fog. He runs and the mark
  follows. **Payoff:** the mark on his lair and the last life falling. **Loop:** the badge appearing.
- **Title:** I paid a fortune teller to find a boss · **Comment:** "Worth the gold?"

#### 93. Every skull, +10% · 6
Skulls from the depths · Question · ~18 s · New
- **Cards:** [0–1s] "the cave pays in skulls" → [build-up] "1, 3, 6, 10... counting is hard" → [payoff] "{n} skulls: +{x}% damage. spicy gold" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "i collect skulls now" · "deeper cave, more skulls"
- **Shows:** depth 1 pays 1 skull, depth 2 two more, depth 3 three more, the pile growing 1, 3, 6, 10, the damage
  climbing. **Payoff:** "{n} skulls. +{n×10}% damage." (They add, per `Curses.SKULL_DAMAGE`.) **Loop:** the counter.
- **Title:** Every skull is +10% damage · **Comment:** "Spend them on curses, or keep them?"

#### 94. My second kobold · 6
The heirloom doll · End · ~15 s · New
- **Cards:** [0–1s] "my old worlds left me gear" → [build-up] "one heirloom per world i threw away" → [payoff] "{n} heirlooms, +{dps} a second. thanks, old me" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the old me is still helping" · "two of me, both greedy"
- **Shows:** the heirloom doll beside the hero's, filled over several worlds, one heirloom per cut. **Payoff:** both
  dolls full and the headline. **Loop:** the empty heirloom doll.
- **Title:** My old worlds still fight for me · **Comment:** "What would you pass down?"

#### 95. The town wants rats · 6
A bounty card · Challenge · ~15 s · New
- **Cards:** [0–1s] "the town wants {n} rats dead. easy" → [build-up] "so many rats" → [payoff] "{gold} gold and a {item}. for rats" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "rats. i can do rats" · "pest control, kobold style"
- **Shows:** the card: a portrait and "{n}". A montage of rat kills, the counter ticking. **Payoff:** Claim and the
  reward. **Loop:** the card.
- **Title:** The town paid me to kill {n} rats · **Comment:** "Weirdest quest you've done?"
- **Check:** use whichever monster a real board posts.

#### 96. Can you beat #1? · 6
Leaderboards: Gollux, Icebreaker, Pathfinder · Challenge · ~15 s · New
- **Cards:** [0–1s] "i'm on a leaderboard. somewhere" → [build-up] "climbing. slowly" → [reveal] *no text* → [payoff] "#{rank} on {board}. coming for #1" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "somebody's on top. not for long" · "climbing the board"
- **Shows:** the podium, the three boards flipping, our own row lit and climbing. **Payoff:** our row at {rank}.
  **Loop:** the podium.
- **Title:** Can you beat #1? · **Comment:** "What's your depth?"
- **Check:** real board data only. Blur names unless their owners agreed.

#### 97. Three builds, one button · 6
Loadouts · Mid-action · ~15 s · New
- **Cards:** [0–1s] "three builds. can't pick one" → [build-up] "clicks. swords. gold. why choose" → [payoff] "swapped mid-fight: {a} to {b} a second. indecision wins" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "one button, three of me" · "can't decide, won't decide"
- **Shows:** 1 a click build, 2 a swing build, 3 a gold build, the panel's numbers flashing with each press.
  **Payoff:** a swap mid-fight finishes the boss. **Loop:** pressing 1.
- **Title:** Three builds on one button · **Comment:** "Which build do you main?"

#### 98. Harder on purpose · 6
Runes (Depth stacks, Ascent), tile modifiers · Question · ~20 s · New
- **Cards:** [0–1s] "too easy. making it worse" → [build-up] "the monsters look upset" → [reveal] *no text* → [payoff] "ascended {item} +{n}. hard mode pays" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "easy is boring" · "turning the difficulty up myself"
- **Shows:** three Runes of Depth on one stop, the level stamping "+1. +1. +1.", then the Rune of Ascent, and a farm
  run. **Payoff:** an ascended item drops. **Loop:** "+1".
- **Title:** I made this level harder on purpose · **Comment:** "Why would anyone do this?"

#### 99. PC to phone · 6
Cloud saves, playing on a phone · Mid-action · ~15 s · New
- **Cards:** [0–1s] "had to leave mid-fight" → [build-up] "same bag. same sword. now in my pocket" → [payoff] "level {n}. one save, pc and phone. the hunt never stops" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "the hunt goes where i go" · "no pausing the loot"
- **Shows:** a fight on a PC, the window closing, a phone opening the game on the same hero, the same bag, the fight
  carried on with taps. **Payoff:** the kill on the phone. **Loop:** the PC.
- **Title:** Same save on PC and phone · **Comment:** "Phone or PC?"

#### 100. Pick your weapon · 6
Sword, dagger (crits), mace (bleed), greatsword (big hits) · Challenge · ~20 s · New
- **Cards:** [0–1s] "four weapons. i want all of them" → [build-up] "crits. bleed. big hits. and... nice" → [payoff] "fastest: {weapon}, {t}s. sorry, others" → [end] logo, play.koboldclicker.online, Google Play badge
- **Other hooks:** "pick one. i can't" · "every weapon is my favourite"
- **Shows:** about 4 s each on the same monster under one word (the guide's "Known for"): balance / crits / bleed /
  big hits. All four common, same item level. **Payoff:** the four kill times, the fastest stamped. **Loop:** the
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
