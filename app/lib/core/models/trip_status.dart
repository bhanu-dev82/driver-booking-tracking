/// The six steps of a trip, in order. [wireName] is the value the backend uses.
enum TripStatus {
  requested('requested', 'Requested'),
  driverAssigned('driver_assigned', 'Driver assigned'),
  onTheWay('on_the_way', 'On the way'),
  arrived('arrived', 'Arrived at pickup'),
  tripStarted('trip_started', 'Trip started'),
  completed('completed', 'Completed');

  const TripStatus(this.wireName, this.label);

  factory TripStatus.fromWire(String value) => values.firstWhere(
    (status) => status.wireName == value,
    orElse: () => throw FormatException('Unknown trip status: $value'),
  );

  final String wireName;
  final String label;

  /// True from Start until Complete, the only time the driver's location is shared.
  bool get isActive => switch (this) {
    onTheWay || arrived || tripStarted => true,
    requested || driverAssigned || completed => false,
  };

  bool get isFinished => this == completed;
}
