# Store release checklist

## Pre-flight

- [ ] `flutter test` and `flutter analyze` clean
- [ ] Test accounts pass on iOS, Android, Web (see [TEST_ACCOUNTS.md](TEST_ACCOUNTS.md))
- [ ] App Check enforced ([APP_CHECK_SETUP.md](APP_CHECK_SETUP.md))
- [ ] Firestore rules deployed from [firestore.rules.proposed](../firebase/firestore.rules.proposed)
- [ ] Crashlytics receiving test crash in release build

## Automated release (recommended)

On-demand store uploads via GitHub Actions. Workflow: [`.github/workflows/mobile-release.yml`](../.github/workflows/mobile-release.yml).

### Run a release

```bash
gh workflow run mobile-release.yml \
  -f platform=both \
  -f track=internal \
  -f version_name=1.0.3 \
  -f build_number=2
```

Or: **Actions → Mobile release → Run workflow**.

| Input | Options |
|-------|---------|
| `platform` | `ios`, `android`, `both` |
| `track` | `internal`, `beta`, `production` |
| `version_name` | Optional semver override (defaults to `pubspec.yaml`) |
| `build_number` | Optional integer (must increment for each store upload) |
| `skip_tests` | Emergency bypass only (default `false`) |

**Track mapping:**

| Track | iOS | Android |
|-------|-----|---------|
| `internal` | TestFlight internal group | Play internal track |
| `beta` | TestFlight external testers | Play closed testing (`beta`) |
| `production` | App Store upload (no auto-submit for review) | Play production (`draft`) |

Production-track runs require approval via the GitHub `production` environment.

The workflow runs quality gates (`make format`, `make analyze`, `make test`), builds signed artifacts, uploads via Fastlane, retains AAB/IPA artifacts for 30 days, and uploads Sentry debug symbols.

### One-time GitHub Secrets setup

Configure these in **Settings → Secrets and variables → Actions** (repository secrets):

| Secret | Purpose |
|--------|---------|
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded release keystore (`.jks`) |
| `ANDROID_KEY_ALIAS` | Keystore key alias |
| `ANDROID_KEY_PASSWORD` | Key password |
| `ANDROID_STORE_PASSWORD` | Keystore password |
| `PLAY_STORE_JSON` | Play Console service account JSON (Release Manager role) |
| `APPLE_CERTIFICATE_P12` | Base64-encoded distribution certificate (`.p12`) |
| `APPLE_CERTIFICATE_PASSWORD` | Certificate password |
| `APPLE_PROVISIONING_PROFILE` | Base64-encoded App Store distribution profile |
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect API key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect issuer ID |
| `APP_STORE_CONNECT_API_KEY` | Base64-encoded `.p8` API key contents |
| `SENTRY_AUTH_TOKEN` | Sentry auth token for symbol upload |

**Encode files for secrets:**

```bash
base64 -i upload-keystore.jks | pbcopy          # ANDROID_KEYSTORE_BASE64
base64 -i dist.p12 | pbcopy                      # APPLE_CERTIFICATE_P12
base64 -i Paedia_AppStore.mobileprovision | pbcopy  # APPLE_PROVISIONING_PROFILE
base64 -i AuthKey_XXXXX.p8 | pbcopy              # APP_STORE_CONNECT_API_KEY
```

### GitHub Environments

Create two environments under **Settings → Environments**:

- `mobile-release` — internal and beta track runs (no approval required)
- `production` — production track runs (enable required reviewers)

### Prerequisites outside the repo

- Play Console app for `com.paedia.app` (first upload may require manual Play Console setup once)
- App Store Connect app + distribution certificate and provisioning profile
- Complete [App Check](APP_CHECK_SETUP.md) and Firestore rules deploy before production-track automation

### Local helper

```bash
make release-mobile
```

Prints the `gh workflow run` command template.

## Manual release (fallback)

### iOS (TestFlight)

```bash
flutter build ipa --release
# Upload via Xcode Organizer or altool
```

- Bundle ID: `com.paedia.app`
- Accept Xcode license; `cd ios && pod install` after dependency changes

### Android (Play internal)

```bash
flutter build appbundle --release
```

- Upload to Play Console → Internal testing track
- Create `android/key.properties` locally (see [MOBILE_SETUP.md](MOBILE_SETUP.md))

## Web

```bash
flutter build web --release
```

- Host on existing Paedia web property or Firebase Hosting (not configured in repo yet)

## Version bump

Update `version:` in `pubspec.yaml` before each store submission, or pass `version_name` / `build_number` to the automated workflow (build-time override without committing).

## Post-release

- Monitor Crashlytics for 48h
- Confirm Sentry release `paedia@{version}+{build}` has debug symbols
- Confirm Retool CMS still writes content (read-only client rules unchanged for content collections)
