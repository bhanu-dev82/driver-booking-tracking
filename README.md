# Driver Booking & Live Tracking

A guest books a driver, the driver runs the trip while sharing live location, and the guest follows the driver on a map.

| Folder | What it is |
| --- | --- |
| `backend/` | REST API: Node.js 22, TypeScript, Express, SQLite |
| `app/` | One Flutter Android app for guests and drivers: Riverpod, go_router, dio, flutter_map |

All data comes from the backend and its database. There is no mock data in the app.

The [v1.0.0 release](https://github.com/bhanu-dev82/flutter_assignment/releases/tag/v1.0.0) has the Android APK and a demo video with guest and driver side by side.

## 1. Run the backend

You need [Node.js 22](https://nodejs.org) or newer. SQLite is built in, so there is no database server to install.

```bash
cd backend
npm install
npm run seed   # creates the database, applies the migrations, adds 3 drivers
npm run dev    # http://localhost:3000
```

Or with Docker, which seeds the drivers by itself:

```bash
docker compose up --build
```

The database is the file `backend/data/app.db`. Delete it and seed again to start fresh. Settings are optional and listed in `backend/.env.example`.

## 2. Run the app

**Ready-made APK:** download `driver-booking.apk` from the repository's Releases page and install it.

**From source**, with Flutter 3.50 or newer:

```bash
cd app
flutter pub get
flutter run                  # on a connected device or emulator
flutter build apk --release  # build/app/outputs/flutter-apk/app-release.apk
```

**Connect it to your backend.** The start screen shows the server address. Tap it to change it.

| Where the app runs | Server address |
| --- | --- |
| Android emulator on the same computer | `http://10.0.2.2:3000` (the default) |
| Real phone on the same Wi-Fi | `http://<your computer's IP>:3000` |

## 3. Demo drivers and the OTP

| Driver | Phone | Vehicle |
| --- | --- | --- |
| Asha Verma | `9000000001` | MH 12 AB 1234 |
| Ravi Kumar | `9000000002` | MH 14 CD 5678 |
| Imran Shaikh | `9000000003` | MH 01 EF 9012 |

The code is printed in the backend's terminal, or in `docker compose logs backend`:

```
[OTP] +919000000001 -> 804957
```

## 4. Try the full flow

Two emulators or phones are ideal. One also works, because tracking can be reopened from the start screen.

1. **Guest:** "I'm a guest" → fill in the form → "Book driver". Note which driver was assigned.
2. **Guest:** tap "Track live".
3. **Driver:** "I'm a driver" → sign in with the assigned driver's phone number and the code from the terminal.
4. **Driver:** open the trip → "Start" → allow location. The green "Sharing location" banner appears.
5. **Guest:** the car appears on the map and moves with each update.
6. **Driver:** "Arrived at pickup" → "Start trip" → "Complete". Sharing stops and the guest sees "Completed".

To move the driver on an emulator, open Extended controls (⋮) → Location → Routes and play a route.

## Tests

```bash
./scripts/check.sh   # lint, type checks and all tests for both projects, in parallel
```

Or one at a time: `npm test` in `backend/`, `flutter test` in `app/`.

- **Backend:** real HTTP requests against an in-memory database. Covers booking, assignment, OTP rules, status order, location rules and keeping drivers out of each other's trips.
- **App:** status steps, location sharing starting and stopping, denied permission, lost connection, API errors and form validation.

## API

JSON in and out. Driver endpoints marked 🔒 need `Authorization: Bearer <token>`.

| Method and path | Body | Result |
| --- | --- | --- |
| `POST /bookings` | `guestName`, `guestPhone`, `pickup`, `drop`, `pickupAt` | `201` with reference, tracking token, status and driver |
| `GET /track/:token` | | Status, driver, last location, status history |
| `POST /driver/otp/request` | `phone` | Prints a code in the server log |
| `POST /driver/otp/verify` | `phone`, `code` | Session token and driver details |
| `GET /driver/trips` 🔒 | | The driver's own trips |
| `POST /driver/trips/:id/status` 🔒 | `status` | The updated trip |
| `POST /driver/trips/:id/location` 🔒 | `latitude`, `longitude` | `201` with the saved point |
| `POST /driver/sign-out` 🔒 | | `204` |
| `GET /health` | | `{"status":"ok"}` |

`pickup` and `drop` are `{ "latitude", "longitude", "label" }`. `pickupAt` is an ISO 8601 time with a time zone.

Statuses, in order: `requested` → `driver_assigned` → `on_the_way` → `arrived` → `trip_started` → `completed`.

Errors always look like this. `fields` is only there for invalid input.

```json
{ "error": { "code": "validation_failed", "message": "…", "fields": [{ "field": "guestPhone", "message": "…" }] } }
```

## Data model

SQL files in `backend/migrations/` run once each, in order.

| Table | Purpose |
| --- | --- |
| `drivers` | Name, phone, vehicle number, availability |
| `bookings` | Guest, pickup and drop with coordinates, time, status, driver, reference, tracking token |
| `booking_status_history` | One row per status change |
| `location_points` | Every position a driver sent |
| `otp_codes`, `driver_sessions` | Sign-in codes and sessions, stored only as hashes |

## Design choices

- **Assignment** happens in the same transaction as the booking, so two guests can never get the same driver. If everyone is busy the booking stays *Requested* and goes to the next driver who completes a trip.
- **Status order** is enforced by the backend. Repeating the current status is accepted, so a retry after a lost reply is harmless.
- **Location** is accepted by the backend only between Start and Complete. The app uses an Android foreground service, so sharing continues while the driver is in Google Maps.
- **Codes** expire after 5 minutes, work once and allow 5 attempts. A new one can be requested every 30 seconds.
- **The tracking token** is 192 random bits. Anyone who has it can follow that trip, and nothing else.

## What is done and not done

**Done:** everything in sections 3 to 5 of the assignment, plus Docker Compose from the optional extras.

**Not done:** organizer view, SOS button, offline location queue, WebSocket or SSE updates, hosted backend.

**Known limits**

- A driver holds one open booking at a time, even if the pickup is days away. Real scheduling would compare time slots.
- Positions that cannot be sent are dropped, not queued. The next one goes out about 10 seconds later.
- On Android 13 and newer the "Sharing your location" notification stays hidden unless notifications are allowed in the phone's settings. Sharing works either way, and the banner in the app is always shown.
- The API uses plain HTTP for local testing. A public deployment needs HTTPS.
- The APK is signed with a debug key, so it is meant for testing and not for the Play Store.
- Map tiles and address search use the free OpenStreetMap services and need internet access.
