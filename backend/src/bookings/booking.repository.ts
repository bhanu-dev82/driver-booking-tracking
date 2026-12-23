import type { Db } from '../db/database.js';
import type { Booking, BookingStatus, LocationPoint, NewBooking, StatusChange } from './booking.js';

interface BookingRow {
  id: number;
  reference: string;
  tracking_token: string;
  guest_name: string;
  guest_phone: string;
  pickup_lat: number;
  pickup_lng: number;
  pickup_label: string;
  drop_lat: number;
  drop_lng: number;
  drop_label: string;
  pickup_at: string;
  status: BookingStatus;
  driver_id: number | null;
  created_at: string;
}

const toBooking = (row: BookingRow): Booking => ({
  id: row.id,
  reference: row.reference,
  trackingToken: row.tracking_token,
  guestName: row.guest_name,
  guestPhone: row.guest_phone,
  pickup: { latitude: row.pickup_lat, longitude: row.pickup_lng, label: row.pickup_label },
  drop: { latitude: row.drop_lat, longitude: row.drop_lng, label: row.drop_label },
  pickupAt: row.pickup_at,
  status: row.status,
  driverId: row.driver_id,
  createdAt: row.created_at,
});

/** All SQL for bookings, their status history and their location points. */
export class BookingRepository {
  constructor(private readonly db: Db) {}

  insert(booking: NewBooking & { reference: string; trackingToken: string }): Booking {
    const now = new Date().toISOString();
    const row = this.db
      .prepare<unknown[], BookingRow>(
        `INSERT INTO bookings (
           reference, tracking_token, guest_name, guest_phone,
           pickup_lat, pickup_lng, pickup_label, drop_lat, drop_lng, drop_label,
           pickup_at, status, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'requested', ?)
         RETURNING *`,
      )
      .get(
        booking.reference,
        booking.trackingToken,
        booking.guestName,
        booking.guestPhone,
        booking.pickup.latitude,
        booking.pickup.longitude,
        booking.pickup.label,
        booking.drop.latitude,
        booking.drop.longitude,
        booking.drop.label,
        booking.pickupAt,
        now,
      )!;
    this.addHistory(row.id, 'requested');
    return toBooking(row);
  }

  findById(id: number): Booking | null {
    const row = this.db
      .prepare<[number], BookingRow>('SELECT * FROM bookings WHERE id = ?')
      .get(id);
    return row ? toBooking(row) : null;
  }

  findByTrackingToken(token: string): Booking | null {
    const row = this.db
      .prepare<[string], BookingRow>('SELECT * FROM bookings WHERE tracking_token = ?')
      .get(token);
    return row ? toBooking(row) : null;
  }

  /** A driver's own trips: open ones first by pickup time, then the latest completed. */
  findByDriver(driverId: number): Booking[] {
    return this.db
      .prepare<[number], BookingRow>(
        `SELECT * FROM bookings WHERE driver_id = ?
         ORDER BY status = 'completed',
                  CASE WHEN status != 'completed' THEN pickup_at END,
                  id DESC`,
      )
      .all(driverId)
      .map(toBooking);
  }

  /** The booking that has waited longest for a driver. */
  findOldestWaiting(): Booking | null {
    const row = this.db
      .prepare<[], BookingRow>(
        `SELECT * FROM bookings WHERE status = 'requested' ORDER BY id LIMIT 1`,
      )
      .get();
    return row ? toBooking(row) : null;
  }

  assignDriver(bookingId: number, driverId: number): void {
    this.db
      .prepare(`UPDATE bookings SET driver_id = ?, status = 'driver_assigned' WHERE id = ?`)
      .run(driverId, bookingId);
    this.addHistory(bookingId, 'driver_assigned');
  }

  updateStatus(bookingId: number, status: BookingStatus): void {
    this.db.prepare('UPDATE bookings SET status = ? WHERE id = ?').run(status, bookingId);
    this.addHistory(bookingId, status);
  }

  addLocation(
    bookingId: number,
    driverId: number,
    position: Pick<LocationPoint, 'latitude' | 'longitude'>,
  ): LocationPoint {
    const point = { ...position, recordedAt: new Date().toISOString() };
    this.db
      .prepare(
        `INSERT INTO location_points (booking_id, driver_id, latitude, longitude, recorded_at)
         VALUES (?, ?, ?, ?, ?)`,
      )
      .run(bookingId, driverId, point.latitude, point.longitude, point.recordedAt);
    return point;
  }

  statusHistory(bookingId: number): StatusChange[] {
    return this.db
      .prepare<[number], StatusChange>(
        `SELECT status, changed_at AS changedAt
         FROM booking_status_history WHERE booking_id = ? ORDER BY id`,
      )
      .all(bookingId);
  }

  latestLocation(bookingId: number): LocationPoint | null {
    return (
      this.db
        .prepare<[number], LocationPoint>(
          `SELECT latitude, longitude, recorded_at AS recordedAt
           FROM location_points WHERE booking_id = ? ORDER BY id DESC LIMIT 1`,
        )
        .get(bookingId) ?? null
    );
  }

  private addHistory(bookingId: number, status: BookingStatus): void {
    this.db
      .prepare(
        'INSERT INTO booking_status_history (booking_id, status, changed_at) VALUES (?, ?, ?)',
      )
      .run(bookingId, status, new Date().toISOString());
  }
}
