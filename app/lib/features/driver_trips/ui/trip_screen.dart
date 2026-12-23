import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/formatting.dart';
import '../../../core/launcher.dart';
import '../../../core/widgets/message_view.dart';
import '../../../core/widgets/place_lines.dart';
import '../../../core/widgets/status_chip.dart';
import '../data/trip.dart';
import '../state/trips_controller.dart';
import 'sharing_banner.dart';

/// One trip, with a single large button for the next step.
class TripScreen extends ConsumerWidget {
  const TripScreen({required this.tripId, super.key});

  final int tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripsControllerProvider);
    final trip = trips.value?.where((trip) => trip.id == tripId).firstOrNull;
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip')),
        body: trips.isLoading
            ? const Center(child: CircularProgressIndicator())
            : MessageView(
                icon: Icons.search_off,
                title: 'This trip was not found.',
                actionLabel: 'Back to my trips',
                onAction: () => context.go('/driver'),
              ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(trip.reference)),
      body: Column(
        children: [
          const SharingBanner(),
          Expanded(child: _TripDetails(trip)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: switch (trip.nextAction) {
            final action? => _ActionButton(trip: trip, action: action),
            null => OutlinedButton(
              onPressed: () => context.go('/driver'),
              child: const Text('Back to my trips'),
            ),
          },
        ),
      ),
    );
  }
}

class _TripDetails extends StatelessWidget {
  const _TripDetails(this.trip);

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(alignment: Alignment.centerLeft, child: StatusChip(trip.status)),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(trip.guestName),
            subtitle: Text(trip.guestPhone),
            trailing: IconButton.filledTonal(
              tooltip: 'Call guest',
              icon: const Icon(Icons.call),
              onPressed: () => callPhone(context, trip.guestPhone),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.schedule, size: 22),
            const SizedBox(width: 12),
            Text(formatDateTime(trip.pickupAt)),
          ],
        ),
        const SizedBox(height: 16),
        PlaceLines(pickup: trip.pickup, drop: trip.drop),
        if (!trip.status.isFinished) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => openDirections(context, trip.nextStop.position),
            icon: const Icon(Icons.navigation_outlined),
            label: Text(
              trip.isHeadingToPickup
                  ? 'Navigate to pickup'
                  : 'Navigate to drop',
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends ConsumerStatefulWidget {
  const _ActionButton({required this.trip, required this.action});

  final Trip trip;
  final TripAction action;

  @override
  ConsumerState<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends ConsumerState<_ActionButton> {
  bool _saving = false;

  Future<void> _advance() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(tripsControllerProvider.notifier)
          .advance(widget.trip, widget.action);
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(68),
        textStyle: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      ),
      onPressed: _saving ? null : _advance,
      child: Text(_saving ? 'Saving…' : widget.action.label),
    );
  }
}
