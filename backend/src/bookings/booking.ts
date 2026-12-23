export const bookingStatuses = [
  'requested',
  'driver_assigned',
  'on_the_way',
  'arrived',
  'trip_started',
  'completed',
] as const;

export type BookingStatus = (typeof bookingStatuses)[number];

export interface Place {
  latitude: number;
  longitude: number;
  label: string;
}

export interface NewBooking {
  guestName: string;
  guestPhone: string;
  pickup: Place;
  drop: Place;
  pickupAt: string;
}

export interface Booking extends NewBooking {
  id: number;
  reference: string;
  trackingToken: string;
  status: BookingStatus;
  driverId: number | null;
  createdAt: string;
}

export interface StatusChange {
  status: BookingStatus;
  changedAt: string;
}

export interface LocationPoint {
  latitude: number;
  longitude: number;
  recordedAt: string;
}
