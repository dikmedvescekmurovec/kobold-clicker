-- What players send from the game's feedback popup (the user's, 2026-12-17): `topics`, a JSON object of the topics
-- tapped (the game's `FeedbackPrompt.TOPICS`), each to the detail typed under it ("" for none), and `text`, the line
-- at the foot. A row is an answer to "Are you enjoying the game?" instead when `enjoying` is set ('yes' or 'better',
-- recorded as it is pressed). `player_id` is the account when the player is signed in; `device` is the game's random
-- id for the device (as in `history`), sent only while sharing play statistics is on; `live` is the build, the
-- platform and, with sharing on, the game's own numbers.
CREATE TABLE feedback (
  id        INTEGER PRIMARY KEY,
  sent_at   INTEGER NOT NULL,
  player_id INTEGER,
  device    TEXT,
  enjoying  TEXT,
  topics    TEXT    NOT NULL,
  text      TEXT    NOT NULL,
  live      TEXT    NOT NULL
);
