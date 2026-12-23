import { z } from 'zod';

/** `90000 00001` and `+91-9000000001` both become `+919000000001`. Null if invalid. */
export function normalizePhone(input: string, defaultCountryCode: string): string | null {
  const compact = input.replace(/[\s()-]/g, '');
  if (/^\d{10}$/.test(compact)) return defaultCountryCode + compact;
  return /^\+[1-9]\d{9,14}$/.test(compact) ? compact : null;
}

export const phoneSchema = (defaultCountryCode: string) =>
  z.string('Enter a phone number.').transform((value, ctx) => {
    const phone = normalizePhone(value, defaultCountryCode);
    if (phone) return phone;
    ctx.addIssue({ code: 'custom', message: 'Enter a valid phone number.' });
    return z.NEVER;
  });
