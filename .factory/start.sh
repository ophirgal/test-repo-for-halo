#!/usr/bin/env bash
# Halo preview: starts the toy React app's dev server on port 5173.
set -euo pipefail
cd "$(dirname "$0")/../toy-react-app"
if [ ! -d node_modules ]; then npm ci --no-audit --no-fund; fi
exec npm run dev
