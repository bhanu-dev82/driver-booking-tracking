import 'package:driver_booking/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const DriverBookingApp());
    expect(find.text('Driver Booking'), findsOneWidget);
  });
}
