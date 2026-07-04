#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARTIFACTS="$ROOT/artifacts/test-run"
mkdir -p "$ARTIFACTS"

export RUN_ID="${RUN_ID:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}"

if [[ -f "$ROOT/.env.test.local" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env.test.local"
  set +a
fi

cd "$ROOT"

command -v flutter >/dev/null || { echo "flutter not found"; exit 1; }
command -v node >/dev/null || { echo "node not found"; exit 1; }
flutter pub get >/dev/null

set +e

dart format --set-exit-if-changed . >"$ARTIFACTS/format.log" 2>&1
echo "$?" >"$ARTIFACTS/format.exit"

flutter analyze --no-fatal-infos --no-fatal-warnings >"$ARTIFACTS/analyze.log" 2>&1
echo "$?" >"$ARTIFACTS/analyze.exit"

flutter test >"$ARTIFACTS/flutter-test.log" 2>&1
echo "$?" >"$ARTIFACTS/flutter-test.exit"

flutter test test/integration/ >"$ARTIFACTS/integration-test.log" 2>&1
echo "$?" >"$ARTIFACTS/integration-test.exit"

export SENTRY_DSN="${SENTRY_DSN:-}"
export MONITORING_ENV="${MONITORING_ENV:-test}"
(
  cd e2e
  npm ci --silent
  npx playwright install chromium
  npx playwright test
) >"$ARTIFACTS/e2e.log" 2>&1
echo "$?" >"$ARTIFACTS/e2e.exit"

set -e

node "$ROOT/scripts/collect-test-failures.mjs"
