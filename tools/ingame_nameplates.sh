#!/usr/bin/env bash
# In-game check of the rupee nameplates, run in the background with no one at the game:
#   1. installs Wayfarer UI and DevTools/Probes/DevWayfarerNameplatesProbe
#   2. reloads; the probe turns Rupee nameplates on, waits for a nameplate (up to
#      10 min), records the nameplates and takes 2 screenshots (long rupee, the
#      row), then puts the settings back (heals and absorbs: tests/run_wowlua.sh)
#   3. removes the probe, reloads again to save the results, prints them
# Usage: tools/ingame_nameplates.sh
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
# The WoW folder is the closest parent folder that holds ThirdParty/ (worktrees too).
wow="$(cd "$repo" && while [ ! -d ThirdParty ] && [ "$PWD" != / ]; do cd ..; done; pwd)"
game="${WOW_GAME_DIR:-/var/mnt/Jeux/Jeux - Installations/World of Warcraft/_forever_}"
addons="$game/Interface/AddOns"
saved="$game/WTF/Account/129527646#1/SavedVariables"
probe_name=DevWayfarerNameplatesProbe
probe="$wow/Development/DevTools/Probes/$probe_name"
# Never left in the game: removed on every exit, and before the reload that saves its results.
trap 'rm -rf "$addons/$probe_name"' EXIT

# Screenshots newer than a time (seconds since the epoch).
shots_since() { find "$game/Screenshots" -maxdepth 1 -type f -newermt "@$1" -printf '%T@ %p\n' 2>/dev/null | sort -n | cut -d' ' -f2-; }

# Results of an earlier finished run would pass for this run's; an unfinished run's
# file keeps the values to put back, so it stays.
grep -q '"done"' "$saved/$probe_name.lua" 2>/dev/null && rm -f "$saved/$probe_name.lua" "$saved/$probe_name.lua.bak"

mkdir -p "$addons/WayfarerUI"
cp "$repo/WayfarerUI.toc" "$addons/WayfarerUI/"
cp -r "$repo/Code" "$addons/WayfarerUI/"
cp -r "$probe" "$addons/"

"$wow/Development/DevTools/game_reload.sh" --auto --test-next --enable="$probe_name" --runner="Wayfarer UI session: nameplates screenshots"
status=$?
[ "$status" -eq 0 ] || { echo "first reload: exit $status"; exit "$status"; }

# The probe starts after the last reload (--enable can reload twice, cutting an earlier start short).
reloaded="$(date +%s)"
for _ in $(seq 1 330); do
    sleep 2
    [ "$(shots_since "$reloaded" | wc -l)" -ge 2 ] && break
done
echo "== screenshots"
shots_since "$reloaded"
sleep 5   # the probe puts the settings back 2 s after its last screenshot (or at 10 min with none)

rm -rf "$addons/$probe_name"
"$wow/Development/DevTools/game_reload.sh" --auto --no-options
status=$?
[ "$status" -eq 0 ] || { echo "second reload: exit $status"; exit "$status"; }

for _ in $(seq 1 15); do
    grep -q '"done"' "$saved/$probe_name.lua" 2>/dev/null && break
    sleep 1
done
echo "== probe results"
cat "$saved/$probe_name.lua"
echo "== WayfarerUI nameplate settings"
grep -n -i 'nameplate\|battleground' "$saved/WayfarerUI.lua"
echo "== errors naming WayfarerUI"
grep -n -i "wayfarerui" "$saved/!BugGrabber.lua" | head -20 || true
