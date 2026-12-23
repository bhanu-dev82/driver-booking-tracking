import 'dart:async';

import 'package:driver_booking/core/api/api_exception.dart';
import 'package:driver_booking/core/location/location_service.dart';
import 'package:driver_booking/core/models/trip_status.dart';
import 'package:driver_booking/features/driver_auth/data/driver_session.dart';
import 'package:driver_booking/features/driver_auth/state/session_controller.dart';
import 'package:driver_booking/features/driver_trips/data/trip.dart';
import 'package:driver_booking/features/driver_trips/data/trip_repository.dart';
import 'package:driver_booking/features/driver_trips/state/location_sharing_controller.dart';
import 'package:driver_booking/features/driver_trips/state/trips_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';

import '../../fixtures.dart';

class _MockTrips extends Mock implements TripRepository {}

class _MockLocation extends Mock implements LocationService {}

const _here = LatLng(18.53, 73.88);

void main() {
  late _MockTrips trips;
  late _MockLocation location;
  late StreamController<LatLng> gps;
  late ProviderContainer container;

  setUp(() {
    trips = _MockTrips();
    location = _MockLocation();
    gps = StreamController<LatLng>.broadcast();
    when(location.tripPositions).thenAnswer((_) => gps.stream);
    when(location.requestAccess)
        .thenAnswer((_) async => LocationAccess.granted);
    when(() => trips.sendLocation(1, _here)).thenAnswer((_) async {});
  });

  /// Signs in a driver whose only trip has [status], and lets everything settle.
  Future<void> open(WidgetTester tester, TripStatus status) async {
    when(trips.list).thenAnswer((_) async => [trip(status)]);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        tripRepositoryProvider.overrideWithValue(trips),
        locationServiceProvider.overrideWithValue(location),
        sessionControllerProvider.overrideWithBuild(
          (_, _) => const DriverSession(
            token: 't',
            name: 'Asha',
            vehicleNumber: 'MH 12',
          ),
        ),
      ],
    );
    container.listen(locationSharingProvider, (_, _) {});
    await tester.pump();
    await tester.pump();
  }

  Future<void> advance(WidgetTester tester, TripAction action) async {
    when(() => trips.changeStatus(1, action.leadsTo))
        .thenAnswer((_) async => trip(action.leadsTo));
    when(trips.list).thenAnswer((_) async => [trip(action.leadsTo)]);
    final current = container.read(tripsControllerProvider).requireValue.single;
    await container
        .read(tripsControllerProvider.notifier)
        .advance(current, action);
    await tester.pump();
    await tester.pump();
  }

  SharingState sharing() => container.read(locationSharingProvider);

  testWidgets('shares from Start until Complete, and not outside it', (
    tester,
  ) async {
    await open(tester, TripStatus.driverAssigned);
    expect(sharing(), isA<SharingOff>());
    expect(gps.hasListener, isFalse);

    await advance(tester, TripAction.start);
    expect(sharing(), isA<SharingOn>());
    gps.add(_here);
    await tester.pump();
    verify(() => trips.sendLocation(1, _here)).called(1);
    expect((sharing() as SharingOn).lastSentAt, isNotNull);

    await advance(tester, TripAction.arrive);
    await advance(tester, TripAction.startTrip);
    expect(gps.hasListener, isTrue);

    await advance(tester, TripAction.complete);
    expect(sharing(), isA<SharingOff>());
    expect(gps.hasListener, isFalse);
    container.dispose();
  });

  testWidgets('resumes by itself when the app opens during a trip', (
    tester,
  ) async {
    await open(tester, TripStatus.tripStarted);
    expect(sharing(), isA<SharingOn>());
    container.dispose();
  });

  testWidgets(
    'warns when permission is denied, and shares once it is allowed',
    (tester) async {
      when(location.requestAccess)
          .thenAnswer((_) async => LocationAccess.denied);
      await open(tester, TripStatus.onTheWay);
      expect((sharing() as SharingBlocked).reason, LocationAccess.denied);
      expect(gps.hasListener, isFalse);

      when(location.requestAccess)
          .thenAnswer((_) async => LocationAccess.granted);
      await container.read(locationSharingProvider.notifier).askAgain();
      expect(sharing(), isA<SharingOn>());
      container.dispose();
    },
  );

  testWidgets('keeps going after a failed send', (tester) async {
    await open(tester, TripStatus.onTheWay);
    when(() => trips.sendLocation(1, _here))
        .thenThrow(const ApiException('offline'));
    gps.add(_here);
    await tester.pump();
    expect((sharing() as SharingOn).sendFailed, isTrue);

    when(() => trips.sendLocation(1, _here)).thenAnswer((_) async {});
    gps.add(_here);
    await tester.pump();
    expect((sharing() as SharingOn).sendFailed, isFalse);
    container.dispose();
  });
}
