import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      // Errors are shown with a "Try again" button instead of retried silently.
      retry: (_, _) => null,
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: const DriverBookingApp(),
    ),
  );
}
