#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export XDG_CONFIG_HOME="$work/config"
export REPOTRUCK_TEST_LOG="$work/probes.log"
export PATH="$work/bin:/usr/bin:/bin"
selection="$XDG_CONFIG_HOME/repotruck-omarchy/executable"
custom="$work/custom launcher"
replacement="$work/replacement launcher"

mkdir -p -- "$work/bin" "${selection%/*}"
cat > "$work/bin/repotruck" <<'LAUNCHER'
#!/bin/bash
printf '%s\n' "$0" >> "$REPOTRUCK_TEST_LOG"
[[ "$*" == --version ]] && printf '1.5.0\n'
LAUNCHER
cp -- "$work/bin/repotruck" "$custom"
cp -- "$work/bin/repotruck" "$replacement"
chmod +x -- "$work/bin/repotruck" "$custom" "$replacement"

discover() {
  bash "$root/find-repotruck.sh" "$@"
}

assert_failure() {
  local expected=$1 status=0
  shift
  discover "$@" > "$work/result" 2> "$work/error" || status=$?
  if [[ "$status" != "$expected" || -s "$work/result" ]]; then
    printf 'Expected failure %s with empty output, got %s\n' "$expected" "$status" >&2
    exit 1
  fi
}

discover > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$work/bin/repotruck" && ! -e "$selection" ]]
discover "$custom" > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$custom" && "$(cat "$selection")" == "$custom" ]]

: > "$REPOTRUCK_TEST_LOG"
discover > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$custom" && "$(cat "$REPOTRUCK_TEST_LOG")" == "$custom" ]]

rm -- "$custom"
: > "$REPOTRUCK_TEST_LOG"
assert_failure 3
[[ ! -s "$REPOTRUCK_TEST_LOG" && "$(cat "$selection")" == "$custom" ]]

cat > "$custom" <<'LAUNCHER'
#!/bin/bash
printf '%s\n' "$0" >> "$REPOTRUCK_TEST_LOG"
printf 'invalid version\n'
LAUNCHER
chmod +x -- "$custom"
assert_failure 3
[[ "$(cat "$REPOTRUCK_TEST_LOG")" == "$custom" ]]

: > "$REPOTRUCK_TEST_LOG"
assert_failure 2 "$work/invalid choice"
[[ ! -s "$REPOTRUCK_TEST_LOG" && "$(cat "$selection")" == "$custom" ]]
discover "$replacement" > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$replacement" && "$(cat "$selection")" == "$replacement" ]]

: > "$REPOTRUCK_TEST_LOG"
printf '%s\n%s\n' "$replacement" "$work/bin/repotruck" > "$selection"
assert_failure 3
printf '%s\0\n' "$replacement" > "$selection"
assert_failure 3
printf '%4097s\n' "$replacement" > "$selection"
assert_failure 3
: > "$selection"
assert_failure 3
[[ ! -s "$REPOTRUCK_TEST_LOG" ]]
discover --reset > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$work/bin/repotruck" && ! -e "$selection" ]]

: > "$REPOTRUCK_TEST_LOG"
ln -s -- "$work/missing-selection" "$selection"
assert_failure 3
[[ ! -s "$REPOTRUCK_TEST_LOG" && -L "$selection" ]]
rm -- "$selection"
mkdir -- "$selection"
assert_failure 3
assert_failure 4 --reset
[[ ! -s "$REPOTRUCK_TEST_LOG" ]]
assert_failure 2 "$replacement"
[[ -d "$selection" && -z "$(find "$selection" -mindepth 1 -print -quit)" ]]
[[ "$(cat "$REPOTRUCK_TEST_LOG")" == "$replacement" ]]
rm -d -- "$selection"

cat > "$work/bin/timeout" <<'HELPER'
#!/bin/bash
printf 'unexpected timeout helper\n' >> "$REPOTRUCK_TEST_LOG"
exit 1
HELPER
chmod +x -- "$work/bin/timeout"
: > "$REPOTRUCK_TEST_LOG"
discover "$replacement" > "$work/result"
[[ "$(head -n 1 "$work/result")" == "$replacement" ]]
[[ "$(cat "$REPOTRUCK_TEST_LOG")" == "$replacement" ]]

mkdir -- "$work/scripts"
cat > "$work/scripts/repotruck.js" <<'LAUNCHER'
#!/usr/bin/false
LAUNCHER
cat > "$work/bin/bun" <<'RUNTIME'
#!/bin/bash
printf '1.5.0\n'
RUNTIME
cp -- "$work/bin/timeout" "$work/scripts/bun"
chmod +x -- "$work/scripts/repotruck.js" "$work/scripts/bun" "$work/bin/bun"
: > "$REPOTRUCK_TEST_LOG"
discover "$work/scripts/repotruck.js" > "$work/result"
[[ "$(sed -n '2p' "$work/result")" == "$work/bin/bun" && ! -s "$REPOTRUCK_TEST_LOG" ]]

cat > "$custom" <<'LAUNCHER'
#!/bin/bash
printf '1.2.3+%04096d\n' 0
LAUNCHER
assert_failure 2 "$custom"
[[ "$(cat "$selection")" == "$work/scripts/repotruck.js" ]]

printf 'PASS launcher discovery, explicit selections, and reset\n'
