import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/server_address.dart';
import '../../../core/models/place.dart';
import '../../tracking/data/tracked_booking.dart';

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepository(ref.watch(guestApiProvider)),
);

class NewBooking {
  const NewBooking({
    required this.guestName,
    required this.guestPhone,
    required this.pickup,
    required this.drop,
    required this.pickupAt,
  });

  final String guestName;
  final String guestPhone;
  final Place pickup;
  final Place drop;
  final DateTime pickupAt;

  Json toJson() => {
    'guestName': guestName,
    'guestPhone': guestPhone,
    'pickup': pickup.toJson(),
    'drop': drop.toJson(),
    'pickupAt': pickupAt.toUtc().toIso8601String(),
  };
}

class BookingRepository {
  const BookingRepository(this._api);

  final ApiClient _api;

  Future<TrackedBooking> create(NewBooking booking) =>
      _api.post('/bookings', booking.toJson(), TrackedBooking.fromJson);
}
