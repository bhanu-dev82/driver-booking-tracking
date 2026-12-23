import type { Express } from 'express';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { loadConfig } from '../src/config.js';
import { type Db, openDatabase, runMigrations } from '../src/db/database.js';
import { seedDrivers } from '../src/db/demo-drivers.js';

export interface TestApi {
  app: Express;
  db: Db;
}

/** A fresh API on its own in-memory database, with the demo drivers in it. */
export function createTestApi(): TestApi {
  const db = openDatabase(':memory:');
  runMigrations(db);
  seedDrivers(db);
  return { app: createApp({ db, config: loadConfig({}) }), db };
}

export const bookingInput = (overrides: Record<string, unknown> = {}) => ({
  guestName: 'Meera Joshi',
  guestPhone: '98765 43210',
  pickup: { latitude: 18.5286, longitude: 73.8743, label: 'Pune Railway Station' },
  drop: { latitude: 18.5793, longitude: 73.9089, label: 'Pune Airport' },
  pickupAt: new Date(Date.now() + 60 * 60 * 1000).toISOString(),
  ...overrides,
});

export async function createBooking(app: Express) {
  const res = await request(app).post('/bookings').send(bookingInput());
  if (res.status !== 201) throw new Error(`Booking failed: ${JSON.stringify(res.body)}`);
  return res.body;
}
