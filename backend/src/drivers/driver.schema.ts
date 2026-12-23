import { z } from 'zod';
import { bookingStatuses } from '../bookings/booking.js';
import { phoneSchema } from '../phone.js';

export const otpRequestSchema = (defaultCountryCode: string) =>
  z.object({ phone: phoneSchema(defaultCountryCode) });

export const otpVerifySchema = (defaultCountryCode: string) =>
  z.object({
    phone: phoneSchema(defaultCountryCode),
    code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code.'),
  });

export const tripIdSchema = z.coerce.number().int().positive();

export const statusSchema = z.object({ status: z.enum(bookingStatuses) });

export const positionSchema = z.object({
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
});
