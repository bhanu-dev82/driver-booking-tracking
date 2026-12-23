import type { Db } from './database.js';

/** Demo accounts written to the database by `npm run seed`. */
export const demoDrivers = [
  { name: 'Asha Verma', phone: '+919000000001', vehicleNumber: 'MH 12 AB 1234' },
  { name: 'Ravi Kumar', phone: '+919000000002', vehicleNumber: 'MH 14 CD 5678' },
  { name: 'Imran Shaikh', phone: '+919000000003', vehicleNumber: 'MH 01 EF 9012' },
];

/** Safe to run again: drivers that already exist are left as they are. */
export function seedDrivers(db: Db): number {
  const insert = db.prepare(
    `INSERT INTO drivers (name, phone, vehicle_number) VALUES (@name, @phone, @vehicleNumber)
     ON CONFLICT (phone) DO NOTHING`,
  );
  return db.transaction(() =>
    demoDrivers.reduce((added, driver) => added + insert.run(driver).changes, 0),
  )();
}
