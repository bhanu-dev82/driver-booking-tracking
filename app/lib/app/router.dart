import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/booking/ui/booking_confirmed_screen.dart';
import '../features/booking/ui/booking_screen.dart';
import '../features/driver_auth/ui/driver_gate.dart';
import '../features/driver_trips/ui/trip_screen.dart';
import '../features/driver_trips/ui/trips_screen.dart';
import '../features/home/start_screen.dart';
import '../features/tracking/data/tracked_booking.dart';
import '../features/tracking/ui/enter_token_screen.dart';
import '../features/tracking/ui/tracking_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const StartScreen()),
      GoRoute(path: '/book', builder: (_, _) => const BookingScreen()),
      GoRoute(
        path: '/book/confirmed',
        // The booking is passed in memory, so it is missing if Android restarted the app.
        redirect: (_, state) => state.extra is TrackedBooking ? null : '/',
        builder: (_, state) =>
            BookingConfirmedScreen(booking: state.extra! as TrackedBooking),
      ),
      GoRoute(path: '/track', builder: (_, _) => const EnterTokenScreen()),
      GoRoute(
        path: '/track/:token',
        builder: (_, state) =>
            TrackingScreen(token: state.pathParameters['token']!),
      ),
      // Every driver screen sits behind the gate, which shows sign-in when needed.
      ShellRoute(
        builder: (_, _, child) => DriverGate(child: child),
        routes: [
          GoRoute(path: '/driver', builder: (_, _) => const TripsScreen()),
          GoRoute(
            path: '/driver/trips/:id',
            builder: (_, state) =>
                TripScreen(tripId: int.parse(state.pathParameters['id']!)),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
