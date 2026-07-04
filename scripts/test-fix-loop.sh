#!/usr/bin/env bash
# Run tests; on failure invoke Cursor agent to fix and re-run (max iterations).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAX_ITERATIONS="${MAX_ITERATIONS:-5}"
RUN_ID=$(date +%Y%m%d-%H%M%S)

cd "$ROOT"

if [[ -f "$ROOT/.env.test.local" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env.test.local"
  set +a
fi

if ! command -v agent >/dev/null 2>&1; then
  echo "Cursor CLI (agent) not found. Install: curl https://cursor.com/install -fsS | bash"
  echo "Then run: agent auth"
  echo ""
  echo "Running tests only (no auto-fix)..."
  "$ROOT/scripts/run-full-tests.sh"
  exit $?
fi

for ((i = 1; i <= MAX_ITERATIONS; i++)); do
  echo "=== Fix loop iteration $i / $MAX_ITERATIONS ==="

  if "$ROOT/scripts/run-full-tests.sh"; then
    echo "All tests passed on iteration $i."
    exit 0
  fi

  PROMPT_FILE="$ROOT/artifacts/test-run/fix-prompt-${RUN_ID}.md"
  "$ROOT/scripts/build-fix-prompt.sh" > "$PROMPT_FILE"

  echo "Invoking Cursor agent (worktree: fix-${RUN_ID}-${i})..."
  agent -p --force --trust \
    --workspace "$ROOT" \
    -w "fix-${RUN_ID}-${i}" \
    "$(cat "$PROMPT_FILE")" || {
    echo "Agent exited with error on iteration $i"
  }

  if [[ -z "$(git status --porcelain 2>/dev/null)" ]]; then
    echo "No file changes after agent run — stopping loop."
    exit 1
  fi
done

echo "Max iterations ($MAX_ITERATIONS) reached. See artifacts/test-run/"
exit 1
