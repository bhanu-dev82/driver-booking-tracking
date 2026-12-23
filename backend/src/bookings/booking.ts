export const bookingStatuses = [
  'requested',
  'driver_assigned',
  'on_the_way',
  'arrived',
  'trip_started',
  'completed',
] as const;

export type BookingStatus = (typeof bookingStatuses)[number];

/** The only step a driver may take from each status. Null means there is none. */
export const nextDriverStatus: Record<BookingStatus, BookingStatus | null> = {
  requested: null,
  driver_assigned: 'on_the_way',
  on_the_way: 'arrived',
  arrived: 'trip_started',
  trip_started: 'completed',
  completed: null,
};

/** True from "Start" until "Complete", the only time a location may be stored. */
export const isActive = (status: BookingStatus): boolean =>
  status === 'on_the_way' || status === 'arrived' || status === 'trip_started';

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
