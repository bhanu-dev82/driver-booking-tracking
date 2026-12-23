import { createHash, createHmac, randomBytes, randomInt, timingSafeEqual } from 'node:crypto';
import type { Config } from '../config.js';
import type { Db } from '../db/database.js';
import { ApiError } from '../http/api-error.js';
import type { Driver, DriverRepository } from './driver.repository.js';

export type SendOtp = (phone: string, code: string) => void;

export interface Session {
  token: string;
  driver: Omit<Driver, 'id'>;
}

// A 6-digit code is easy to guess from a plain hash, so it is keyed with a secret that
// never reaches the database. A restart only cancels codes that were still unused.
const otpSecret = randomBytes(32);

const hashOtp = (driverId: number, code: string) =>
  createHmac('sha256', otpSecret).update(`${driverId}:${code}`).digest('hex');

const hashToken = (token: string) => createHash('sha256').update(token).digest('hex');

export class AuthService {
  constructor(
    private readonly db: Db,
    private readonly drivers: DriverRepository,
    private readonly config: Config,
    private readonly sendOtp: SendOtp,
  ) {}

  requestOtp(phone: string): { expiresInSeconds: number; resendInSeconds: number } {
    const driver = this.requireDriver(phone);
    const now = Date.now();
    const { otpTtlSeconds, otpResendSeconds } = this.config;

    const sentAt = this.db
      .prepare<[number], number>('SELECT sent_at FROM otp_codes WHERE driver_id = ?')
      .pluck()
      .get(driver.id);
    const waitMs = sentAt === undefined ? 0 : sentAt + otpResendSeconds * 1000 - now;
    if (waitMs > 0) {
      const seconds = Math.ceil(waitMs / 1000);
      throw new ApiError(429, 'otp_recently_sent', `Wait ${seconds}s before asking for a new code.`);
    }

    const code = randomInt(1_000_000).toString().padStart(6, '0');
    this.db
      .prepare(
        `INSERT OR REPLACE INTO otp_codes (driver_id, code_hash, attempts, sent_at, expires_at)
         VALUES (?, ?, 0, ?, ?)`,
      )
      .run(driver.id, hashOtp(driver.id, code), now, now + otpTtlSeconds * 1000);
    this.sendOtp(driver.phone, code);

    return { expiresInSeconds: otpTtlSeconds, resendInSeconds: otpResendSeconds };
  }

  verifyOtp(phone: string, code: string): Session {
    const driver = this.requireDriver(phone);

    // The attempt is counted before comparing, so wrong guesses always use one up.
    const storedHash = this.db
      .prepare<[number, number, number], string>(
        `UPDATE otp_codes SET attempts = attempts + 1
         WHERE driver_id = ? AND expires_at > ? AND attempts < ?
         RETURNING code_hash`,
      )
      .pluck()
      .get(driver.id, Date.now(), this.config.otpMaxAttempts);

    const matches =
      storedHash !== undefined &&
      timingSafeEqual(Buffer.from(storedHash), Buffer.from(hashOtp(driver.id, code)));
    if (!matches) {
      throw new ApiError(401, 'otp_invalid', 'This code is wrong or has expired.');
    }

    const token = randomBytes(32).toString('base64url');
    this.db.transaction(() => {
      this.db.prepare('DELETE FROM otp_codes WHERE driver_id = ?').run(driver.id);
      this.db.prepare('DELETE FROM driver_sessions WHERE expires_at <= ?').run(Date.now());
      this.db
        .prepare('INSERT INTO driver_sessions (token_hash, driver_id, expires_at) VALUES (?, ?, ?)')
        .run(hashToken(token), driver.id, Date.now() + this.config.sessionTtlHours * 3_600_000);
    })();

    const { name, vehicleNumber } = driver;
    return { token, driver: { name, phone: driver.phone, vehicleNumber } };
  }

  /** The driver this token belongs to, or a 401. */
  authenticate(token: string): Driver {
    const driverId = this.db
      .prepare<[string, number], number>(
        'SELECT driver_id FROM driver_sessions WHERE token_hash = ? AND expires_at > ?',
      )
      .pluck()
      .get(hashToken(token), Date.now());
    const driver = driverId === undefined ? null : this.drivers.findById(driverId);
    if (!driver) throw new ApiError(401, 'unauthorized', 'Please sign in again.');
    return driver;
  }

  signOut(token: string): void {
    this.db.prepare('DELETE FROM driver_sessions WHERE token_hash = ?').run(hashToken(token));
  }

  private requireDriver(phone: string): Driver {
    const driver = this.drivers.findByPhone(phone);
    if (!driver) {
      throw new ApiError(404, 'driver_not_found', 'This number is not registered as a driver.');
    }
    return driver;
  }
}
