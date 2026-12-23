import express, { type Express } from 'express';
import { BookingRepository } from './bookings/booking.repository.js';
import { bookingRoutes } from './bookings/booking.routes.js';
import { BookingService } from './bookings/booking.service.js';
import type { Config } from './config.js';
import type { Db } from './db/database.js';
import { DriverRepository } from './drivers/driver.repository.js';
import { errorHandler, notFoundHandler } from './http/error-handler.js';

export interface AppDependencies {
  db: Db;
  config: Config;
}

/** Builds the API without starting it, so tests can run it on an in-memory database. */
export function createApp({ db, config }: AppDependencies): Express {
  const drivers = new DriverRepository(db);
  const bookings = new BookingRepository(db);
  const bookingService = new BookingService(db, bookings, drivers);

  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '32kb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok' });
  });
  app.use(bookingRoutes(bookingService, config));

  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}
