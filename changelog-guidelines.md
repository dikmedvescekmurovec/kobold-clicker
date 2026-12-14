# Writing the changelog

`CHANGELOG.md` is read by players, in the web build's "What's new" panel. Write each line as a friend telling them what
is different since they last played. Modelled on the notes of Stardew Valley, Balatro and Nomad Idle (2026-12-14).

## Gather
1. List every commit since the one that added the newest version heading, and what `git status` shows uncommitted.
   Read the diffs: a subject line leaves things out.
2. Keep what most players can notice. Refactors, tests, docs and tools stay out, and so does a fix for a narrow case
   few would have met (the user's, 2026-12-14: one for closing the Android app during a farm run was cut).
3. Check each claim against the code: who gets it (web, Android, past which wall), and what it did before.
4. Done when every commit is either in the entry or left out by step 2.

## Write
- **Show the change.** "now", "no longer", "can now" or "Fixed", so the line says both that it is new and what it is.
- **Start from what the player does or feels,** then where to find it.
- **Say losses outright.** A removal, nerf or new limit says what is gone, with the real reason in a few words. With no
  reason on record, state the change and ask the user for one.
- **Numbers are for the game's own values:** "now 33%, was 25%". Say a speed-up in words, "significantly faster"
  (the user's, 2026-12-14: "up to 6x faster" was cut).
- **Use the words on the game's own buttons and pages,** the name in bold: **Auto-fill**, **Claim**.
- **One change a bullet,** one or two short sentences. Merge small changes to the same thing, and drop the trivial.
- **Name the effect on the game, not the part behind it:** "was slowing the game down", not "the bag".
- **Plain spoken verbs.** Read it aloud: if nobody would say it to a friend, rewrite it.

## Order
- The change most players will feel goes first, whatever it is. Within a section, the same.
- Two to five sections of two bullets or more; a lone bullet joins its nearest section.
- A heading names a part of the game ("Skill tree") or what the player gets ("Less waiting").

## Before and after
| Before | After | Why |
|---|---|---|
| Deep trees keep more room for their text. | Text in deep skill trees is no longer squashed. | Says what was wrong |
| A button at the tree's top right switches the Auto-fill off and on. | You can now turn **Auto-fill** off and save your points. The switch is at the top right of the tree. | What it is for, then where |
| The green arrow on better gear shows only until your first ice wall falls. | The green upgrade arrows now disappear after your first ice wall. Checking every item was slowing the game down. | Says the loss, and why |
| Fights and the bag no longer slow down when you carry a lot of items. | Big bags open up significantly faster, and fights no longer stutter when you carry a lot of loot. | Says what each one felt like |
| Improved UX for the skill tree | (name the two or three things that got better) | Tells the player nothing |

## Format
- `## vX.Y.Z (YYYY-MM-DD)`, then `### ` sections. The landing page, the settings and the Android build take their
  version from the first heading.
- Only `- ` bullets and two-cell table rows are shown: a paragraph, or a bullet's second line, is dropped. Keep each
  bullet on one line. `**bold**` works, and a key in backticks is drawn as its picture.
- A player sees each version once, so a line added to a released version reaches nobody who has seen it. Give it to the
  next version.
- Then run `python tests/run_all.py inventory_orbs`, the suite that reads the file.
