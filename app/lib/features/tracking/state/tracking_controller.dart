import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/tracked_booking.dart';
import '../data/tracking_repository.dart';

class TrackingState {
  const TrackingState(this.booking, {this.connectionLost = false});

  final TrackedBooking booking;

  /// True when the last poll failed and [booking] may be out of date.
  final bool connectionLost;
}

/// Follows one booking for as long as its screen is open.
final trackingControllerProvider = AsyncNotifierProvider.autoDispose
    .family<TrackingController, TrackingState, String>(TrackingController.new);

class TrackingController extends AsyncNotifier<TrackingState> {
  TrackingController(this.token);

  static const pollInterval = Duration(seconds: 5);

  final String token;
  Timer? _timer;

  @override
  Future<TrackingState> build() async {
    ref.onDispose(() => _timer?.cancel());
    final booking = await ref.watch(trackingRepositoryProvider).fetch(token);
    _scheduleNext(booking);
    return TrackingState(booking);
  }

  /// The next poll is planned only after the last one ends, so slow replies never pile up.
  void _scheduleNext(TrackedBooking booking) {
    if (!ref.mounted || booking.status.isFinished) return;
    _timer = Timer(pollInterval, _poll);
  }

  Future<void> _poll() async {
    final previous = state.requireValue.booking;
    try {
      final booking = await ref.read(trackingRepositoryProvider).fetch(token);
      if (!ref.mounted) return;
      state = AsyncData(TrackingState(booking));
      _scheduleNext(booking);
    } on Exception {
      if (!ref.mounted) return;
      state = AsyncData(TrackingState(previous, connectionLost: true));
      _scheduleNext(previous);
    }
  }
}
