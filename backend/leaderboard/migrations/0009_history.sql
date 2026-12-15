-- Balancing data for the beta (the user's, 2026-12-15): a row for every upload, never pruned as `saves` is, and one
-- for every report of a player who is not signed in (`POST /stats`), whose `player_id` is NULL.
-- `device` is the game's random id for the device it came from (none from a build before it, or a player who
-- turned sharing off), which joins a device's play before signing in to the account after.
-- `stats` is the save's progress numbers (the Worker's `statsOf`) and the game's own (`live`). `data` is the whole
-- save, as `saves.data`, kept only for an account, when its last kept one is an hour of play old, or since it a wall
-- fell or a transcension came.
CREATE TABLE history (
  id          INTEGER PRIMARY KEY,
  player_id   INTEGER,
  device      TEXT,
  uploaded_at INTEGER NOT NULL,
  stats       TEXT    NOT NULL,
  data        BLOB
);
CREATE INDEX history_player ON history (player_id, id);
CREATE INDEX history_device ON history (device, uploaded_at);
