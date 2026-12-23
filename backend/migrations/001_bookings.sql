CREATE TABLE drivers (
  id             INTEGER PRIMARY KEY,
  name           TEXT    NOT NULL,
  phone          TEXT    NOT NULL UNIQUE,
  vehicle_number TEXT    NOT NULL,
  is_available   INTEGER NOT NULL DEFAULT 1 CHECK (is_available IN (0, 1))
);

CREATE TABLE bookings (
  id             INTEGER PRIMARY KEY,
  reference      TEXT NOT NULL UNIQUE,
  tracking_token TEXT NOT NULL UNIQUE,
  guest_name     TEXT NOT NULL,
  guest_phone    TEXT NOT NULL,
  pickup_lat     REAL NOT NULL,
  pickup_lng     REAL NOT NULL,
  pickup_label   TEXT NOT NULL,
  drop_lat       REAL NOT NULL,
  drop_lng       REAL NOT NULL,
  drop_label     TEXT NOT NULL,
  pickup_at      TEXT NOT NULL,
  status         TEXT NOT NULL CHECK (status IN (
                   'requested', 'driver_assigned', 'on_the_way',
                   'arrived', 'trip_started', 'completed')),
  driver_id      INTEGER REFERENCES drivers (id),
  created_at     TEXT NOT NULL,
  -- Only a booking that is still waiting may be without a driver.
  CHECK ((status = 'requested') = (driver_id IS NULL))
);

CREATE INDEX idx_bookings_driver ON bookings (driver_id, status);
CREATE INDEX idx_bookings_status ON bookings (status, id);

-- One row per status change, so the full trip timeline is kept.
CREATE TABLE booking_status_history (
  id         INTEGER PRIMARY KEY,
  booking_id INTEGER NOT NULL REFERENCES bookings (id),
  status     TEXT    NOT NULL,
  changed_at TEXT    NOT NULL
);

CREATE INDEX idx_history_booking ON booking_status_history (booking_id, id);

CREATE TABLE location_points (
  id          INTEGER PRIMARY KEY,
  booking_id  INTEGER NOT NULL REFERENCES bookings (id),
  driver_id   INTEGER NOT NULL REFERENCES drivers (id),
  latitude    REAL    NOT NULL,
  longitude   REAL    NOT NULL,
  recorded_at TEXT    NOT NULL
);

CREATE INDEX idx_location_booking ON location_points (booking_id, id);
