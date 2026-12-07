#!/usr/bin/env bash
# A battle over ENet on loopback: one server and two clients, three Godot processes, the real scene in each.
# No Thicket server or lobby: this proves the game's RPCs; the lobby and S2P hosting are the SDK's.
#   GODOT=/path/to/godot tests/net_test.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
WORK=$(mktemp -d -t engage-net.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
rsync -a --exclude .git --exclude .godot --exclude legacy-qt "$HERE/" "$WORK/"
sed -i 's/^config\/name=.*/config\/name="engage-net-test"/' "$WORK/project.godot"
(cd "$WORK" && timeout 300 "$GODOT" --headless --import --path . >/dev/null 2>&1 || true)
PORT=${PORT:-47613}
run() { (cd "$WORK" && ROLE=$1 PORT=$PORT timeout 90 "$GODOT" --headless --path . -s tests/net_play.gd 2>&1 || true); }
run server > "$WORK/server.log" &
sleep 2
run client > "$WORK/a.log" &
run client > "$WORK/b.log" &
wait
out=$(cat "$WORK/server.log" "$WORK/a.log" "$WORK/b.log")
grep -E "^(PASS|FAIL)|SCRIPT ERROR" <<<"$out" || true
results=$(grep "^RESULT" <<<"$out" | sort | tr '\n' ' ')
echo "results: $results"
fail=0
grep -qE "^FAIL|SCRIPT ERROR" <<<"$out" && fail=1
[ "$results" = "RESULT Defeat RESULT Victory " ] || fail=1
echo "SUMMARY  engage net $([ $fail = 0 ] && echo 0 || echo 1) failed"
exit $fail
