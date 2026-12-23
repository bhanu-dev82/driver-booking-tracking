import request from 'supertest';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { demoDrivers } from '../src/db/demo-drivers.js';
import { type TestApi, createTestApi, signIn } from './helpers.js';

const phone = demoDrivers[0]!.phone;

let api: TestApi;
beforeEach(() => {
  api = createTestApi();
});
afterEach(() => {
  vi.useRealTimers();
});

const requestOtp = (number = phone) =>
  request(api.app).post('/driver/otp/request').send({ phone: number });
const verifyOtp = (code: string | undefined) =>
  request(api.app).post('/driver/otp/verify').send({ phone, code });
const wrongCode = () => (api.codes.get(phone) === '000000' ? '111111' : '000000');

describe('driver OTP sign-in', () => {
  it('signs a driver in with the code that was sent', async () => {
    const sent = await requestOtp();
    expect(sent.status).toBe(200);
    expect(JSON.stringify(sent.body)).not.toContain(api.codes.get(phone));

    const res = await verifyOtp(api.codes.get(phone));
    expect(res.status).toBe(200);
    expect(res.body.driver).toEqual(demoDrivers[0]);

    const trips = await request(api.app)
      .get('/driver/trips')
      .set('Authorization', `Bearer ${res.body.token}`);
    expect(trips.body).toEqual({ trips: [] });
  });

  it('refuses a number that is not a driver', async () => {
    const res = await requestOtp('+919999999999');
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('driver_not_found');
    expect(api.codes.size).toBe(0);
  });

  it('accepts a code only once', async () => {
    await requestOtp();
    expect((await verifyOtp(api.codes.get(phone))).status).toBe(200);
    expect((await verifyOtp(api.codes.get(phone))).status).toBe(401);
  });

  it('locks the code after five wrong guesses, even for the right one', async () => {
    await requestOtp();
    for (let i = 0; i < 5; i++) expect((await verifyOtp(wrongCode())).status).toBe(401);
    expect((await verifyOtp(api.codes.get(phone))).status).toBe(401);
  });

  it('expires the code after five minutes and limits resends', async () => {
    vi.useFakeTimers({ toFake: ['Date'] });
    await requestOtp();
    expect((await requestOtp()).status).toBe(429);

    vi.setSystemTime(Date.now() + 301_000);
    expect((await verifyOtp(api.codes.get(phone))).status).toBe(401);
    expect((await requestOtp()).status).toBe(200);
  });

  it('stores neither the code nor the session token in plain text', async () => {
    await requestOtp();
    const otp = api.db.prepare('SELECT * FROM otp_codes').get();
    expect(JSON.stringify(otp)).not.toContain(api.codes.get(phone));

    const { token } = (await verifyOtp(api.codes.get(phone))).body;
    const session = api.db.prepare('SELECT * FROM driver_sessions').get();
    expect(JSON.stringify(session)).not.toContain(token);
  });

  it('requires a valid token, and signing out ends the session', async () => {
    expect((await request(api.app).get('/driver/trips')).status).toBe(401);

    const auth = `Bearer ${await signIn(api, phone)}`;
    await request(api.app).post('/driver/sign-out').set('Authorization', auth).expect(204);
    expect((await request(api.app).get('/driver/trips').set('Authorization', auth)).status).toBe(401);
  });
});
