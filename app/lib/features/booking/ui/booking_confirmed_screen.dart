import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting.dart';
import '../../../core/widgets/place_lines.dart';
import '../../tracking/data/tracked_booking.dart';
import '../../tracking/ui/driver_card.dart';

class BookingConfirmedScreen extends StatelessWidget {
  const BookingConfirmedScreen({required this.booking, super.key});

  final TrackedBooking booking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Booking confirmed')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.check_circle, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            'Thank you, ${booking.guestName}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          Text(
            'Pickup ${formatDateTime(booking.pickupAt)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _CopyTile(label: 'Booking reference', value: booking.reference),
                const Divider(height: 1),
                _CopyTile(
                  label: 'Tracking token',
                  value: booking.trackingToken,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Anyone with the tracking token can follow this trip.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          DriverCard(driver: booking.driver),
          const SizedBox(height: 20),
          PlaceLines(pickup: booking.pickup, drop: booking.drop),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: () => context.push('/track/${booking.trackingToken}'),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Track live'),
          ),
        ],
      ),
    );
  }
}

class _CopyTile extends StatelessWidget {
  const _CopyTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
      trailing: IconButton(
        tooltip: 'Copy ${label.toLowerCase()}',
        icon: const Icon(Icons.copy),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: value));
          messenger.showSnackBar(SnackBar(content: Text('$label copied.')));
        },
      ),
    );
  }
}
