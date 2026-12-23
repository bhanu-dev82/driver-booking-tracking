import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().int().positive().default(3000),
  DATABASE_PATH: z.string().min(1).default('./data/app.db'),
  DEFAULT_COUNTRY_CODE: z
    .string()
    .regex(/^\+\d{1,3}$/)
    .default('+91'),
});

export interface Config {
  port: number;
  databasePath: string;
  defaultCountryCode: string;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  const parsed = envSchema.parse(env);
  return {
    port: parsed.PORT,
    databasePath: parsed.DATABASE_PATH,
    defaultCountryCode: parsed.DEFAULT_COUNTRY_CODE,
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
