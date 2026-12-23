import 'package:driver_booking/core/api/api_exception.dart';
import 'package:driver_booking/core/models/trip_status.dart';
import 'package:driver_booking/features/tracking/data/tracking_repository.dart';
import 'package:driver_booking/features/tracking/state/tracking_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../fixtures.dart';

class _MockRepository extends Mock implements TrackingRepository {}

void main() {
  late _MockRepository repository;
  final provider = trackingControllerProvider('token');

  setUp(() => repository = _MockRepository());

  ProviderContainer open() {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [trackingRepositoryProvider.overrideWithValue(repository)],
    );
    container.listen(provider, (_, _) {});
    return container;
  }

  testWidgets('keeps the last data when a poll fails, then recovers', (
    tester,
  ) async {
    final replies = [
      () async => trackedBooking(TripStatus.onTheWay),
      () async => throw const ApiException('offline'),
      () async => trackedBooking(TripStatus.arrived),
    ];
    when(() => repository.fetch('token'))
        .thenAnswer((_) => replies.removeAt(0)());

    final container = open();
    await tester.pump();
    expect(container.read(provider).requireValue.connectionLost, isFalse);

    await tester.pump(TrackingController.pollInterval);
    final offline = container.read(provider).requireValue;
    expect(offline.connectionLost, isTrue);
    expect(offline.booking.status, TripStatus.onTheWay);

    await tester.pump(TrackingController.pollInterval);
    final recovered = container.read(provider).requireValue;
    expect(recovered.connectionLost, isFalse);
    expect(recovered.booking.status, TripStatus.arrived);
    container.dispose();
  });

  testWidgets('stops polling once the trip is completed', (tester) async {
    when(() => repository.fetch('token'))
        .thenAnswer((_) async => trackedBooking(TripStatus.completed));

    final container = open();
    await tester.pump();
    await tester.pump(TrackingController.pollInterval * 3);

    verify(() => repository.fetch('token')).called(1);
    container.dispose();
  });
}
