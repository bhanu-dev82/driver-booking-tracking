import { Router } from 'express';
import type { Config } from '../config.js';
import { validate } from '../http/validate.js';
import { newBookingSchema } from './booking.schema.js';
import type { BookingService } from './booking.service.js';

/** Guest endpoints. The tracking token is the only credential a guest needs. */
export function bookingRoutes(service: BookingService, config: Config): Router {
  const router = Router();
  const bodySchema = newBookingSchema(config.defaultCountryCode);

  router.post('/bookings', (req, res) => {
    res.status(201).json(service.create(validate(bodySchema, req.body)));
  });

  router.get('/track/:token', (req, res) => {
    res.set('Cache-Control', 'no-store').json(service.track(req.params.token));
  });

  return router;
}
