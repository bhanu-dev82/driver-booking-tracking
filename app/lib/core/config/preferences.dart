import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded in `main` before the first frame, so the rest of the app can read it directly.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main'),
);
