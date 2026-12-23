import request from 'supertest';
import { beforeEach, describe, expect, it } from 'vitest';
import { demoDrivers } from '../src/db/demo-drivers.js';
import { type TestApi, bookingInput, createBooking, createTestApi } from './helpers.js';

let api: TestApi;
beforeEach(() => {
  api = createTestApi();
});

describe('POST /bookings', () => {
  it('saves the booking, returns a reference and token, and assigns a driver', async () => {
    const res = await request(api.app).post('/bookings').send(bookingInput());

    expect(res.status).toBe(201);
    expect(res.body.reference).toMatch(/^BK-[2-9A-HJ-NP-Z]{8}$/);
    expect(res.body.trackingToken).toHaveLength(32);
    expect(res.body.status).toBe('driver_assigned');
    expect(demoDrivers).toContainEqual(res.body.driver);

    const row = api.db.prepare('SELECT * FROM bookings').get();
    expect(row).toMatchObject({
      reference: res.body.reference,
      guest_phone: '+919876543210',
      pickup_lat: 18.5286,
      drop_label: 'Pune Airport',
      status: 'driver_assigned',
    });
  });

  it('never gives one driver to two open bookings, and queues when all are busy', async () => {
    const booked = [];
    for (let i = 0; i <= demoDrivers.length; i++) booked.push(await createBooking(api.app));

    const phones = booked.slice(0, -1).map((booking) => booking.driver.phone);
    expect(new Set(phones).size).toBe(demoDrivers.length);
    expect(booked.at(-1)).toMatchObject({ status: 'requested', driver: null });
  });

  it('names every invalid field and saves nothing', async () => {
    const res = await request(api.app)
      .post('/bookings')
      .send({ guestName: ' ', guestPhone: '123', pickup: { latitude: 95, longitude: 0, label: 'X' } });

    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('validation_failed');
    const fields = res.body.error.fields.map((f: { field: string }) => f.field);
    expect(fields).toEqual(
      expect.arrayContaining(['guestName', 'guestPhone', 'pickup.latitude', 'drop', 'pickupAt']),
    );
    expect(api.db.prepare('SELECT COUNT(*) FROM bookings').pluck().get()).toBe(0);
  });

  it.each([
    ['a pickup time in the past', { pickupAt: '2020-01-01T10:00:00Z' }, 'pickupAt'],
    ['a drop equal to the pickup', { drop: bookingInput().pickup }, 'drop'],
  ])('rejects %s', async (_name, overrides, field) => {
    const res = await request(api.app).post('/bookings').send(bookingInput(overrides));
    expect(res.status).toBe(400);
    expect(res.body.error.fields[0].field).toBe(field);
  });

  it('answers malformed JSON with a 400', async () => {
    const res = await request(api.app)
      .post('/bookings')
      .set('Content-Type', 'application/json')
      .send('{"guestName":');
    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('invalid_body');
  });
});

describe('GET /track/:token', () => {
  it('returns status, driver and history, with no location before the trip starts', async () => {
    const booking = await createBooking(api.app);
    const res = await request(api.app).get(`/track/${booking.trackingToken}`);

    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({
      reference: booking.reference,
      status: 'driver_assigned',
      driver: booking.driver,
      lastLocation: null,
    });
    expect(res.body.statusHistory.map((h: { status: string }) => h.status)).toEqual([
      'requested',
      'driver_assigned',
    ]);
  });

  it('does not accept the booking reference in place of the token', async () => {
    const booking = await createBooking(api.app);
    const res = await request(api.app).get(`/track/${booking.reference}`);
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('booking_not_found');
  });
});
