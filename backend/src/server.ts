import { createApp } from './app.js';
import { loadConfig, loadEnvFile } from './config.js';
import { openDatabase, runMigrations } from './db/database.js';

loadEnvFile();
const config = loadConfig();
const db = openDatabase(config.databasePath);
runMigrations(db);

const driverCount = db.prepare<[], number>('SELECT COUNT(*) FROM drivers').pluck().get();
if (driverCount === 0) {
  console.warn('There are no drivers yet. Run "npm run seed" to add the demo accounts.');
}

// Stands in for an SMS provider, as the assignment allows.
const sendOtp = (phone: string, code: string) => console.log(`[OTP] ${phone} -> ${code}`);

const server = createApp({ db, config, sendOtp }).listen(config.port, (error?: Error) => {
  if (error) throw error;
  console.log(`API listening on http://localhost:${config.port}`);
});

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.on(signal, () => {
    server.close(() => {
      db.close();
      process.exit(0);
    });
    server.closeAllConnections();
  });
}
