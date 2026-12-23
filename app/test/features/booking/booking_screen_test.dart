import 'package:driver_booking/features/booking/ui/booking_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('an empty form names every missing field', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: BookingScreen())),
    );
    await tester.tap(find.text('Book driver'));
    await tester.pump();

    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter a valid phone number.'), findsOneWidget);
    expect(find.text('Choose a pickup location.'), findsOneWidget);
    expect(find.text('Choose a drop location.'), findsOneWidget);
    expect(find.text('Choose a pickup date and time.'), findsOneWidget);
  });
}
