import type { BookingService } from '../bookings/booking.service.js';
import type { BookingRepository } from '../bookings/booking.repository.js';
import {
  type Booking,
  type BookingStatus,
  type LocationPoint,
  isActive,
  nextDriverStatus,
} from '../bookings/booking.js';
import type { Db } from '../db/database.js';
import { ApiError } from '../http/api-error.js';
import type { DriverRepository } from './driver.repository.js';

export type Trip = Omit<Booking, 'trackingToken' | 'driverId' | 'createdAt'>;

const toTrip = (booking: Booking): Trip => ({
  id: booking.id,
  reference: booking.reference,
  guestName: booking.guestName,
  guestPhone: booking.guestPhone,
  pickup: booking.pickup,
  drop: booking.drop,
  pickupAt: booking.pickupAt,
  status: booking.status,
});

/** What a signed-in driver can do. Every method is limited to that driver's own trips. */
export class TripService {
  constructor(
    private readonly db: Db,
    private readonly bookings: BookingRepository,
    private readonly drivers: DriverRepository,
    private readonly bookingService: BookingService,
  ) {}

  list(driverId: number): Trip[] {
    return this.bookings.findByDriver(driverId).map(toTrip);
  }

  /** Moves a trip one step forward. Completing it frees the driver for the next booking. */
  changeStatus(driverId: number, tripId: number, status: BookingStatus): Trip {
    return this.db
      .transaction(() => {
        const booking = this.requireOwnTrip(driverId, tripId);

        // The app may repeat a request whose reply was lost. That is not an error.
        if (booking.status === status) return toTrip(booking);

        if (nextDriverStatus[booking.status] !== status) {
          throw new ApiError(
            409,
            'invalid_transition',
            `A trip cannot go from "${booking.status}" to "${status}".`,
          );
        }

        this.bookings.updateStatus(tripId, status);
        if (status === 'completed') {
          this.drivers.release(driverId);
          this.bookingService.assignWaitingBookings();
        }
        return toTrip({ ...booking, status });
      })
      .immediate();
  }

  recordLocation(
    driverId: number,
    tripId: number,
    position: { latitude: number; longitude: number },
  ): LocationPoint {
    const booking = this.requireOwnTrip(driverId, tripId);
    if (!isActive(booking.status)) {
      throw new ApiError(409, 'trip_not_active', 'Location is only accepted during a trip.');
    }
    return this.bookings.addLocation(tripId, driverId, position);
  }

  /** Another driver's trip gets the same 404 as one that does not exist. */
  private requireOwnTrip(driverId: number, tripId: number): Booking {
    const booking = this.bookings.findById(tripId);
    if (!booking || booking.driverId !== driverId) {
      throw new ApiError(404, 'trip_not_found', 'This trip was not found.');
    }
    return booking;
  }
}
