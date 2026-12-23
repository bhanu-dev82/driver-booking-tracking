-- At most one live code per driver. Requesting a new one replaces it.
CREATE TABLE otp_codes (
  driver_id  INTEGER PRIMARY KEY REFERENCES drivers (id),
  code_hash  TEXT    NOT NULL,
  attempts   INTEGER NOT NULL DEFAULT 0,
  sent_at    INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);

CREATE TABLE driver_sessions (
  token_hash TEXT    PRIMARY KEY,
  driver_id  INTEGER NOT NULL REFERENCES drivers (id),
  expires_at INTEGER NOT NULL
);

CREATE INDEX idx_sessions_driver ON driver_sessions (driver_id);
