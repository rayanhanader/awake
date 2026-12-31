#!/bin/bash
# Tries awake with stand-ins for sudo, pmset and caffeinate: the sleep of this Mac is never touched.
set -u
dir=$(mktemp -d); export AWAKE_STATE_DIR="$dir/state" FAKE="$dir"; mkdir "$dir/bin"; echo 0 > "$dir/disabled"
cat > "$dir/bin/sudo" <<'S'
#!/bin/bash
[ -e "$FAKE/refuse" ] && exit 1
exec "$@"
S
cat > "$dir/bin/pmset" <<'S'
#!/bin/bash
case "$*" in
  "-a disablesleep "*) echo "$3" > "$FAKE/disabled" ;;
  "-g batt") cat "$FAKE/power" 2>/dev/null || echo "Now drawing from 'AC Power'" ;;
  "-g") echo " SleepDisabled		$(cat "$FAKE/disabled")" ;;
esac
S
cat > "$dir/bin/caffeinate" <<'S'
#!/bin/bash
sleep 60 & trap 'kill $!; exit' TERM; wait
S
chmod +x "$dir"/bin/*; export PATH="$dir/bin:$PATH"
awake="$(cd "$(dirname "$0")" && pwd)/awake"; failed=0
trap '"$awake" off >/dev/null; rm -rf "$dir"' EXIT
expect() { local out; out=$("${@:2}" 2>&1); case "$out" in *"$1"*) echo "ok    $1";; *) echo "FAIL  wanted: $1 / got: $out"; failed=1;; esac; }

expect "awake OFF" "$awake" status
expect "awake ON" "$awake" on
expect "awake ON (caffeinate PID" "$awake" status
pid=$(cat "$AWAKE_STATE_DIR/caffeinate.pid"); "$awake" on >/dev/null
[ "$pid" = "$(cat "$AWAKE_STATE_DIR/caffeinate.pid")" ] && echo "ok    twice on, one caffeinate" || { echo "FAIL  two caffeinate"; failed=1; }
echo "Now drawing from 'Battery Power'" > "$dir/power"; expect "On battery" "$awake" status; rm "$dir/power"
touch "$dir/refuse"; expect "the Mac stays awake" "$awake" off; expect "awake ON" "$awake" status; rm "$dir/refuse"
kill "$pid"; sleep 0.3; expect "PARTIAL: sleep is off" "$awake" status
expect "normal sleep is back" "$awake" off
expect "awake OFF" "$awake" status
touch "$dir/refuse"; expect "nothing was turned on" "$awake" on; rm "$dir/refuse"
expect "Usage" "$awake" nonsense
exit $failed
