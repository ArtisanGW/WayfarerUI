#!/usr/bin/env bash
# Tests for the offline WMO tools (Python). The addon's Lua tests are tests/run_both.sh.
set -euo pipefail
cd "$(dirname "$0")"
python3 -I test_wmo_floors.py
