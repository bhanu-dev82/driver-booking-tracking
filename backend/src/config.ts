import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().int().positive().default(3000),
  DATABASE_PATH: z.string().min(1).default('./data/app.db'),
  DEFAULT_COUNTRY_CODE: z
    .string()
    .regex(/^\+\d{1,3}$/)
    .default('+91'),
  OTP_TTL_SECONDS: z.coerce.number().int().positive().default(300),
  OTP_RESEND_SECONDS: z.coerce.number().int().nonnegative().default(30),
  OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  SESSION_TTL_HOURS: z.coerce.number().int().positive().default(168),
});

export interface Config {
  port: number;
  databasePath: string;
  defaultCountryCode: string;
  otpTtlSeconds: number;
  otpResendSeconds: number;
  otpMaxAttempts: number;
  sessionTtlHours: number;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  const parsed = envSchema.parse(env);
  return {
    port: parsed.PORT,
    databasePath: parsed.DATABASE_PATH,
    defaultCountryCode: parsed.DEFAULT_COUNTRY_CODE,
    otpTtlSeconds: parsed.OTP_TTL_SECONDS,
    otpResendSeconds: parsed.OTP_RESEND_SECONDS,
    otpMaxAttempts: parsed.OTP_MAX_ATTEMPTS,
    sessionTtlHours: parsed.SESSION_TTL_HOURS,
  };
}

/** Reads `.env` when there is one. Real environment variables win over it. */
export function loadEnvFile(): void {
  try {
    process.loadEnvFile();
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== 'ENOENT') throw error;
  }
}
