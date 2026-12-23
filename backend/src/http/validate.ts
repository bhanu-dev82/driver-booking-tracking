import type { ZodType } from 'zod';
import { ApiError } from './api-error.js';

/** Returns the typed value, or throws a 400 that names each invalid field. */
export function validate<T>(schema: ZodType<T>, input: unknown): T {
  const result = schema.safeParse(input);
  if (result.success) return result.data;

  throw new ApiError(
    400,
    'validation_failed',
    'Some fields are missing or invalid.',
    result.error.issues.map((issue) => ({
      field: issue.path.join('.'),
      message: issue.message,
    })),
  );
}
