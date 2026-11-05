-- The beta tester badge (the user's, 2026-11-05), in return for the helmets and the body armour a player's save
-- lost as they left the game. Every account signed in as this runs has it; one made afterwards never does, so
-- the deploy that takes this migration is what decides who it went to.
ALTER TABLE players ADD COLUMN beta INTEGER NOT NULL DEFAULT 0;
UPDATE players SET beta = 1 WHERE linked = 1;
