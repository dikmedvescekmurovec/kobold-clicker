-- The deepest board in node levels (save version 38, 2026-11-08): a node's level is now its chart column,
-- where it was the banded 1 + column / 4. Each score held is turned into its band's first column, as the
-- Worker turns an older save's (`deepestOf`). Run once, with the Worker that reads version 38.
UPDATE players SET deepest = MAX(1, (deepest - 1) * 4) WHERE deepest > 0;
