#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEPLOY_DIR="$ROOT/.vercel-deploy"
rm -rf "$DEPLOY_DIR"
mkdir -p "$DEPLOY_DIR"
cp -R "$ROOT/build/web/." "$DEPLOY_DIR/"
cp -R "$ROOT/api" "$DEPLOY_DIR/api"
cat > "$DEPLOY_DIR/vercel.json" <<'EOF'
{
  "rewrites": [
    { "source": "/((?!api/).*)", "destination": "/index.html" }
  ]
}
EOF
cd "$DEPLOY_DIR"
vercel deploy --prod --yes "$@"
