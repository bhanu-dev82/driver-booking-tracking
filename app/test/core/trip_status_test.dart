import 'package:driver_booking/core/models/trip_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads every status name the backend uses', () {
    for (final status in TripStatus.values) {
      expect(TripStatus.fromWire(status.wireName), status);
    }
    expect(() => TripStatus.fromWire('teleported'), throwsFormatException);
  });

  test('location is shared only from Start until Complete', () {
    expect(TripStatus.values.where((status) => status.isActive), [
      TripStatus.onTheWay,
      TripStatus.arrived,
      TripStatus.tripStarted,
    ]);
  });
}
