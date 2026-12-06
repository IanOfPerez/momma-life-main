/**
 * Set a shared demo password on seeded Auth users (Admin SDK).
 *
 * Dummy seed emails cannot receive password-reset mail. This writes the
 * password hash directly. The real admin (PRESERVED_ADMIN_EMAIL) is never
 * updated — even if it appears in the list.
 *
 * Usage (from firebase/functions):
 *   npm run set-passwords
 *   npm run set-passwords -- --password 'OtherPass123!'
 *
 * Requires scripts/serviceAccount.json (same key as the seed).
 */
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import * as fs from 'fs';
import * as path from 'path';

const PRESERVED_ADMIN_EMAIL = 'rodriguezdanielalollete@gmail.com';

const SEEDED_EMAILS = [
  ...Array.from({ length: 12 }, (_, i) => `patient${i + 1}@test.mommalife.app`),
  'midwife@test.mommalife.app',
  'admin@test.mommalife.app',
];

const args = process.argv.slice(2);
function pick(list: string[], flag: string, fallback: string): string {
  const i = list.indexOf(flag);
  if (i >= 0 && list[i + 1]) return list[i + 1];
  return fallback;
}

const password = pick(args, '--password', process.env.SEED_PASSWORD ?? 'MommaLife2026!');

if (password.length < 6) {
  console.error('[set-passwords] password must be at least 6 characters');
  process.exit(1);
}

const serviceAccountPath = path.resolve(__dirname, 'serviceAccount.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    '[set-passwords] Missing serviceAccount.json. Save a service-account key as' +
      ' firebase/functions/scripts/serviceAccount.json',
  );
  process.exit(1);
}

initializeApp({ credential: cert(serviceAccountPath) });
const auth = getAuth();

function isPreservedAdmin(email: string): boolean {
  return email.toLowerCase() === PRESERVED_ADMIN_EMAIL.toLowerCase();
}

async function main(): Promise<void> {
  let updated = 0;
  let skipped = 0;
  let missing = 0;

  for (const email of SEEDED_EMAILS) {
    if (isPreservedAdmin(email)) {
      console.log(`[skip] preserved admin ${email}`);
      skipped += 1;
      continue;
    }
    try {
      const user = await auth.getUserByEmail(email);
      if (user.email && isPreservedAdmin(user.email)) {
        console.log(`[skip] preserved admin ${user.email}`);
        skipped += 1;
        continue;
      }
      await auth.updateUser(user.uid, { password });
      console.log(`[ok] ${email} (${user.uid})`);
      updated += 1;
    } catch (err) {
      const code = (err as { code?: string }).code;
      if (code === 'auth/user-not-found') {
        console.log(`[missing] ${email}`);
        missing += 1;
      } else {
        throw err;
      }
    }
  }

  console.log(`[set-passwords] updated=${updated} skipped=${skipped} missing=${missing}`);
}

main().catch((err) => {
  console.error('[set-passwords] failed', err);
  process.exit(1);
});
