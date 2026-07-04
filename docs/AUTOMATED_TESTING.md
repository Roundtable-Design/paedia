# Automated testing and fix loop

Local automated testing with Sentry bug reporting and Cursor agent auto-fix.

> **Follow-up setup (optional):** see [AUTOMATED_TESTING_TODO.md](AUTOMATED_TESTING_TODO.md) for remaining one-time tasks. Nothing there blocks `make ci` or feature work.

## Prerequisites

- Flutter stable, Node 18+
- [Cursor CLI](https://cursor.com/docs/cli/overview): `curl https://cursor.com/install -fsS | bash` then `agent auth`
- Optional: Sentry + Linear MCP plugins in Cursor Settings

## One-time setup

**Automated (recommended):**

```bash
# 1. Sentry API token (Settings → Account → Auth Tokens → project:read, project:write)
cp .env.sentry.local.example .env.sentry.local
# Edit: SENTRY_AUTH_TOKEN=sntryu_...

# 2. Run full setup (DSN, GitHub secrets, test accounts, Sentry alert, Cursor CLI)
make setup-automation

# 3. Cursor agent login (for make fix-loop)
agent login
```

**Manual fallback** if setup partially fails:

```bash
flutter pub get
cd e2e && npm ci && npx playwright install chromium

cp .env.test.example .env.test.local
# TEST_ACCOUNT_PASSWORD=...  (must match Firebase Auth for dev test users)
# SENTRY_DSN=...             (from Sentry → paedia → Client Keys)

node scripts/seed-test-accounts.mjs
```

If seed fails with `INVALID_LOGIN_CREDENTIALS`, reset each dev test user password in [Firebase Console → Authentication](https://console.firebase.google.com/project/paedia-fqv6h9/authentication/users) to match `TEST_ACCOUNT_PASSWORD` in `.env.test.local`, then re-run the seed script.

### GitHub secrets (for CI)

| Secret | Used by |
|--------|---------|
| `TEST_ACCOUNT_PASSWORD` | E2E auth test (`e2e/tests/auth.spec.ts`) |
| `SENTRY_DSN` | E2E runtime + Playwright Sentry reporter |
| `CURSOR_API_KEY` | Optional — `.github/workflows/cursor-autofix.yml` |

### Dashboard setup (one-time, external)

1. **Sentry** → Alerts → rule on `environment:test` → Linear or email
2. **Sentry** → Integrations → Linear (see [MONITORING.md](MONITORING.md))
3. **Cursor** → Marketplace → install Sentry + Linear MCP plugins
4. **GitHub** → enable Bugbot on repo; add `.cursor/BUGBOT.md` standards
5. **Cursor** → Automations → clone “Investigate Sentry issues” template (optional)
6. **Sentry symbols** — `cp sentry.properties.example sentry.properties`, set `auth.token`, then `make upload-symbols` after release builds

## Commands

| Command | What it runs |
|---------|----------------|
| `make ci` | format + analyze + unit tests + integration_test |
| `make ci-full` | full suite with artifacts (`run-full-tests.sh`) |
| `make e2e` | Playwright smoke + auth (auth skips without password) |
| `make integration-test` | `integration_test/` only |
| `make upload-symbols` | Upload debug symbols to Sentry |
| `make fix-loop` | Full suite → Cursor agent fix → re-run (max 5 iterations) |
| `make setup-automation` | One-shot: DSN, secrets, seed, Sentry alert, Cursor CLI |

## Test layout

| Layer | Location |
|-------|----------|
| Unit/widget | `test/` — use `test/helpers/test_app.dart` (`pumpPaediaWidget`) |
| Firestore mocks | `test/helpers/fake_firestore_test.dart` (`fake_cloud_firestore`) |
| Integration | `test/integration/app_smoke_test.dart` |
| E2E web | `e2e/tests/smoke.spec.ts`, `e2e/tests/auth.spec.ts` |

## Artifacts

After a failed `make ci-full`, see `artifacts/test-run/`:

- `report.json` — unified failure manifest for the fix agent
- `flutter-test.log`, `integration-test.log`, `e2e.log` — step logs
- `e2e-results.xml` — JUnit from Playwright

## Fix loop

```bash
make fix-loop
```

1. Runs `scripts/run-full-tests.sh`
2. On failure, builds a prompt from `report.json`
3. Invokes `agent -p --force -w fix-<id>` in an isolated worktree
4. Re-runs until green or max iterations (default 5)

## Sentry reporting

| Source | Channel |
|--------|---------|
| Runtime app errors during e2e | Flutter SDK (`MONITORING_ENV=test`) |
| Playwright assertion failures | `e2e/reporters/sentry-reporter.ts` |
| Feature catch blocks | `reportUserFacingError` → Sentry |

## When to intervene

- **Iteration cap reached** — agent could not fix within 5 attempts
- **Visual snapshot drift** — set `UPDATE_SNAPSHOTS=1` intentionally
- **Auth e2e skipped** — set `TEST_ACCOUNT_PASSWORD` and seed test accounts

## Cursor project files

- [AGENTS.md](../AGENTS.md) — agent conventions
- `.cursor/rules/` — fix-loop and safety rules
- `.cursor/agents/verifier.md` — readonly verification subagent
- `.cursor/mcp.json` — MCP placeholder (install plugins in IDE)
