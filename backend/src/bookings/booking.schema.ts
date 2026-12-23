import { z } from 'zod';
import { phoneSchema } from '../phone.js';

const PICKUP_GRACE_MS = 5 * 60 * 1000;

const placeSchema = z.object({
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  label: z.string().trim().min(1, 'Enter a location.').max(300),
});

export const newBookingSchema = (defaultCountryCode: string) =>
  z
    .object({
      guestName: z.string('Enter your name.').trim().min(1, 'Enter your name.').max(100),
      guestPhone: phoneSchema(defaultCountryCode),
      pickup: placeSchema,
      drop: placeSchema,
      pickupAt: z.iso
        .datetime({ offset: true, message: 'Choose a pickup date and time.' })
        .refine((value) => Date.parse(value) >= Date.now() - PICKUP_GRACE_MS, {
          message: 'Pickup time must be in the future.',
        })
        .transform((value) => new Date(value).toISOString()),
    })
    .refine(
      ({ pickup, drop }) =>
        pickup.latitude !== drop.latitude || pickup.longitude !== drop.longitude,
      { path: ['drop'], message: 'Pickup and drop must be different places.' },
    );
