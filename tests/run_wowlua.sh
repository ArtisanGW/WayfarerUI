#!/bin/bash
# Runs the tests on the game's own UI in wowlua's emulated client (tests/*.test.wowlua):
# scenes the game can't be put in on demand, such as heals and shields on a nameplate.
# From anywhere: tests/run_wowlua.sh [test name filter]
cd "$(dirname "$0")/.." || exit 1
command -v wowlua >/dev/null || { echo "wowlua not found (wowlua.dev)" >&2; exit 2; }
# wowlua loads the files in wowlua.json's load-order: it must stay the toc's.
toc_files="$(sed -n 's/\\/\//g; /^[^#].*\.lua\s*$/p' WayfarerUI.toc | tr -d '\r')"
manifest_files="$(jq -r '.build["load-order"][]' wowlua.json)"
[ "$toc_files" = "$manifest_files" ] || {
    echo "wowlua.json load-order differs from WayfarerUI.toc:" >&2
    diff <(echo "$toc_files") <(echo "$manifest_files") >&2
    exit 1
}
wowlua test --offline "$@"
