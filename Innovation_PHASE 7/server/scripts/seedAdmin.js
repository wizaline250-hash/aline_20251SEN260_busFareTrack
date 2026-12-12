// Creates (or promotes) the first ADMIN account. Run: npm run seed:admin
import readline from 'node:readline/promises';
import bcrypt from 'bcryptjs';
import { initPools, closePools, execute } from '../src/db.js';

let [, , fullName, emailRaw, password] = process.argv;

// On Windows npm can drop the quotes, so unless exactly 3 arguments arrive we ask instead
if (process.argv.length !== 5) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  fullName = (await rl.question('Full name: ')).trim();
  emailRaw = (await rl.question('Email: ')).trim();
  password = (await rl.question('Password (8-72 characters, a letter and a number): ')).trim();
  rl.close();
}

const email = (emailRaw || '').trim().toLowerCase();
if (!fullName || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
  console.error('Enter a full name and a valid email.');
  process.exit(1);
}
if (!password || password.length < 8 || password.length > 72 || !/[A-Za-z]/.test(password) || !/\d/.test(password)) {
  console.error('Password must be 8-72 characters with at least one letter and one number.');
  process.exit(1);
}

await initPools();
try {
  const hash = await bcrypt.hash(password, 12);
  await execute('admin',
    `MERGE INTO app_users u USING (SELECT :e AS email FROM dual) s ON (u.email = s.email)
     WHEN MATCHED THEN UPDATE SET u.role = 'ADMIN', u.password_hash = :h, u.full_name = :n, u.is_active = 'Y'
     WHEN NOT MATCHED THEN INSERT (full_name, email, password_hash, role) VALUES (:n, :e, :h, 'ADMIN')`,
    { e: email, h: hash, n: fullName.trim() });
  console.log(`Admin account ready: ${email}`);
} finally {
  await closePools();
}