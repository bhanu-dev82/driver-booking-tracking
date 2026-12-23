import request from 'supertest';
import { beforeEach, describe, expect, it } from 'vitest';
import { demoDrivers } from '../src/db/demo-drivers.js';
import { type TestApi, createBooking, createTestApi, signIn } from './helpers.js';

const position = { latitude: 18.53, longitude: 73.87 };

let api: TestApi;
let booking: { trackingToken: string; driver: { phone: string } };
let token: string;
let tripId: number;

const get = (path: string, as = token) =>
  request(api.app).get(path).set('Authorization', `Bearer ${as}`);
const post = (path: string, body: object, as = token) =>
  request(api.app).post(path).set('Authorization', `Bearer ${as}`).send(body);
const setStatus = (status: string) => post(`/driver/trips/${tripId}/status`, { status });
const sendLocation = (body: object = position) => post(`/driver/trips/${tripId}/location`, body);
const track = async () => (await request(api.app).get(`/track/${booking.trackingToken}`)).body;

beforeEach(async () => {
  api = createTestApi();
  booking = await createBooking(api.app);
  token = await signIn(api, booking.driver.phone);
  tripId = (await get('/driver/trips')).body.trips[0].id;
});

describe('driver trips', () => {
  it('runs the whole trip, and the guest sees every step', async () => {
    for (const status of ['on_the_way', 'arrived', 'trip_started']) {
      expect((await setStatus(status)).body.status).toBe(status);
      expect((await sendLocation()).status).toBe(201);
      expect(await track()).toMatchObject({ status, lastLocation: position });
    }
    expect((await setStatus('completed')).status).toBe(200);

    const tracked = await track();
    expect(tracked.status).toBe('completed');
    expect(tracked.statusHistory.map((h: { status: string }) => h.status)).toEqual([
      'requested',
      'driver_assigned',
      'on_the_way',
      'arrived',
      'trip_started',
      'completed',
    ]);
  });

  it('refuses to skip a step or go back', async () => {
    const skipped = await setStatus('trip_started');
    expect(skipped.status).toBe(409);
    expect(skipped.body.error.code).toBe('invalid_transition');

    await setStatus('on_the_way');
    expect((await setStatus('driver_assigned')).status).toBe(409);
    expect((await track()).status).toBe('on_the_way');
  });

  it('treats a repeated tap as done and saves the change once', async () => {
    await setStatus('on_the_way');
    expect((await setStatus('on_the_way')).status).toBe(200);
    expect((await track()).statusHistory).toHaveLength(3);
  });

  it('stores a location only while the trip is active', async () => {
    expect((await sendLocation()).body.error.code).toBe('trip_not_active');

    await setStatus('on_the_way');
    expect((await sendLocation({ latitude: 120, longitude: 0 })).status).toBe(400);
    expect((await sendLocation()).status).toBe(201);

    for (const status of ['arrived', 'trip_started', 'completed']) await setStatus(status);
    expect((await sendLocation()).status).toBe(409);
    expect(api.db.prepare('SELECT COUNT(*) FROM location_points').pluck().get()).toBe(1);
  });

  it('hides a trip from every other driver', async () => {
    const other = demoDrivers.find((driver) => driver.phone !== booking.driver.phone)!;
    const otherToken = await signIn(api, other.phone);

    expect((await get('/driver/trips', otherToken)).body.trips).toEqual([]);
    const res = await post(`/driver/trips/${tripId}/status`, { status: 'on_the_way' }, otherToken);
    expect(res.status).toBe(404);
    expect((await track()).status).toBe('driver_assigned');
  });

  it('gives a waiting booking to the driver who completes a trip', async () => {
    let waiting = await createBooking(api.app);
    while (waiting.driver) waiting = await createBooking(api.app);

    for (const status of ['on_the_way', 'arrived', 'trip_started', 'completed']) {
      await setStatus(status);
    }
    const res = await request(api.app).get(`/track/${waiting.trackingToken}`);
    expect(res.body).toMatchObject({
      status: 'driver_assigned',
      driver: { phone: booking.driver.phone },
    });
  });
});
