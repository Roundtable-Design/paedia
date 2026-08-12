/**
 * One-off admin seed for groups/dev-test-group (bypasses client Firestore rules).
 * Requires: gcloud auth application-default login (or GOOGLE_APPLICATION_CREDENTIALS).
 *
 *   node scripts/seed-test-group-admin.mjs
 */
import { createRequire } from 'node:module';
import { readFileSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const require = createRequire(import.meta.url);
const admin = require('../firebase/functions/node_modules/firebase-admin');

const __dirname = dirname(fileURLToPath(import.meta.url));
const root = resolve(__dirname, '..');
const PROJECT_ID = 'paedia-fqv6h9';
const GROUP_ID = 'dev-test-group';
const GROUP_NAME = 'Dev test group';
const FIREBASE_API_KEY = 'AIzaSyAG0Q65Y9INmCe4EofaOfTVQpnOE8JTcCI';

function loadPassword() {
  if (process.env.TEST_ACCOUNT_PASSWORD) {
    return process.env.TEST_ACCOUNT_PASSWORD;
  }
  const envPath = join(root, '.env.test.local');
  if (!existsSync(envPath)) {
    throw new Error('Missing .env.test.local with TEST_ACCOUNT_PASSWORD');
  }
  const raw = readFileSync(envPath, 'utf8');
  const match = raw.match(/^TEST_ACCOUNT_PASSWORD=(.+)$/m);
  if (!match) throw new Error('TEST_ACCOUNT_PASSWORD missing in .env.test.local');
  return match[1].trim().replace(/^["']|["']$/g, '');
}

function futureDate(daysFromNow) {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + daysFromNow);
  return d.toISOString();
}

const ACCOUNTS = [
  'dev+paedia-group@round-table.co.uk',
  'dev+paedia-onboard@round-table.co.uk',
  'dev+paedia-active@round-table.co.uk',
];

async function getUid(email, password) {
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${FIREBASE_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    },
  );
  const data = await res.json();
  if (!res.ok) throw new Error(data.error?.message ?? res.statusText);
  return data.localId;
}

async function main() {
  admin.initializeApp({ projectId: PROJECT_ID });
  const db = admin.firestore();
  const password = loadPassword();

  const memberUids = [];
  for (const email of ACCOUNTS) {
    process.stdout.write(`${email} … `);
    const uid = await getUid(email, password);
    memberUids.push(uid);
    console.log(uid.slice(0, 8));
  }

  await db.doc(`groups/${GROUP_ID}`).set({
    groupName: GROUP_NAME,
    usersIDs: memberUids,
    keyDates: [
      { label: 'Group meetup', date: admin.firestore.Timestamp.fromDate(new Date(futureDate(14))) },
      { label: 'Exit statement night', date: admin.firestore.Timestamp.fromDate(new Date(futureDate(75))) },
    ],
  });

  console.log(`\nCreated/updated groups/${GROUP_ID} with ${memberUids.length} members.`);
}

main().catch((err) => {
  console.error('Admin seed failed:', err.message);
  process.exit(1);
});
