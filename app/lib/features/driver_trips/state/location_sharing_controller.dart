import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/location/location_service.dart';
import '../../driver_auth/state/session_controller.dart';
import '../data/trip.dart';
import '../data/trip_repository.dart';
import 'trips_controller.dart';

sealed class SharingState {
  const SharingState();
}

/// No trip is active, so nothing is read or sent.
class SharingOff extends SharingState {
  const SharingOff();
}

class SharingOn extends SharingState {
  const SharingOn({this.lastSentAt, this.sendFailed = false});

  final DateTime? lastSentAt;
  final bool sendFailed;
}

/// A trip is active, but the phone does not let the app read the location.
class SharingBlocked extends SharingState {
  const SharingBlocked(this.reason);

  final LocationAccess reason;
}

final locationSharingProvider =
    NotifierProvider<LocationSharingController, SharingState>(
      LocationSharingController.new,
    );

/// Shares the phone's location exactly while the driver has an active trip.
///
/// It follows the trip list instead of being switched on and off by buttons. That way it
/// also resumes after an app restart, and cannot be left on by mistake.
class LocationSharingController extends Notifier<SharingState> {
  int? _tripId;
  StreamSubscription<LatLng>? _positions;
  bool _sending = false;

  @override
  SharingState build() {
    final signedIn = ref.watch(
      sessionControllerProvider.select((session) => session.value != null),
    );
    ref.onDispose(_stop);
    if (signedIn) {
      final lifecycle = AppLifecycleListener(onResume: _onAppResumed);
      ref.onDispose(lifecycle.dispose);
      ref.listen(tripsControllerProvider, (_, trips) => _follow(trips.value));
    }
    return const SharingOff();
  }

  /// Asks for permission again, after the driver tapped the button in the warning.
  Future<void> askAgain() async {
    if (_tripId case final tripId? when state is SharingBlocked) {
      await _start(tripId, ref.read(locationServiceProvider).requestAccess);
    }
  }

  /// The driver may be coming back from the settings, so look again without asking.
  void _onAppResumed() {
    if (_tripId case final tripId? when state is SharingBlocked) {
      unawaited(_start(tripId, ref.read(locationServiceProvider).checkAccess));
    }
  }

  void _follow(List<Trip>? trips) {
    if (trips == null) return;
    final active = trips.where((trip) => trip.status.isActive).firstOrNull;
    if (active?.id == _tripId) return;

    _stop();
    if (active == null) {
      state = const SharingOff();
    } else {
      _tripId = active.id;
      unawaited(
        _start(active.id, ref.read(locationServiceProvider).requestAccess),
      );
    }
  }

  void _stop() {
    _tripId = null;
    unawaited(_positions?.cancel());
    _positions = null;
  }

  Future<void> _start(
    int tripId,
    Future<LocationAccess> Function() getAccess,
  ) async {
    LocationAccess access;
    try {
      access = await getAccess();
    } on Exception {
      access = LocationAccess.denied;
    }
    // The trip may have ended while the permission question was open.
    if (!ref.mounted || _tripId != tripId || _positions != null) return;
    if (access != LocationAccess.granted) {
      state = SharingBlocked(access);
      return;
    }
    state = const SharingOn();
    _positions = ref
        .read(locationServiceProvider)
        .tripPositions()
        .listen(
          (position) => _send(tripId, position),
          onError: (_) {
            // The driver switched location off during the trip.
            unawaited(_positions?.cancel());
            _positions = null;
            state = const SharingBlocked(LocationAccess.serviceOff);
          },
        );
  }

  Future<void> _send(int tripId, LatLng position) async {
    if (_sending) return;
    _sending = true;
    try {
      await ref.read(tripRepositoryProvider).sendLocation(tripId, position);
      if (_isSharing(tripId)) state = SharingOn(lastSentAt: DateTime.now());
    } on ApiException catch (error) {
      if (!_isSharing(tripId)) return;
      if (error.code == 'trip_not_active') {
        // The backend says the trip is over, so load the list that will stop this.
        ref.invalidate(tripsControllerProvider);
        return;
      }
      final lastSentAt = switch (state) {
        SharingOn(:final lastSentAt) => lastSentAt,
        _ => null,
      };
      state = SharingOn(lastSentAt: lastSentAt, sendFailed: true);
    } finally {
      _sending = false;
    }
  }

  bool _isSharing(int tripId) =>
      ref.mounted && _tripId == tripId && _positions != null;
}
