import { type NextFunction, type Request, type Response, Router } from 'express';
import type { Config } from '../config.js';
import { ApiError } from '../http/api-error.js';
import { validate } from '../http/validate.js';
import type { AuthService } from './auth.service.js';
import type { Driver } from './driver.repository.js';
import {
  otpRequestSchema,
  otpVerifySchema,
  positionSchema,
  statusSchema,
  tripIdSchema,
} from './driver.schema.js';
import type { TripService } from './trip.service.js';

type DriverResponse = Response<unknown, { driver: Driver; token: string }>;

export function driverRoutes(auth: AuthService, trips: TripService, config: Config): Router {
  const router = Router();
  const requestSchema = otpRequestSchema(config.defaultCountryCode);
  const verifySchema = otpVerifySchema(config.defaultCountryCode);

  router.post('/otp/request', (req, res) => {
    res.json(auth.requestOtp(validate(requestSchema, req.body).phone));
  });

  router.post('/otp/verify', (req, res) => {
    const { phone, code } = validate(verifySchema, req.body);
    res.json(auth.verifyOtp(phone, code));
  });

  // Every route below this line needs a signed-in driver.
  router.use((req: Request, res: DriverResponse, next: NextFunction) => {
    const token = /^Bearer (\S+)$/.exec(req.get('Authorization') ?? '')?.[1];
    if (!token) throw new ApiError(401, 'unauthorized', 'Please sign in again.');
    res.locals.driver = auth.authenticate(token);
    res.locals.token = token;
    next();
  });

  router.post('/sign-out', (_req, res: DriverResponse) => {
    auth.signOut(res.locals.token);
    res.status(204).end();
  });

  router.get('/trips', (_req, res: DriverResponse) => {
    res.json({ trips: trips.list(res.locals.driver.id) });
  });

  router.post('/trips/:id/status', (req, res: DriverResponse) => {
    const tripId = validate(tripIdSchema, req.params.id);
    const { status } = validate(statusSchema, req.body);
    res.json(trips.changeStatus(res.locals.driver.id, tripId, status));
  });

  router.post('/trips/:id/location', (req, res: DriverResponse) => {
    const tripId = validate(tripIdSchema, req.params.id);
    const position = validate(positionSchema, req.body);
    res.status(201).json(trips.recordLocation(res.locals.driver.id, tripId, position));
  });

  return router;
}
