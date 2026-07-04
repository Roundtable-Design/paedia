# Automated testing & fix loop — follow-up TODO

The initiative is **implemented in the repo**. Nothing here blocks day-to-day feature work — `make ci` (format, analyze, unit + integration tests) already passes.

These items complete the **full** local/CI loop (`make ci-full`, auth e2e, Sentry alerts, CI autofix). Pick them up when you want the end-to-end automation finished.

## Test accounts & e2e

- [ ] Re-auth Firebase CLI and reset dev test passwords to match `.env.test.local`:
  ```bash
  npx firebase-tools@latest login --reauth
  node scripts/reset-test-passwords.mjs
  node scripts/seed-test-accounts.mjs
  ```
- [ ] Confirm full suite is green: `make ci-full`
- [ ] (Optional) Smoke-test the fix loop once: `make fix-loop`

## Sentry (symbols + test-environment alerts)

- [ ] Create a Sentry user auth token ([Settings → Auth Tokens](https://sentry.io/settings/account/api-auth-tokens/)) with scopes: `project:read`, `project:write`, `org:read`
- [ ] Save token to `.env.sentry.local` (copy from `.env.sentry.local.example`)
- [ ] Run `make setup-automation` — creates `sentry.properties`, alert rule **“Paedia test environment issues”** (`environment=test`), and syncs `SENTRY_AUTH_TOKEN` to GitHub
- [ ] (Optional) Remove leftover `mcp-probe-test` DSN/key in Sentry if you don't need it

## CI & dashboards (all optional)

- [ ] Add `CURSOR_API_KEY` GitHub secret for `.github/workflows/cursor-autofix.yml` (CI-side auto-fix)
- [ ] Enable **Bugbot** on the GitHub repo; standards are in `.cursor/BUGBOT.md`
- [ ] Sentry → Integrations → **Linear** (see [MONITORING.md](MONITORING.md))
- [ ] Sentry → Alerts — verify test-environment rule emails or routes to Linear
- [ ] Cursor → Automations → clone “Investigate Sentry issues” template (optional)

## Reference

- Setup guide: [AUTOMATED_TESTING.md](AUTOMATED_TESTING.md)
- Test account passwords: [TEST_ACCOUNTS.md](TEST_ACCOUNTS.md)
