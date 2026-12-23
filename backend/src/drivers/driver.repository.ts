import type { Db } from '../db/database.js';

export interface Driver {
  id: number;
  name: string;
  phone: string;
  vehicleNumber: string;
}

const columns = 'id, name, phone, vehicle_number AS vehicleNumber';

export class DriverRepository {
  constructor(private readonly db: Db) {}

  findById(id: number): Driver | null {
    return (
      this.db.prepare<[number], Driver>(`SELECT ${columns} FROM drivers WHERE id = ?`).get(id) ??
      null
    );
  }

  findByPhone(phone: string): Driver | null {
    return (
      this.db
        .prepare<[string], Driver>(`SELECT ${columns} FROM drivers WHERE phone = ?`)
        .get(phone) ?? null
    );
  }

  /** Makes a driver available again after a completed trip. */
  release(id: number): void {
    this.db.prepare('UPDATE drivers SET is_available = 1 WHERE id = ?').run(id);
  }

  /**
   * Marks one free driver as busy and returns them, or null if all are busy.
   * The driver whose last booking is oldest goes first, which shares out the work.
   */
  claimAvailable(): Driver | null {
    return (
      this.db
        .prepare<[], Driver>(
          `UPDATE drivers SET is_available = 0
           WHERE id = (
             SELECT d.id FROM drivers d
             WHERE d.is_available = 1
             ORDER BY (SELECT MAX(b.id) FROM bookings b WHERE b.driver_id = d.id) NULLS FIRST, d.id
             LIMIT 1)
           RETURNING ${columns}`,
        )
        .get() ?? null
    );
  }
}
