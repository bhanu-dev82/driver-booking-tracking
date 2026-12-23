import type { Express } from 'express';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { loadConfig } from '../src/config.js';
import { type Db, openDatabase, runMigrations } from '../src/db/database.js';
import { seedDrivers } from '../src/db/demo-drivers.js';

export interface TestApi {
  app: Express;
  db: Db;
  /** The last code sent to each phone number. */
  codes: Map<string, string>;
}

/** A fresh API on its own in-memory database, with the demo drivers in it. */
export function createTestApi(env: NodeJS.ProcessEnv = {}): TestApi {
  const db = openDatabase(':memory:');
  runMigrations(db);
  seedDrivers(db);
  const codes = new Map<string, string>();
  const app = createApp({
    db,
    config: loadConfig(env),
    sendOtp: (phone, code) => codes.set(phone, code),
  });
  return { app, db, codes };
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

/** Signs a driver in through the real OTP endpoints and returns the session token. */
export async function signIn({ app, codes }: TestApi, phone: string): Promise<string> {
  await request(app).post('/driver/otp/request').send({ phone });
  const res = await request(app)
    .post('/driver/otp/verify')
    .send({ phone, code: codes.get(phone) });
  if (res.status !== 200) throw new Error(`Sign-in failed: ${JSON.stringify(res.body)}`);
  return res.body.token;
}
