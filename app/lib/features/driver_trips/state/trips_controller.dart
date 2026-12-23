import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../data/trip.dart';
import '../data/trip_repository.dart';

/// The driver's trips, refreshed in the background so new bookings appear by themselves.
final tripsControllerProvider =
    AsyncNotifierProvider.autoDispose<TripsController, List<Trip>>(
      TripsController.new,
    );

class TripsController extends AsyncNotifier<List<Trip>> {
  static const refreshInterval = Duration(seconds: 15);

  /// Goes up with every status change, to spot replies that were sent before it.
  int _changes = 0;

  @override
  Future<List<Trip>> build() {
    final timer = Timer.periodic(refreshInterval, (_) => _refreshQuietly());
    ref.onDispose(timer.cancel);
    return ref.watch(tripRepositoryProvider).list();
  }

  Future<void> refresh() async {
    final changesBefore = _changes;
    final trips = await ref.read(tripRepositoryProvider).list();
    // A list from before a status change would show the old button again for a moment.
    if (!ref.mounted || changesBefore != _changes) return;
    state = AsyncData(trips);
  }

  /// Saves the step in the backend first. The screen changes only once that worked.
  Future<void> advance(Trip trip, TripAction action) async {
    final Trip updated;
    try {
      updated = await ref
          .read(tripRepositoryProvider)
          .changeStatus(trip.id, action.leadsTo);
    } on ApiException {
      unawaited(_refreshQuietly());
      rethrow;
    }
    if (!ref.mounted) return;
    _changes++;
    state = AsyncData([
      for (final other in state.value ?? const <Trip>[])
        other.id == updated.id ? updated : other,
    ]);
    // Completing a trip may have brought in a booking that was waiting.
    if (updated.status.isFinished) unawaited(_refreshQuietly());
  }

  Future<void> _refreshQuietly() async {
    try {
      await refresh();
    } on ApiException {
      // The list on screen stays. The next refresh tries again.
    }
  }
}
