#!/usr/bin/env bash
# Fetch gitignored Firebase config files for local iOS/Android builds.
# Requires: npx, Firebase project access (firebase login once).

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="${FIREBASE_PROJECT:-paedia-fqv6h9}"

if ! npx firebase-tools@latest login:list 2>/dev/null | grep -q '@'; then
  echo "Not logged in to Firebase. Run:"
  echo "  npx firebase-tools@latest login"
  exit 1
fi

echo "Fetching iOS config for project ${PROJECT}..."
npx firebase-tools@latest apps:sdkconfig IOS \
  --project "$PROJECT" \
  > "$ROOT/ios/Runner/GoogleService-Info.plist"

echo "Fetching Android config for project ${PROJECT}..."
npx firebase-tools@latest apps:sdkconfig ANDROID \
  --project "$PROJECT" \
  > "$ROOT/android/app/google-services.json"

echo "Done:"
echo "  ios/Runner/GoogleService-Info.plist"
echo "  android/app/google-services.json"
