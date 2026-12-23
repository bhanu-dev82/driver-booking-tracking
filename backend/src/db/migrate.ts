import { loadConfig, loadEnvFile } from '../config.js';
import { openDatabase, runMigrations } from './database.js';

loadEnvFile();
const { databasePath } = loadConfig();
const db = openDatabase(databasePath);
const applied = runMigrations(db);
db.close();

console.log(applied.length ? `Applied: ${applied.join(', ')}` : 'Database is up to date.');
