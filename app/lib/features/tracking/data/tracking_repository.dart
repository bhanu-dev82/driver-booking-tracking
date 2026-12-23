import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/preferences.dart';
import '../../../core/config/server_address.dart';
import 'tracked_booking.dart';

final trackingRepositoryProvider = Provider<TrackingRepository>(
  (ref) => TrackingRepository(ref.watch(guestApiProvider)),
);

class TrackingRepository {
  const TrackingRepository(this._api);

  final ApiClient _api;

  Future<TrackedBooking> fetch(String token) =>
      _api.get('/track/${Uri.encodeComponent(token)}', TrackedBooking.fromJson);
}

const _lastTokenKey = 'last_tracking_token';

/// Remembers the latest token on this phone, so a guest who closes the app can return.
final lastTrackingTokenProvider = NotifierProvider<LastTrackingToken, String?>(
  LastTrackingToken.new,
);

class LastTrackingToken extends Notifier<String?> {
  @override
  String? build() => ref.watch(preferencesProvider).getString(_lastTokenKey);

  void save(String token) {
    ref.read(preferencesProvider).setString(_lastTokenKey, token);
    state = token;
  }
}
