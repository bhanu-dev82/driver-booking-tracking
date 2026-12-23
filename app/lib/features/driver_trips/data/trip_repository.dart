import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/trip_status.dart';
import '../../driver_auth/state/session_controller.dart';
import 'trip.dart';

final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => TripRepository(ref.watch(driverApiProvider)),
);

class TripRepository {
  const TripRepository(this._api);

  final ApiClient _api;

  Future<List<Trip>> list() => _api.get(
    '/driver/trips',
    (json) => [
      for (final trip in (json['trips'] as List).cast<Json>())
        Trip.fromJson(trip),
    ],
  );

  Future<Trip> changeStatus(int tripId, TripStatus status) => _api.post(
    '/driver/trips/$tripId/status',
    {'status': status.wireName},
    Trip.fromJson,
  );

  Future<void> sendLocation(int tripId, LatLng position) => _api.post(
    '/driver/trips/$tripId/location',
    {'latitude': position.latitude, 'longitude': position.longitude},
    (_) {},
  );
}
