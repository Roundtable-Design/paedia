# Monitoring & analytics

Recommended stack for Paedia (Flutter web + iOS + Android):

| Layer | Tool | Free tier | Role |
|-------|------|-----------|------|
| **Errors & performance** | [Sentry](https://sentry.io) | 5k errors/mo, 5M spans, 5GB logs, 50 replays | Unified crashes, stack traces, release tracking — **including web** |
| **Product analytics** | Firebase Analytics | Free (Google) | Funnels, retention, screen views, custom events |
| **Mobile crashes (backup)** | Firebase Crashlytics | Free | Already wired on iOS/Android |
| **Performance traces** | Firebase Performance | Free | Network / custom traces (already in `pubspec.yaml`) |

## Why not Datadog or New Relic?

Both are excellent for **backend / infra / large teams**, but overkill for a Flutter client app at this stage:

- **Datadog** — free tier is limited (infra-focused); mobile RUM is paid. Better when you run servers, Kubernetes, and need full-stack correlation.
- **New Relic** — generous 100GB/mo free for full platform, but Flutter/mobile setup is heavier and pricing scales with data ingest. Strong choice later if you add a Node/API layer.

**Sentry + Firebase** gives you production-grade client monitoring at **$0** until you outgrow quotas.

## Sentry setup (done via MCP)

- **Org:** roundtable-studio ([de.sentry.io](https://roundtable-studio.sentry.io))
- **Project:** `paedia` (Flutter)
- **DSN:** stored in GitHub Actions secret `SENTRY_DSN` (not in git)

Local run:

```bash
# DSN is in GitHub → Settings → Secrets → SENTRY_DSN, or Sentry → paedia → Client Keys
flutter run -d chrome \
  --dart-define=SENTRY_DSN=<paste-from-sentry-or-gh-secret>
```

Dashboard: https://roundtable-studio.sentry.io/projects/paedia/

For CI/release builds, `SENTRY_DSN` is already in GitHub Actions secrets.

Optional: upload debug symbols for readable stack traces:

```bash
dart run sentry_dart_plugin --help
```

### Verify

Trigger a test error in debug (with DSN set):

```dart
import '/core/monitoring/app_monitoring.dart';
await recordError(Exception('Sentry test'), StackTrace.current);
```

Check the Sentry Issues dashboard within ~30 seconds.

## Firebase Analytics

Enabled automatically after `firebase_analytics` is added. Events logged in code:

| Event | When |
|-------|------|
| `screen_view` | Navigation (via `FirebaseAnalyticsObserver`) |
| `login` / `sign_up` | Auth success |
| `onboarding_complete` | Onboarding finish |
| `pdf_export` | Day PDF shared |
| `tab_selected` | Bottom nav tab change |

View in Firebase Console → Analytics → DebugView (enable debug mode on device).

## Best practices

### Error monitoring

- **Dual report**: Sentry (all platforms) + Crashlytics (mobile backup).
- **No PII in Sentry**: only Firebase Auth uid is attached — never email or statements.
- **Sample rates**: production traces at 15% to stay inside Sentry free tier.
- **Release tags**: Sentry release is `paedia@{version}+{build}` from `pub_info`.

### Product analytics

- Log **outcomes**, not every tap (avoid noise).
- Use consistent event names (`snake_case`).
- Define 3–5 key funnels: sign-up → onboarding → day 1 reflection → day 30 retention.

### Alerts

- Sentry: alert on **new issue** (Slack for immediate attention) plus **Linear** for tracking.
- Firebase: enable Analytics data export to BigQuery only when you need SQL (paid GCP).

## Sentry → Slack (get notified) + Linear (track issues)

**Recommended pattern:** one Sentry issue alert with **two actions** — Slack pings you in real time; Linear keeps a structured backlog you can triage later. You do not need to watch Linear for new bugs if Slack is wired up.

### Current state (roundtable-studio / paedia)

| Rule | ID | What it does |
|------|-----|--------------|
| [Send a notification for high priority issues](https://roundtable-studio.sentry.io/monitors/alerts/632408/) | 632408 | Email to issue owners when a **high-priority** issue is new or regresses |

That default rule does **not** cover every new error and does **not** post to Slack or Linear. Add the rule below (or edit this one) so Paedia production errors reach you.

### 1. Connect Slack in Sentry (one-time, org admin)

1. [Sentry → Settings → Integrations → Slack](https://roundtable-studio.sentry.io/settings/integrations/slack/)
2. **Add Workspace** and authorize your Roundtable Slack.
3. Pick a channel such as `#paedia-alerts` (create the channel first if needed).

### 2. Create the Paedia new-issue alert

1. Open [Create issue alert for paedia](https://roundtable-studio.sentry.io/alerts/rules/paedia/new/issue/).
2. **Set conditions:** *A new issue is created* (optionally add filter: environment equals `production`).
3. **Then add actions** (both on the same rule):
   - **Send a Slack notification** → your workspace → `#paedia-alerts` (or `#engineering`).
   - **Create a Linear issue** → team **Roundtablestudio** → label `sentry` / `bug` if you use them.
4. Name it e.g. `Paedia: new issue → Slack + Linear` and save.

When an error first appears in production, you get a Slack message with a link to Sentry; Linear gets a linked issue automatically (you already enabled Sentry in Linear with auto complete/reopen).

### 3. Optional: Linear → Slack (backup)

If you prefer notifications only from Linear: Linear → **Settings → Integrations → Slack** → subscribe the Paedia project or `sentry` label to the same channel. This is redundant if Sentry already posts to Slack; use it only if you want *all* Linear activity, not just Sentry-sourced issues.

### 4. Email fallback

Sentry → **User Settings → Notifications** → enable email for *Assigned issues* and *Regression issues*. Useful when Slack is quiet.

## Sentry → Linear (auto-create issues)

Sentry posts to Linear via Sentry’s **Linear integration** (OAuth in Sentry), not via the Linear MCP in Cursor. The MCP is for managing Linear from the IDE; the integration runs inside Sentry when alerts fire.

### 1. Connect Linear in Sentry (one-time, org admin)

1. Open [roundtable-studio.sentry.io/settings/integrations/linear/](https://roundtable-studio.sentry.io/settings/integrations/linear/)
2. Click **Install** / **Accept & Install** and authorize your Linear workspace.
3. In Linear: **Settings → Integrations → Sentry** — confirm it shows as enabled.

Use a **public** Linear team (private teams are not supported).

### 2. Alert rule — create a Linear issue on new errors

1. Sentry → **Alerts** → **Create Alert** → **Issues** (or edit an existing rule).
2. Set conditions, e.g.:
   - **A new issue is created**, or
   - **The issue level is equal to** `error` / `fatal`
3. Under **Actions**, add **Notify Integration → Linear** (or **Linear** from the action dropdown).
4. Choose the **Linear team** and defaults (priority, labels such as `bug` / `sentry`).
5. Save the alert.

Each matching Sentry issue will create a linked Linear issue. Completing the Linear issue can auto-resolve the Sentry issue (bi-directional sync).

### 3. Manual linking (optional)

On any Sentry issue → right sidebar **Linked Issues** → **Create Linear issue** or **Link Linear issue**.

### Cursor MCP note

- **Sentry MCP** — query issues/events from Cursor once authenticated in Settings → MCP.
- **Linear MCP** — manage Linear issues from Cursor; does **not** replace the Sentry dashboard integration above. If Linear MCP shows an error in Cursor, re-authenticate under **Settings → MCP → Linear**.

### Security & privacy

- GDPR: document analytics in privacy policy; offer opt-out if required in your jurisdictions.
- Do not send reflection text, group names, or emails to third-party tools.
- Keep App Check enforced before tightening Firestore rules ([APP_CHECK_SETUP.md](APP_CHECK_SETUP.md)).

### When to upgrade

| Signal | Action |
|--------|--------|
| >5k errors/mo | Fix root causes first; then Sentry Team ($26/mo) |
| Need team dashboards | Sentry Team or Firebase + Looker Studio |
| Backend services added | Consider Datadog/New Relic for API latency + logs |
| Product experiments | PostHog (1M events/mo free) or Firebase A/B Testing |

## Environment variables

Add to local `.env` reference (DSN passed via `--dart-define`, not `.env` file):

```
# Sentry — pass at build/run time only
# flutter run --dart-define=SENTRY_DSN=https://...
```

See [.env.example](../.env.example).
