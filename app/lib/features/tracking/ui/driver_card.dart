import 'package:material_ui/material_ui.dart';

import '../../../core/launcher.dart';
import '../data/tracked_booking.dart';

/// The assigned driver, or a note that the booking is still waiting for one.
class DriverCard extends StatelessWidget {
  const DriverCard({required this.driver, super.key});

  final AssignedDriver? driver;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: switch (driver) {
        null => const ListTile(
          leading: Icon(Icons.hourglass_top),
          title: Text('Waiting for a driver'),
          subtitle: Text(
            'Every driver is busy. The next free one is assigned automatically.',
          ),
        ),
        final driver => ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(driver.name),
          subtitle: Text('${driver.vehicleNumber}\n${driver.phone}'),
          isThreeLine: true,
          trailing: IconButton.filledTonal(
            tooltip: 'Call driver',
            icon: const Icon(Icons.call),
            onPressed: () => callPhone(context, driver.phone),
          ),
        ),
      },
    );
  }
}
