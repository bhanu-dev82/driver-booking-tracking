import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/formatting.dart';
import '../../../core/models/trip_status.dart';
import '../../../core/widgets/message_view.dart';
import '../../../core/widgets/place_lines.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/tracked_booking.dart';
import '../state/tracking_controller.dart';
import 'driver_card.dart';
import 'status_timeline.dart';
import 'tracking_map.dart';

class TrackingScreen extends ConsumerWidget {
  const TrackingScreen({required this.token, super.key});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = trackingControllerProvider(token);
    return Scaffold(
      appBar: AppBar(title: const Text('Live tracking')),
      body: switch (ref.watch(provider)) {
        AsyncValue(:final value?) => _TrackingView(value),
        AsyncValue(:final error?, isLoading: false) => MessageView.error(
          message: messageFor(error),
          onRetry: () => ref.invalidate(provider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _TrackingView extends StatelessWidget {
  const _TrackingView(this.state);

  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final booking = state.booking;
    final theme = Theme.of(context);
    return Column(
      children: [
        if (state.connectionLost)
          ColoredBox(
            color: theme.colorScheme.errorContainer,
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.wifi_off),
              title: const Text(
                'Connection lost. Showing the last known data.',
              ),
              textColor: theme.colorScheme.onErrorContainer,
              iconColor: theme.colorScheme.onErrorContainer,
            ),
          ),
        Expanded(child: TrackingMap(booking: booking)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.reference,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  StatusChip(booking.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(_locationNote(booking)),
              const SizedBox(height: 16),
              DriverCard(driver: booking.driver),
              const SizedBox(height: 16),
              StatusTimeline(
                current: booking.status,
                times: booking.statusTimes,
              ),
              const SizedBox(height: 16),
              PlaceLines(pickup: booking.pickup, drop: booking.drop),
            ],
          ),
        ),
      ],
    );
  }

  String _locationNote(TrackedBooking booking) {
    final location = booking.lastLocation;
    if (booking.status == TripStatus.completed) {
      return 'The trip is complete. Location sharing has stopped.';
    }
    if (location == null) {
      return booking.status.isActive
          ? "Waiting for the driver's first location."
          : 'The map shows the driver once the trip starts.';
    }
    return 'Driver location updated at ${formatClock(location.recordedAt)}';
  }
}
