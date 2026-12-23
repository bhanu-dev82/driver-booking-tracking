import { loadConfig, loadEnvFile } from '../config.js';
import { openDatabase, runMigrations } from './database.js';
import { demoDrivers, seedDrivers } from './demo-drivers.js';

loadEnvFile();
const { databasePath } = loadConfig();
const db = openDatabase(databasePath);
runMigrations(db);
const added = seedDrivers(db);
db.close();

console.log(`Added ${added} driver(s). Demo sign-in numbers:`);
for (const driver of demoDrivers) {
  console.log(`  ${driver.phone}  ${driver.name}  ${driver.vehicleNumber}`);
}
