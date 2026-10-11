#!/usr/bin/env bash
# unit.sh: fleet's fast checks. No real ships; vere is t/vere-stub.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
export FLEET_HOME=$T/home FLEET_CONF=$T/conf FLEET_SESSION=fleet-unit-$$
export TMUX_TMPDIR=$T/tmux   # private tmux server, so the first start happens under our lock
export FLEET_STOP_WAIT=3 FLEET_READY_WAIT=10 FLEET_MIN_FREE_GB=0
cleanup() {
  tmux kill-session -t "$FLEET_SESSION" 2>/dev/null || true
  kill -9 $(jobs -p) 2>/dev/null || true   # background stubs started by checks
  rm -rf "$T"
}
trap cleanup EXIT
mkdir -p "$FLEET_CONF" "$T/elsewhere" "$T/tmux"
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

# --- processes ---
ok "boot a ship" 'take_lock pair && start_ship pair aaa 1 && wait_ready pair aaa'
ok "pidfile matches king" '[[ $(king_pid "$(ship_pier pair aaa)") == $(<"$(pidfile aaa)") ]]'
ok "start is idempotent" 'start_ship pair aaa'
ok "down stops it" 'down_set pair && [[ -z $(king_pid "$(ship_pier pair aaa)") ]]'
fails "start without a pier" 'start_ship pair bbb'
ok "up boots nothing new but starts existing" 'start_ship pair bbb 1 && wait_ready pair bbb && down_set pair && cmd_up pair && set_running pair'
ok "down the pair" 'cmd_down pair && ! set_running pair'
ok "lock not leaked to tmux" 'take_lock pair'
# a ship fleet did not start: found through /proc, stopped only on y
mkdir -p "$T/elsewhere"
( cd "$T/elsewhere" && exec "$here/t/vere-stub" ccc ) &
sleep 0.5
ok "foreign king found" '[[ -n $(king_pid "$T/elsewhere/ccc") ]]'
fails "foreign ship, answer n" 'echo n | down_set solo'
ok "still running after n" '[[ -n $(king_pid "$T/elsewhere/ccc") ]]'
ok "foreign ship, answer y" 'echo y | down_set solo && [[ -z $(king_pid "$T/elsewhere/ccc") ]]'
# a ship that ignores SIGTERM is left running and the stop fails
( cd "$T/elsewhere" && STUB_IGNORE_TERM=1 exec "$here/t/vere-stub" ccc ) &
stubborn=$!
sleep 0.5
fails "stubborn ship" 'echo y | down_set solo'
ok "stubborn ship left running" 'kill -0 $stubborn'
kill -9 "$stubborn" 2>/dev/null || true   # test cleanup only; fleet never does this

# a pidfile must be verified against the pier, not just a live "vere" process
mkdir -p "$FLEET_HOME/run" "$T/other"
bash -c 'exec -a vere-notes bash -c "while :; do sleep 1; done"' & junk=$!
sleep 0.3
ok "junk process is alive and mentions vere" 'kill -0 $junk && grep -qa vere /proc/$junk/cmdline'
echo "$junk" > "$(pidfile ccc)"
ok "stale pidfile, unrelated process" '[[ -z $(king_pid "$T/elsewhere/ccc") ]]'
kill "$junk" 2>/dev/null || true
( cd "$T/elsewhere" && exec "$here/t/vere-stub" ccc ) &
twin=$!
sleep 0.5
echo "$twin" > "$(pidfile ccc)"
ok "same-named ship at another pier" '[[ -z $(king_pid "$T/other/ccc") && -n $(king_pid "$T/elsewhere/ccc") ]]'
kill "$twin" 2>/dev/null || true
wait "$twin" 2>/dev/null || true

# --- snapshots ---
marker() { echo "$2" > "$(ship_pier pair "$1")/marker"; }
marker_is() { [[ $(<"$(ship_pier pair "$1")/marker") == "$2" ]]; }
ok "piers exist" 'cmd_up pair'
marker aaa v1; marker bbb v1
ok "snap while running" 'cmd_snap pair base'
ok "snapshot written" '[[ -f $(snap_path pair base) ]]'
ok "compaction ran" 'grep -q meld "$(ship_pier pair aaa)/.stub-ops"'
ok "snap restarts a running set" 'set_running pair'
marker aaa v2; marker bbb v2
ok "reset" 'cmd_reset pair base'
ok "reset restored aaa" 'marker_is aaa v1'
ok "reset restored bbb" 'marker_is bbb v1'
ok "reset leaves set running" 'set_running pair'
ok "no trash left" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
fails "reset to a missing snapshot" 'cmd_reset pair nope'
ok "missing snapshot touched nothing" 'marker_is aaa v1'
marker aaa v3
fails "reset whose ships never answer" 'probe_ship() { return 1; }; READY_WAIT=2; cmd_reset pair base'
ok "failed reset put old piers back" 'marker_is aaa v3'
ok "failed reset left nothing running" '! set_running pair'
ok "failed reset put bbb back too" 'marker_is bbb v1'
ok "failed reset left no trash" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
# extraction failure: a snapshot lacking bbb; both old piers must come back
mkdir -p "$FLEET_HOME/snaps/pair"
tar -cf - -C "$(dirname "$(ship_pier pair aaa)")" aaa | zstd -q -o "$(snap_path pair partial)"
marker bbb v4
fails "reset from a snapshot missing a ship" 'cmd_reset pair partial'
ok "extraction failure put aaa back" 'marker_is aaa v3'
ok "extraction failure put bbb back" 'marker_is bbb v4'
ok "extraction failure left no trash" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
# rollback whose stop fails: old piers stay in the trash, nothing is deleted
fails "reset whose rollback cannot stop" 'probe_ship() { touch "$T/failstop"; return 1; }; stop_pier() { die "stuck"; }; READY_WAIT=2; cmd_reset pair base'
ok "stuck rollback kept old piers in trash" '[[ $(cat "$FLEET_HOME"/piers/.trash/*/aaa/marker) == v3 && $(cat "$FLEET_HOME"/piers/.trash/*/bbb/marker) == v4 ]]'
ok "stuck rollback left running piers alone" 'marker_is aaa v1 && set_running pair'
rm -f "$T/failstop"; down_set pair; rm -rf "$FLEET_HOME/piers/.trash"
ok "claim" 'cmd_claim pair alice'
fails "reset a set claimed by another" 'WHO=bob; cmd_reset pair base'
ok "release" 'cmd_release pair'
ok "chop" 'cmd_chop pair && [[ $(grep -c chop "$(ship_pier pair aaa)/.stub-ops") -ge 2 ]]'
ok "down" 'cmd_down pair'

# --- golden ---
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb" "$FLEET_HOME/snaps/pair"
link_set() { echo linked > "$FLEET_HOME/linked"; }   # the real one needs ships
ok "golden" 'cmd_golden pair'
ok "golden booted both" 'grep -q booted "$(ship_pier pair bbb)/.stub-ops"'
ok "golden linked" '[[ -f $FLEET_HOME/linked ]]'
ok "golden snapshot" '[[ -f $(snap_path pair golden) ]]'
ok "golden leaves set running" 'set_running pair'
fails "golden refuses existing piers" 'cmd_golden pair'
ok "down" 'cmd_down pair'
# a golden that fails to link stops its ships and leaves no snapshot
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb" "$FLEET_HOME/snaps/pair"
fails "golden whose link fails" 'link_set() { return 1; }; cmd_golden pair'
ok "failed golden stopped its ships" '! set_running pair'
ok "failed golden wrote no snapshot" '[[ ! -f $(snap_path pair golden) ]]'
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb"

# --- adopt and archive ---
mkdir -p "$T/elsewhere/ccc/.urb"; echo old > "$T/elsewhere/ccc/marker"
ok "adopt in place" 'cmd_adopt "$T/elsewhere/ccc" solo'
ok "adopt wrote golden" '[[ -f $(snap_path solo golden) ]]'
fails "adopt twice without --force" 'cmd_adopt "$T/elsewhere/ccc" solo'
mkdir -p "$T/other/ccc"
fails "adopt a pier the set does not point at" 'cmd_adopt "$T/other/ccc" solo'
mkdir -p "$T/x/ricsul-bilwyt-dozzod-nisfeb"
fails "adopt protected" 'cmd_adopt "$T/x/ricsul-bilwyt-dozzod-nisfeb" solo'
mkdir -p "$T/old/zzz"; echo bye > "$T/old/zzz/marker"
ok "archive answered n" 'echo n | cmd_archive "$T/old/zzz"; true'
ok "n kept the pier" '[[ -d $T/old/zzz ]]'
rm -f "$FLEET_HOME/archive/zzz.tar.zst"
ok "archive answered EOF keeps the pier" 'cmd_archive "$T/old/zzz" </dev/null; [[ -d $T/old/zzz ]]'
rm -f "$FLEET_HOME/archive/zzz.tar.zst"
ok "archive answered y" 'echo y | cmd_archive "$T/old/zzz"'
ok "y deleted the pier" '[[ ! -e $T/old/zzz ]]'
ok "archive is readable" 'zstd -dcq "$FLEET_HOME/archive/zzz.tar.zst" | tar -tf - | grep -q zzz/marker'
fails "archive a pier a set uses" 'echo y | cmd_archive "$T/elsewhere/ccc"'
fails "archive protected" 'echo y | cmd_archive "$T/precious"'
( cd "$T/old" && mkdir -p yyy && exec "$here/t/vere-stub" yyy ) &
sleep 0.5
fails "archive a running pier" 'echo y | cmd_archive "$T/old/yyy"'

# --- ls ---
ok "ls lists sets" 'cmd_ls | grep "^pair"'
ok "ls shows claims" 'cmd_claim solo alice && cmd_ls | grep "^solo" | grep -q alice'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
