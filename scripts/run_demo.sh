#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
backend_pid=""
cleanup() { if [[ -n "$backend_pid" ]]; then kill "$backend_pid" 2>/dev/null || true; fi; }
trap cleanup EXIT INT TERM
cd "$repo_root/backend"
AZERPG_PROVIDER_MODE=mock uvicorn app.main:create_app --factory --host "${AZERPG_HOST:-127.0.0.1}" --port "${AZERPG_PORT:-8000}" &
backend_pid=$!
for _ in {1..50}; do
  if curl --fail --silent "http://${AZERPG_HOST:-127.0.0.1}:${AZERPG_PORT:-8000}/api/v1/health" >/dev/null; then break; fi
  sleep 0.1
done
cd "$repo_root/client"
flutter run -d chrome --web-port "${AZERPG_WEB_PORT:-8080}" --dart-define=AZERPG_PROVIDER_MODE=backend --dart-define=AZERPG_API_URL="http://${AZERPG_HOST:-127.0.0.1}:${AZERPG_PORT:-8000}"
