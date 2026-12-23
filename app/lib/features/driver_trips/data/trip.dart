import '../../../core/api/api_client.dart';
import '../../../core/models/place.dart';
import '../../../core/models/trip_status.dart';

/// A booking as its driver sees it.
class Trip {
  const Trip({
    required this.id,
    required this.reference,
    required this.guestName,
    required this.guestPhone,
    required this.pickup,
    required this.drop,
    required this.pickupAt,
    required this.status,
  });

  factory Trip.fromJson(Json json) => Trip(
    id: json['id'] as int,
    reference: json['reference'] as String,
    guestName: json['guestName'] as String,
    guestPhone: json['guestPhone'] as String,
    pickup: Place.fromJson(json['pickup'] as Json),
    drop: Place.fromJson(json['drop'] as Json),
    pickupAt: DateTime.parse(json['pickupAt'] as String),
    status: TripStatus.fromWire(json['status'] as String),
  );

  final int id;
  final String reference;
  final String guestName;
  final String guestPhone;
  final Place pickup;
  final Place drop;
  final DateTime pickupAt;
  final TripStatus status;

  /// The one thing the driver can do next, or null once the trip is over.
  TripAction? get nextAction => TripAction.after(status);

  /// True until the driver has reached the guest. After that the way leads to the drop.
  bool get isHeadingToPickup =>
      status == TripStatus.driverAssigned || status == TripStatus.onTheWay;

  Place get nextStop => isHeadingToPickup ? pickup : drop;
}

/// The driver's four buttons, in order, and the status each one leads to.
enum TripAction {
  start('Start', TripStatus.onTheWay),
  arrive('Arrived at pickup', TripStatus.arrived),
  startTrip('Start trip', TripStatus.tripStarted),
  complete('Complete', TripStatus.completed);

  const TripAction(this.label, this.leadsTo);

  final String label;
  final TripStatus leadsTo;

  static TripAction? after(TripStatus status) => switch (status) {
    TripStatus.driverAssigned => start,
    TripStatus.onTheWay => arrive,
    TripStatus.arrived => startTrip,
    TripStatus.tripStarted => complete,
    TripStatus.requested || TripStatus.completed => null,
  };
}
