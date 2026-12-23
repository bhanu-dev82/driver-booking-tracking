import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/formatting.dart';
import '../../../core/widgets/message_view.dart';
import '../../../core/widgets/place_lines.dart';
import '../../../core/widgets/status_chip.dart';
import '../../driver_auth/state/session_controller.dart';
import '../data/trip.dart';
import '../state/trips_controller.dart';
import 'sharing_banner.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  void _signOut(BuildContext context, WidgetRef ref) {
    final trips = ref.read(tripsControllerProvider).value ?? const <Trip>[];
    if (trips.any((trip) => trip.status.isActive)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete your trip before signing out.')),
      );
      return;
    }
    ref.read(sessionControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider).value;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Start screen',
          icon: const Icon(Icons.home_outlined),
          onPressed: () => context.go('/'),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My trips'),
            if (session != null)
              Text(
                '${session.name} · ${session.vehicleNumber}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          const SharingBanner(),
          Expanded(
            child: switch (ref.watch(tripsControllerProvider)) {
              AsyncValue(:final value?) => _TripList(value),
              AsyncValue(:final error?, isLoading: false) => MessageView.error(
                message: messageFor(error),
                onRetry: () => ref.invalidate(tripsControllerProvider),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _TripList extends ConsumerWidget {
  const _TripList(this.trips);

  final List<Trip> trips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (trips.isEmpty) {
      return const MessageView(
        icon: Icons.event_available,
        title: 'No trips yet',
        detail: 'New bookings appear here by themselves.',
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          await ref.read(tripsControllerProvider.notifier).refresh();
        } on ApiException catch (error) {
          messenger.showSnackBar(SnackBar(content: Text(error.message)));
        }
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: trips.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => _TripCard(trips[index]),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard(this.trip);

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/driver/trips/${trip.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      trip.guestName,
                      style: theme.textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusChip(trip.status),
                ],
              ),
              const SizedBox(height: 4),
              Text('Pickup ${formatDateTime(trip.pickupAt)}'),
              const SizedBox(height: 16),
              PlaceLines(pickup: trip.pickup, drop: trip.drop),
            ],
          ),
        ),
      ),
    );
  }
}
