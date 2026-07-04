#!/usr/bin/env node
/**
 * Resets dev test account passwords via Firebase Admin REST API.
 * Uses credentials from `firebase login` (refresh token in configstore).
 *
 * Usage:
 *   node scripts/reset-test-passwords.mjs
 *
 * If refresh fails, run: npx firebase-tools@latest login --reauth
 */

import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const __dirname = dirname(fileURLToPath(import.meta.url));
const root = join(__dirname, '..');
const require = createRequire(import.meta.url);

const PROJECT_ID = 'paedia-fqv6h9';
const TEST_EMAILS = [
  'dev+paedia-active@round-table.co.uk',
  'dev+paedia-onboard@round-table.co.uk',
  'dev+paedia-complete@round-table.co.uk',
  'dev+paedia-group@round-table.co.uk',
];

function loadPassword() {
  if (process.env.TEST_ACCOUNT_PASSWORD) {
    return process.env.TEST_ACCOUNT_PASSWORD;
  }
  const envPath = join(root, '.env.test.local');
  const match = readFileSync(envPath, 'utf8').match(/^TEST_ACCOUNT_PASSWORD=(.+)$/m);
  if (!match?.[1]) {
    throw new Error('TEST_ACCOUNT_PASSWORD not set in .env.test.local');
  }
  return match[1].trim().replace(/^["']|["']$/g, '');
}

function loadFirebaseAuth() {
  try {
    return require('firebase-tools/lib/auth');
  } catch {
    const npxPath = join(
      homedir(),
      '.npm/_npx/ba4f1959e38407b5/node_modules/firebase-tools/lib/auth.js',
    );
    return require(npxPath);
  }
}

async function getFirebaseAccessToken() {
  const configPath = join(homedir(), '.config/configstore/firebase-tools.json');
  const config = JSON.parse(readFileSync(configPath, 'utf8'));
  const refreshToken = config.tokens?.refresh_token;
  if (!refreshToken) {
    throw new Error('Not logged into Firebase CLI — run: npx firebase-tools@latest login');
  }
  const auth = loadFirebaseAuth();
  const tokens = await auth.getAccessToken(refreshToken, config.loginScopes);
  return tokens.access_token;
}

async function adminRequest(accessToken, path, body) {
  const res = await fetch(`https://identitytoolkit.googleapis.com/v1/projects/${PROJECT_ID}/${path}`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  const data = await res.json();
  if (!res.ok) {
    throw new Error(data.error?.message ?? res.statusText);
  }
  return data;
}

async function main() {
  const password = loadPassword();
  const accessToken = await getFirebaseAccessToken();

  console.log(`Resetting passwords for ${TEST_EMAILS.length} test accounts…\n`);

  for (const email of TEST_EMAILS) {
    process.stdout.write(`${email} … `);
    const lookup = await adminRequest(accessToken, 'accounts:lookup', { email: [email] });
    const user = lookup.users?.[0];
    if (!user?.localId) {
      console.log('skipped (not found)');
      continue;
    }
    await adminRequest(accessToken, 'accounts:update', {
      localId: user.localId,
      password,
      returnSecureToken: false,
    });
    console.log('updated');
  }

  console.log('\nDone. Run: node scripts/seed-test-accounts.mjs');
}

main().catch((err) => {
  if (String(err.message).includes('credentials are no longer valid')) {
    console.error('Firebase login expired — run: npx firebase-tools@latest login --reauth');
  } else {
    console.error('Reset failed:', err.message);
  }
  process.exit(1);
});
