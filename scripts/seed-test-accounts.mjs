#!/usr/bin/env node
/**
 * Seeds Paedia dev test accounts on production Firebase (Auth + users/{uid}).
 * Safe: creates test users only; no rules or CMS changes.
 *
 * Usage:
 *   node scripts/seed-test-accounts.mjs
 *
 * Requires TEST_ACCOUNT_PASSWORD in .env.test.local or environment.
 */

import { readFileSync, existsSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const root = resolve(__dirname, '..');

const FIREBASE_API_KEY = 'AIzaSyAG0Q65Y9INmCe4EofaOfTVQpnOE8JTcCI';
const PROJECT_ID = 'paedia-fqv6h9';

function loadPassword() {
  if (process.env.TEST_ACCOUNT_PASSWORD) {
    return process.env.TEST_ACCOUNT_PASSWORD;
  }
  const envPath = resolve(root, '.env.test.local');
  if (!existsSync(envPath)) {
    throw new Error(
      'Missing .env.test.local — copy .env.test.example and set TEST_ACCOUNT_PASSWORD',
    );
  }
  const match = readFileSync(envPath, 'utf8').match(
    /^TEST_ACCOUNT_PASSWORD=(.+)$/m,
  );
  if (!match?.[1]) {
    throw new Error('TEST_ACCOUNT_PASSWORD not set in .env.test.local');
  }
  return match[1].trim().replace(/^["']|["']$/g, '');
}

function daysAgo(n) {
  const d = new Date();
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() - n);
  return d.toISOString();
}

const ACCOUNTS = [
  {
    email: 'dev+paedia-active@round-table.co.uk',
    displayName: 'Dev Active User',
    gender: 'Male',
    startDate: daysAgo(30),
    whyStatement: 'Testing active programme flow.',
  },
  {
    email: 'dev+paedia-onboard@round-table.co.uk',
    displayName: 'Dev Onboarding User',
  },
  {
    email: 'dev+paedia-complete@round-table.co.uk',
    displayName: 'Dev Complete User',
    gender: 'Female',
    startDate: daysAgo(100),
    whyStatement: 'Testing post-programme completion.',
  },
  {
    email: 'dev+paedia-group@round-table.co.uk',
    displayName: 'Dev Group User',
    gender: 'Male',
    startDate: daysAgo(4),
    whyStatement: 'Testing community group membership.',
  },
];

const GROUP_ID = 'dev-test-group';
const GROUP_NAME = 'Dev Test Group';

function futureDate(daysFromNow) {
  const d = new Date();
  d.setHours(18, 0, 0, 0);
  d.setDate(d.getDate() + daysFromNow);
  return d.toISOString();
}

async function authRequest(path, body) {
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/${path}?key=${FIREBASE_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    },
  );
  const data = await res.json();
  if (!res.ok) {
    throw new Error(data.error?.message ?? res.statusText);
  }
  return data;
}

async function getIdToken(email, password) {
  try {
    const data = await authRequest('accounts:signUp', {
      email,
      password,
      returnSecureToken: true,
    });
    return { idToken: data.idToken, localId: data.localId, created: true };
  } catch (err) {
    if (!String(err.message).includes('EMAIL_EXISTS')) {
      throw err;
    }
    const data = await authRequest('accounts:signInWithPassword', {
      email,
      password,
      returnSecureToken: true,
    });
    return { idToken: data.idToken, localId: data.localId, created: false };
  }
}

async function patchUserDoc(idToken, uid, profile) {
  const fields = {
    email: { stringValue: profile.email },
    display_name: { stringValue: profile.displayName },
    uid: { stringValue: uid },
    created_time: { timestampValue: new Date().toISOString() },
  };
  if (profile.gender) {
    fields.gender = { stringValue: profile.gender };
  }
  if (profile.startDate) {
    fields.startDate = { timestampValue: profile.startDate };
  }
  if (profile.whyStatement) {
    fields.whyStatement = { stringValue: profile.whyStatement };
  }

  const maskPaths = ['email', 'display_name', 'uid', 'created_time'];
  if (profile.gender) maskPaths.push('gender');
  if (profile.startDate) maskPaths.push('startDate');
  if (profile.whyStatement) maskPaths.push('whyStatement');

  const patchUrl =
    `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}` +
    `/databases/(default)/documents/users/${uid}?` +
    maskPaths.map((p) => `updateMask.fieldPaths=${p}`).join('&');

  const res = await fetch(patchUrl, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields }),
  });

  if (!res.ok) {
    const createUrl =
      `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}` +
      `/databases/(default)/documents/users?documentId=${uid}`;
    const createRes = await fetch(createUrl, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${idToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ fields }),
    });
    if (!createRes.ok) {
      const err = await createRes.json();
      throw new Error(err.error?.message ?? createRes.statusText);
    }
  }
}

async function patchGroupDoc(idToken, memberUids, facilitatorUid) {
  const rolesFields = {};
  for (const uid of memberUids) {
    rolesFields[uid] = {
      stringValue: uid === facilitatorUid ? 'facilitator' : 'member',
    };
  }

  const mainstayFields = {};
  const membersForMainstay = memberUids.filter((uid) => uid !== facilitatorUid);
  if (membersForMainstay.length > 0) {
    mainstayFields[membersForMainstay[0]] = { stringValue: facilitatorUid };
  }

  const fields = {
    groupName: { stringValue: GROUP_NAME },
    usersIDs: {
      arrayValue: {
        values: memberUids.map((uid) => ({ stringValue: uid })),
      },
    },
    roles: { mapValue: { fields: rolesFields } },
    mainstays: { mapValue: { fields: mainstayFields } },
    keyDates: {
      arrayValue: {
        values: [
          {
            mapValue: {
              fields: {
                label: { stringValue: 'Group meetup' },
                date: { timestampValue: futureDate(14) },
              },
            },
          },
          {
            mapValue: {
              fields: {
                label: { stringValue: 'Exit statement night' },
                date: { timestampValue: futureDate(75) },
              },
            },
          },
        ],
      },
    },
  };

  const maskPaths = ['groupName', 'usersIDs', 'roles', 'mainstays', 'keyDates'];
  const patchUrl =
    `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}` +
    `/databases/(default)/documents/groups/${GROUP_ID}?` +
    maskPaths.map((p) => `updateMask.fieldPaths=${p}`).join('&');

  const res = await fetch(patchUrl, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields }),
  });

  if (!res.ok) {
    const createUrl =
      `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}` +
      `/databases/(default)/documents/groups?documentId=${GROUP_ID}`;
    const createRes = await fetch(createUrl, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${idToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ fields }),
    });
    if (!createRes.ok) {
      const err = await createRes.json();
      throw new Error(err.error?.message ?? createRes.statusText);
    }
  }
}

async function main() {
  const password = loadPassword();
  console.log(`Seeding ${ACCOUNTS.length} test accounts on ${PROJECT_ID}…\n`);

  const uidsByEmail = {};

  for (const account of ACCOUNTS) {
    process.stdout.write(`${account.email} … `);
    const { idToken, localId, created } = await getIdToken(
      account.email,
      password,
    );
    await patchUserDoc(idToken, localId, account);
    uidsByEmail[account.email] = localId;
    console.log(created ? 'created' : 'updated');
  }

  const groupMemberEmails = [
    'dev+paedia-group@round-table.co.uk',
    'dev+paedia-onboard@round-table.co.uk',
    'dev+paedia-active@round-table.co.uk',
  ];
  const memberUids = groupMemberEmails
    .map((email) => uidsByEmail[email])
    .filter(Boolean);

  if (memberUids.length > 0) {
    process.stdout.write(`\nSeeding group ${GROUP_ID} … `);
    const { idToken } = await getIdToken(
      'dev+paedia-group@round-table.co.uk',
      password,
    );
    const facilitatorUid = uidsByEmail['dev+paedia-group@round-table.co.uk'];
    await patchGroupDoc(idToken, memberUids, facilitatorUid);
    console.log('done');
  }

  console.log('\nDone. Credentials are in .env.test.local (not committed).');
}

main().catch((err) => {
  console.error('Seed failed:', err.message);
  process.exit(1);
});
