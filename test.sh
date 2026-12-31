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
cat > "$dir/bin/curl" <<'S'
#!/bin/bash
echo called >> "$FAKE/curl"
[ -e "$FAKE/release" ] || exit 22
while [ $# -gt 0 ]; do [ "$1" = -o ] && cp "$FAKE/release" "$2"; shift; done
S
chmod +x "$dir"/bin/*; export PATH="$dir/bin:$PATH"
source="$(cd "$(dirname "$0")" && pwd)/awake"; failed=0
mkdir "$dir/installed"; awake="$dir/installed/awake"; cp "$source" "$awake"; export AWAKE_NO_UPDATE=1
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

release() { sed "s/^VERSION=.*/VERSION=$1/" "$source" > "$dir/release"; }
same() { cmp -s "$awake" "$source"; }
check() { if "${@:2}"; then echo "ok    $1"; else echo "FAIL  $1"; failed=1; fi; }
expect "Could not" "$awake" update
release 0.0.1; expect "up to date" "$awake" update; check "an older version is not installed" same
echo "<html>not found</html>" > "$dir/release"; expect "Could not" "$awake" update; check "something else is not installed" same
release 99.0.0; echo 'if' >> "$dir/release"; expect "Could not" "$awake" update; check "a broken version is not installed" same
release 99.0.0; expect "99.0.0" "$awake" update; expect "awake 99.0.0" "$awake" version; expect "awake OFF" "$awake" status
check "nothing is left behind" [ "$(ls "$dir/installed")" = awake ]

cp "$source" "$awake"; rm "$dir/curl"; "$awake" >/dev/null; sleep 0.5; check "no update when turned off" [ ! -e "$dir/curl" ]
unset AWAKE_NO_UPDATE
"$awake" >/dev/null; for _ in 1 2 3 4 5 6 7 8 9 10; do sleep 0.3; same || break; done; expect "awake 99.0.0" "$awake" version
"$awake" >/dev/null; "$awake" >/dev/null; sleep 0.5; check "once a day" [ "$(wc -l < "$dir/curl")" -eq 1 ]
mkdir "$dir/installed/.git"; cp "$source" "$awake"; rm -rf "$AWAKE_STATE_DIR/update" "$dir/curl"; "$awake" >/dev/null; sleep 0.5; check "never in a copy of the repository" [ ! -e "$dir/curl" ]
export AWAKE_NO_UPDATE=1
exit $failed
