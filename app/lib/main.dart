import 'package:material_ui/material_ui.dart';

void main() => runApp(const DriverBookingApp());

class DriverBookingApp extends StatelessWidget {
  const DriverBookingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Driver Booking',
      home: Scaffold(body: Center(child: Text('Driver Booking'))),
    );
  }
}
