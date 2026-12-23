import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationAccess { granted, denied, deniedForever, serviceOff }

final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

/// The only place that talks to the GPS plugin, so tests can replace it.
class LocationService {
  const LocationService();

  /// The current state, without showing anything to the user.
  Future<LocationAccess> checkAccess() => _access(ask: false);

  /// Like [checkAccess], but asks for permission if Android still allows asking.
  Future<LocationAccess> requestAccess() => _access(ask: true);

  Future<LocationAccess> _access({required bool ask}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (ask && permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationAccess.denied,
    };
  }

  Future<LatLng> currentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(position.latitude, position.longitude);
  }

  /// A position about every 10 seconds, also while standing still.
  ///
  /// Listening starts an Android foreground service with a notification, which is what
  /// keeps this running while the driver uses Google Maps. Cancelling stops both.
  Stream<LatLng> tripPositions() {
    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Sharing your location',
          notificationText:
              'The guest can follow you until the trip is complete.',
          notificationChannelName: 'Trip location',
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
    ).map((position) => LatLng(position.latitude, position.longitude));
  }

  /// Opens the settings page where the driver can fix [problem].
  Future<void> openSettings(LocationAccess problem) async {
    if (problem == LocationAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
