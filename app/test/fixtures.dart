import 'package:driver_booking/core/models/trip_status.dart';
import 'package:driver_booking/features/driver_trips/data/trip.dart';
import 'package:driver_booking/features/tracking/data/tracked_booking.dart';

/// Built from JSON in the backend's format, so parsing is tested along the way.
TrackedBooking trackedBooking(TripStatus status) => TrackedBooking.fromJson({
  'reference': 'BK-TEST2345',
  'trackingToken': 'token',
  'status': status.wireName,
  'guestName': 'Meera',
  'pickup': {'latitude': 18.5286, 'longitude': 73.8743, 'label': 'Station'},
  'drop': {'latitude': 18, 'longitude': 73.9089, 'label': 'Airport'},
  'pickupAt': '2030-01-01T10:00:00.000Z',
  'driver': {
    'name': 'Asha Verma',
    'phone': '+919000000001',
    'vehicleNumber': 'MH 12 AB 1234',
  },
  'lastLocation': status.isActive
      ? {
          'latitude': 18.53,
          'longitude': 73.88,
          'recordedAt': '2030-01-01T10:05:00.000Z',
        }
      : null,
  'statusHistory': [
    {'status': 'requested', 'changedAt': '2030-01-01T09:00:00.000Z'},
  ],
});

Trip trip(TripStatus status, {int id = 1}) => Trip.fromJson({
  'id': id,
  'reference': 'BK-TEST2345',
  'guestName': 'Meera',
  'guestPhone': '+919876543210',
  'pickup': {'latitude': 18.5286, 'longitude': 73.8743, 'label': 'Station'},
  'drop': {'latitude': 18, 'longitude': 73.9089, 'label': 'Airport'},
  'pickupAt': '2030-01-01T10:00:00.000Z',
  'status': status.wireName,
});
