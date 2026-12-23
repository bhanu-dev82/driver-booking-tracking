import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/driver_trips/state/location_sharing_controller.dart';
import 'router.dart';
import 'theme.dart';

class DriverBookingApp extends ConsumerWidget {
  const DriverBookingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept alive by the whole app, so sharing goes on whichever screen is open and
    // picks up again if the app restarts during a trip.
    ref.listen(locationSharingProvider, (_, _) {});

    return MaterialApp.router(
      title: 'Driver Booking',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
