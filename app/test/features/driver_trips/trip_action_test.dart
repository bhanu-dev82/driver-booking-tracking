import 'package:driver_booking/core/models/trip_status.dart';
import 'package:driver_booking/features/driver_trips/data/trip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures.dart';

void main() {
  test('the buttons lead through every status, one step at a time', () {
    final visited = [TripStatus.driverAssigned];
    for (final action in TripAction.values) {
      expect(TripAction.after(visited.last), action);
      visited.add(action.leadsTo);
    }
    expect(visited, TripStatus.values.skip(1));
  });

  test('a waiting or finished trip has no button', () {
    expect(TripAction.after(TripStatus.requested), isNull);
    expect(TripAction.after(TripStatus.completed), isNull);
  });

  test('navigation leads to the pickup first, then to the drop', () {
    expect(trip(TripStatus.driverAssigned).nextStop.label, 'Station');
    expect(trip(TripStatus.onTheWay).nextStop.label, 'Station');
    expect(trip(TripStatus.arrived).nextStop.label, 'Airport');
    expect(trip(TripStatus.tripStarted).nextStop.label, 'Airport');
  });
}
