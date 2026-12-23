import { randomBytes, randomInt } from 'node:crypto';
import type { Db } from '../db/database.js';
import type { Driver, DriverRepository } from '../drivers/driver.repository.js';
import { ApiError } from '../http/api-error.js';
import type { Booking, LocationPoint, NewBooking, StatusChange } from './booking.js';
import type { BookingRepository } from './booking.repository.js';

export interface TrackedBooking {
  reference: string;
  trackingToken: string;
  status: Booking['status'];
  guestName: string;
  pickup: Booking['pickup'];
  drop: Booking['drop'];
  pickupAt: string;
  driver: Omit<Driver, 'id'> | null;
  lastLocation: LocationPoint | null;
  statusHistory: StatusChange[];
}

// No 0/O or 1/I, so a reference can be read out over the phone.
const REFERENCE_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

const createReference = () =>
  'BK-' +
  Array.from({ length: 8 }, () => REFERENCE_ALPHABET[randomInt(REFERENCE_ALPHABET.length)]).join('');

const createTrackingToken = () => randomBytes(24).toString('base64url');

export class BookingService {
  constructor(
    private readonly db: Db,
    private readonly bookings: BookingRepository,
    private readonly drivers: DriverRepository,
  ) {}

  /** Saves the booking and assigns a driver together, so neither can happen alone. */
  create(input: NewBooking): TrackedBooking {
    return this.db
      .transaction(() => {
        const booking = this.bookings.insert({
          ...input,
          reference: createReference(),
          trackingToken: createTrackingToken(),
        });
        this.assignWaitingBookings();
        return this.toTracked(this.bookings.findById(booking.id)!);
      })
      .immediate();
  }

  track(token: string): TrackedBooking {
    const booking = this.bookings.findByTrackingToken(token);
    if (!booking) {
      throw new ApiError(404, 'booking_not_found', 'No booking matches this tracking token.');
    }
    return this.toTracked(booking);
  }

  /** Gives free drivers to waiting bookings, oldest first. Call inside a transaction. */
  assignWaitingBookings(): void {
    for (;;) {
      const booking = this.bookings.findOldestWaiting();
      if (!booking) return;
      const driver = this.drivers.claimAvailable();
      if (!driver) return;
      this.bookings.assignDriver(booking.id, driver.id);
    }
  }

  private toTracked(booking: Booking): TrackedBooking {
    const driver = booking.driverId === null ? null : this.drivers.findById(booking.driverId);
    return {
      reference: booking.reference,
      trackingToken: booking.trackingToken,
      status: booking.status,
      guestName: booking.guestName,
      pickup: booking.pickup,
      drop: booking.drop,
      pickupAt: booking.pickupAt,
      driver: driver && {
        name: driver.name,
        phone: driver.phone,
        vehicleNumber: driver.vehicleNumber,
      },
      lastLocation: this.bookings.latestLocation(booking.id),
      statusHistory: this.bookings.statusHistory(booking.id),
    };
  }
}
