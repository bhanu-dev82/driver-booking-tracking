import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/place.dart';
import '../../../core/models/trip_status.dart';

/// A booking as the guest sees it. Returned when booking and on every tracking poll.
class TrackedBooking {
  const TrackedBooking({
    required this.reference,
    required this.trackingToken,
    required this.status,
    required this.guestName,
    required this.pickup,
    required this.drop,
    required this.pickupAt,
    required this.driver,
    required this.lastLocation,
    required this.statusTimes,
  });

  factory TrackedBooking.fromJson(Json json) => TrackedBooking(
    reference: json['reference'] as String,
    trackingToken: json['trackingToken'] as String,
    status: TripStatus.fromWire(json['status'] as String),
    guestName: json['guestName'] as String,
    pickup: Place.fromJson(json['pickup'] as Json),
    drop: Place.fromJson(json['drop'] as Json),
    pickupAt: DateTime.parse(json['pickupAt'] as String),
    driver: switch (json['driver']) {
      final Json driver => AssignedDriver.fromJson(driver),
      _ => null,
    },
    lastLocation: switch (json['lastLocation']) {
      final Json location => DriverLocation.fromJson(location),
      _ => null,
    },
    statusTimes: {
      for (final change in (json['statusHistory'] as List).cast<Json>())
        TripStatus.fromWire(change['status'] as String): DateTime.parse(
          change['changedAt'] as String,
        ),
    },
  );

  final String reference;
  final String trackingToken;
  final TripStatus status;
  final String guestName;
  final Place pickup;
  final Place drop;
  final DateTime pickupAt;

  /// Null while every driver is busy.
  final AssignedDriver? driver;

  /// Null until the driver has started and sent a first position.
  final DriverLocation? lastLocation;

  /// When each status was reached.
  final Map<TripStatus, DateTime> statusTimes;
}

class AssignedDriver {
  const AssignedDriver({
    required this.name,
    required this.phone,
    required this.vehicleNumber,
  });

  factory AssignedDriver.fromJson(Json json) => AssignedDriver(
    name: json['name'] as String,
    phone: json['phone'] as String,
    vehicleNumber: json['vehicleNumber'] as String,
  );

  final String name;
  final String phone;
  final String vehicleNumber;
}

class DriverLocation {
  const DriverLocation({required this.position, required this.recordedAt});

  factory DriverLocation.fromJson(Json json) => DriverLocation(
    position: latLngFromJson(json),
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );

  final LatLng position;
  final DateTime recordedAt;
}
