#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root/backend"
AZERPG_PROVIDER_MODE=mock pytest tests/test_first_session_smoke.py -q
