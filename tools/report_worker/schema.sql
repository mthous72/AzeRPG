CREATE TABLE IF NOT EXISTS reports (
  id TEXT PRIMARY KEY,
  received TEXT NOT NULL,
  reported TEXT NOT NULL,
  reason TEXT NOT NULL,
  note TEXT NOT NULL DEFAULT '',
  reply TEXT,
  app TEXT NOT NULL DEFAULT '',
  platform TEXT NOT NULL DEFAULT '',
  provider TEXT NOT NULL DEFAULT '',
  model TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS reports_received ON reports (received);

-- How many reports each sender sent today, by a hash of their address. The
-- row '*' counts everyone's. Deleted the next day.
CREATE TABLE IF NOT EXISTS senders (
  day TEXT NOT NULL,
  sender TEXT NOT NULL,
  count INTEGER NOT NULL,
  PRIMARY KEY (day, sender)
);

-- Random, made here, so the hashes cannot be worked back to an address
-- without this database.
CREATE TABLE IF NOT EXISTS salt (value TEXT NOT NULL);
INSERT INTO salt (value) SELECT hex(randomblob(32)) WHERE NOT EXISTS (SELECT 1 FROM salt);
