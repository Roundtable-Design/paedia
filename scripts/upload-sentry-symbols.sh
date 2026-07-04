#!/usr/bin/env bash
# Upload Flutter debug symbols to Sentry for readable stack traces.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ ! -f sentry.properties ]]; then
  echo "Copy sentry.properties.example to sentry.properties and set auth.token"
  exit 1
fi

flutter pub get
dart run sentry_dart_plugin
