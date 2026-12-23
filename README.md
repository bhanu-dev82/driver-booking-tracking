# Driver Booking & Live Tracking

A small full-stack driver booking app. A guest books a driver from the Flutter app, the backend assigns an available driver, the driver signs in with an OTP, updates the trip status and shares live location, and the guest follows the driver on a map. The backend is Node.js + Express + SQLite, the app is Flutter with Riverpod, and all data lives in the backend database.

The Android APK (`driver-booking.apk`) and a 2:39 demo video (`demo-video.mp4`) are on the [v1.0.0 release](https://github.com/bhanu-dev82/driver-booking-tracking/releases/tag/v1.0.0).

## Backend

With Docker (runs the migrations and seeds the drivers on start):

```bash
docker compose up --build
```

Without Docker (Node.js 22+):

```bash
cd backend
npm install
npm run migrate   # creates backend/data/app.db and applies migrations
npm run seed      # adds the 3 demo drivers
npm run dev       # http://localhost:3000
```

To start over, delete `backend/data/app.db` and run migrate and seed again.

## Flutter app

Install `driver-booking.apk` from the release, or run it from source:

```bash
cd app
flutter pub get
flutter run
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

The app talks to `http://10.0.2.2:3000` by default, which works on the Android emulator. On a real phone, tap the server address on the start screen and enter `http://<your computer's Wi-Fi IP>:3000`.

## Demo drivers

| Driver | Phone |
| --- | --- |
| Asha Verma | `9000000001` |
| Ravi Kumar | `9000000002` |
| Imran Shaikh | `9000000003` |

The OTP is printed in the backend terminal (or `docker compose logs backend`) like this:

```
[OTP] +919000000001 -> 804957
```

## API

Driver endpoints marked 🔒 need `Authorization: Bearer <token>`.

| Method and path | What it does |
| --- | --- |
| `POST /bookings` | Create a booking; returns reference, tracking token and assigned driver |
| `GET /track/:token` | Status, driver, last location and status history |
| `POST /driver/otp/request` | Generate an OTP and print it in the server log |
| `POST /driver/otp/verify` | Verify the OTP; returns a session token |
| `GET /driver/trips` 🔒 | The signed-in driver's trips |
| `POST /driver/trips/:id/status` 🔒 | Move the trip to the next status |
| `POST /driver/trips/:id/location` 🔒 | Save the driver's current position |
| `POST /driver/sign-out` 🔒 | End the session |
| `GET /health` | Health check |

Statuses: `requested` → `driver_assigned` → `on_the_way` → `arrived` → `trip_started` → `completed`.

## Tests

```bash
cd backend && npm test
cd app && flutter test
```

`./scripts/check.sh` runs lint, type checks and tests for both.

## Done / Not done

- Done: the guest booking and live tracking flow, backend driver assignment, driver OTP sign-in, My Trips, status updates, live location sharing and Google Maps navigation.
- Done: SQLite migrations, seed script with 3 drivers, backend and Flutter tests, Docker Compose setup.
- Not done: organizer view, SOS button, offline location queue, WebSocket/SSE updates and a hosted backend (all optional extras).
