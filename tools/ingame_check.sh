#!/usr/bin/env bash
# In-game check, run in the background with no one at the game:
#   1. installs Wayfarer UI and DevTools/Probes/DevWayfarerUIProbe
#   2. reloads; the probe records the hearts, the player frame and the
#      purse, and takes a screenshot
#   3. removes the probe, reloads again to save the results, prints them
# Usage: tools/ingame_check.sh
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
wow="$(cd "$repo/../.." && pwd)"
game="${WOW_GAME_DIR:-/var/mnt/Jeux/Jeux - Installations/World of Warcraft/_forever_}"
addons="$game/Interface/AddOns"
saved="$game/WTF/Account/129527646#1/SavedVariables"
probe="$wow/Development/DevTools/Probes/DevWayfarerUIProbe"
# Never left in the game: removed on every exit, and before the reload that saves its results
# (the game saves a loaded addon's settings with its folder gone; it then doesn't load again).
trap 'rm -rf "$addons/DevWayfarerUIProbe"' EXIT

newest_shot() { find "$game/Screenshots" -maxdepth 1 -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-; }

# Results of an earlier run would pass for this run's.
rm -f "$saved/DevWayfarerUIProbe.lua" "$saved/DevWayfarerUIProbe.lua.bak"

mkdir -p "$addons/WayfarerUI"
cp "$repo/WayfarerUI.toc" "$addons/WayfarerUI/"
cp -r "$repo/Code" "$addons/WayfarerUI/"
cp -r "$probe" "$addons/"

before="$(newest_shot)"
# --enable: the probe is off for a character that never ran it (an addon list is per character);
# game_reload.sh then reloads twice, the second one loading it.
"$wow/Development/DevTools/game_reload.sh" --auto --test-next --enable=DevWayfarerUIProbe --runner="Wayfarer UI session: hearts screenshot"
status=$?
[ "$status" -eq 0 ] || { echo "first reload: exit $status"; exit "$status"; }

for _ in $(seq 1 60); do
    sleep 2
    shot="$(newest_shot)"
    [ -n "$shot" ] && [ "$shot" != "$before" ] && break
done
[ "$shot" != "$before" ] && echo "screenshot: $shot" || echo "no new screenshot"
sleep 3   # the probe marks itself done 2 s after its screenshot

rm -rf "$addons/DevWayfarerUIProbe"
"$wow/Development/DevTools/game_reload.sh" --auto --no-options
status=$?
[ "$status" -eq 0 ] || { echo "second reload: exit $status"; exit "$status"; }

# The game can finish writing the file a moment after the reload is seen.
for _ in $(seq 1 15); do
    grep -q '"done"' "$saved/DevWayfarerUIProbe.lua" 2>/dev/null && break
    sleep 1
done
echo "== probe results"
cat "$saved/DevWayfarerUIProbe.lua"
echo "== WayfarerUI saved variables"
cat "$saved/WayfarerUI.lua"
echo "== errors naming WayfarerUI"
grep -n -i "wayfarerui" "$saved/!BugGrabber.lua" | head -20 || true
