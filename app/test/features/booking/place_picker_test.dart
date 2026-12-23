import 'dart:async';

import 'package:driver_booking/core/location/location_service.dart';
import 'package:driver_booking/core/models/place.dart';
import 'package:driver_booking/features/booking/data/place_search_repository.dart';
import 'package:driver_booking/features/booking/ui/place_picker_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocation extends Mock implements LocationService {}

class _MockSearch extends Mock implements PlaceSearchRepository {}

void main() {
  testWidgets('a slow GPS answer does not replace a searched place', (
    tester,
  ) async {
    const station = Place(position: LatLng(18.5289, 73.8743), label: 'Station');
    final gps = Completer<LatLng>();
    final location = _MockLocation();
    final search = _MockSearch();
    when(location.requestAccess)
        .thenAnswer((_) async => LocationAccess.granted);
    when(location.currentPosition).thenAnswer((_) => gps.future);
    when(() => search.search('station')).thenAnswer((_) async => [station]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationServiceProvider.overrideWithValue(location),
          placeSearchRepositoryProvider.overrideWithValue(search),
        ],
        child: const MaterialApp(home: PlacePickerScreen(title: 'Pickup')),
      ),
    );
    await tester.enterText(find.byType(TextField), 'station');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    gps.complete(const LatLng(18.52, 73.85));
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Station'), findsOneWidget);

    await tester.tap(find.text('Station'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Station'), findsOneWidget);
    verifyNever(() => search.describe(const LatLng(18.52, 73.85)));
  });
}
