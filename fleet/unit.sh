#!/usr/bin/env bash
# unit.sh: fleet's fast checks. No real ships; vere is t/vere-stub.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
export FLEET_HOME=$T/home FLEET_CONF=$T/conf FLEET_SESSION=fleet-unit-$$
export FLEET_STOP_WAIT=3 FLEET_READY_WAIT=10 FLEET_MIN_FREE_GB=0
cleanup() {
  tmux kill-session -t "$FLEET_SESSION" 2>/dev/null || true
  kill -9 $(jobs -p) 2>/dev/null || true   # background stubs started by checks
  rm -rf "$T"
}
trap cleanup EXIT
mkdir -p "$FLEET_CONF" "$T/elsewhere"
cat > "$FLEET_CONF/kernels.conf" <<EOT
# name  vere  pill  loom
stub  $here/t/vere-stub  -  31
EOT
cat > "$FLEET_CONF/sets.conf" <<EOT
# a comment line
pair  stub  9100  aaa bbb
solo  stub  9200  ccc  path=ccc:$T/elsewhere/ccc
EOT
printf 'ricsul-bilwyt-dozzod-nisfeb\n%s\n' "$T/precious" > "$FLEET_CONF/protected"

source "$here/fleet"
# the stub has no conn.sock: a ship is ready once its pier exists
probe_ship() { [[ -d $(ship_pier "$1" "$2")/.urb ]]; }

pass=0 fail=0
ok() { if ( eval "$2" ) >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1" >&2; fi; }
fails() { if ( eval "$2" ) >/dev/null 2>&1; then fail=$((fail+1)); echo "FAIL (should fail): $1" >&2; else pass=$((pass+1)); fi; }

# --- config ---
ok "ships of a set" '[[ $(set_ships pair | tr "\n" " ") == "aaa bbb " ]]'
ok "port of second ship" '[[ $(ship_port pair bbb) == 9101 ]]'
ok "default pier path" '[[ $(ship_pier pair aaa) == $FLEET_HOME/piers/aaa ]]'
ok "path= override" '[[ $(ship_pier solo ccc) == $T/elsewhere/ccc ]]'
ok "path= is not a ship" '[[ $(set_ships solo) == ccc ]]'
ok "kernel loom" '[[ $(kernel_field stub 4) == 31 ]]'
fails "unknown set" 'need_set nope'
fails "unknown kernel" 'kernel_field nope 2'
fails "ship not in set" 'ship_port pair zzz'
ok "comments are not sets" '[[ -z $(set_line "#") ]]'

# --- guards ---
ok "unclaimed set passes" 'check_claim pair'
ok "claim" 'cmd_claim pair alice'
fails "claimed by someone else" 'WHO=bob; check_claim pair'
ok "claimed by caller" 'WHO=alice; check_claim pair'
ok "force overrides claim" 'WHO=bob; FORCE=1; check_claim pair'
ok "release" 'cmd_release pair && check_claim pair'
mkdir -p "$FLEET_HOME/locks"
( exec 8>"$FLEET_HOME/locks/pair"; flock 8; sleep 3 ) &
sleep 0.5
fails "lock held by another command" 'take_lock pair'
wait
ok "lock free again" 'take_lock pair'
fails "disk guard" 'MIN_FREE_GB=999999; check_disk'
ok "disk ok" 'check_disk'
fails "protected by ship name" 'check_protected "$T/x/ricsul-bilwyt-dozzod-nisfeb"'
fails "protected by path" 'check_protected "$T/precious"'
ok "unprotected pier" 'check_protected "$T/x/zzz"'
ok "confirm y" 'echo y | confirm "go?"'
fails "confirm n" 'echo n | confirm "go?"'
fails "confirm on EOF" 'confirm "go?" </dev/null'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
