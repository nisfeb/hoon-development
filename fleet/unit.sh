#!/usr/bin/env bash
# unit.sh: fleet's fast checks. No real ships; vere is t/vere-stub.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
export T=$(mktemp -d)
export FLEET_HOME=$T/home FLEET_CONF=$T/conf FLEET_SESSION=fleet-unit-$$
export TMUX_TMPDIR=$T/tmux   # private tmux server, so the first start happens under our lock
export FLEET_STOP_WAIT=3 FLEET_READY_WAIT=10 FLEET_MIN_FREE_GB=0 FLEET_CLONE_PORT=9500
cleanup() {
  tmux kill-session -t "=$FLEET_SESSION" 2>/dev/null || true
  tmux kill-session -t "=$FLEET_SESSION-decoy" 2>/dev/null || true
  tmux kill-server 2>/dev/null || true     # the private server: clone sessions too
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
bare  stub  9300  ddd  path=ddd:$T/bare/ddd
EOT
printf 'sampel-palnet-dozzod-zod\n%s\n' "$T/precious" > "$FLEET_CONF/protected"

source "$here/fleet"
# the stub has no conn.sock: a ship is ready once its pier exists and its stub king is exec'd
probe_ship() { [[ -d $(ship_pier "$1" "$2")/.urb && -n $(king_pid "$(ship_pier "$1" "$2")") ]]; }

pass=0 fail=0
ok() { if ( eval "$2" ) >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1" >&2; fi; }
fails() { if ( eval "$2" ) >/dev/null 2>&1; then fail=$((fail+1)); echo "FAIL (should fail): $1" >&2; else pass=$((pass+1)); fi; }
# fl: fleet as its own process, so set -e acts as it does for a user.
# FL_PRE is bash run after sourcing, to stub out functions.
fl() {
  FLEET_BIN=$here/fleet bash -c 'source "$FLEET_BIN"
    probe_ship() { [[ -d $(ship_pier "$1" "$2")/.urb && -n $(king_pid "$(ship_pier "$1" "$2")") ]]; }
    link_set() { echo linked > "$FLEET_HOME/linked"; }   # the real one needs ships
    eval "${FL_PRE:-}"
    main "$@"' fl "$@"
}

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
ok "claim" 'fl claim pair alice'
fails "claimed by someone else" 'WHO=bob; check_claim pair'
ok "claimed by caller" 'WHO=alice; check_claim pair'
ok "force overrides claim" 'WHO=bob; FORCE=1; check_claim pair'
ok "release" 'fl release pair && check_claim pair'
mkdir -p "$FLEET_HOME/locks"
( exec 8>"$FLEET_HOME/locks/pair"; flock 8; sleep 3 ) &
sleep 0.5
fails "lock held by another command" 'take_lock pair'
wait
ok "lock free again" 'take_lock pair'
fails "disk guard" 'MIN_FREE_GB=999999; check_disk'
ok "disk ok" 'check_disk'
fails "protected by ship name" 'check_protected "$T/x/sampel-palnet-dozzod-zod"'
fails "protected by path" 'check_protected "$T/precious"'
ok "unprotected pier" 'check_protected "$T/x/zzz"'
ok "confirm y" 'echo y | confirm "go?"'
fails "confirm n" 'echo n | confirm "go?"'
fails "confirm on EOF" 'confirm "go?" </dev/null'

# --- processes ---
# a session whose name starts with ours must not be taken for ours
tmux new-session -d -s "$FLEET_SESSION-decoy"
ok "boot a ship" 'take_lock pair && start_ship pair aaa 1 && wait_ready pair aaa'
ok "ship window is in our own session" 'tmux list-windows -t "=$FLEET_SESSION" -F "#W" | grep -qx aaa'
ok "decoy session untouched" '[[ $(tmux list-windows -t "=$FLEET_SESSION-decoy" | wc -l) == 1 ]]'
ok "pidfile matches king" '[[ $(king_pid "$(ship_pier pair aaa)") == $(<"$(pidfile aaa)") ]]'
ok "start is idempotent" 'start_ship pair aaa'
ok "down stops it" 'down_set pair && [[ -z $(king_pid "$(ship_pier pair aaa)") ]]'
fails "start without a pier" 'start_ship pair bbb'
ok "up boots nothing new but starts existing" 'start_ship pair bbb 1 && wait_ready pair bbb && down_set pair && fl up pair && set_running pair'
ok "down the pair" 'fl down pair && ! set_running pair'
ok "down of a down set" 'fl down pair'
ok "up and down both ships" 'fl up pair && fl down pair && [[ -z $(king_pid "$(ship_pier pair aaa)") && -z $(king_pid "$(ship_pier pair bbb)") ]]'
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
{ kill -9 "$stubborn"; wait "$stubborn"; } 2>/dev/null || true   # test cleanup only; fleet never does this
# a kernel binary need not be named vere: by name urbit*, or by being a
# kernels.conf vere under another name (here a relative link)
mkdir -p "$T/bin"; ln -s "$here/t/vere-stub" "$T/bin/urbit"; ln -s "$here/t/vere-stub" "$T/bin/kern"
( cd "$T/elsewhere" && exec "$T/bin/urbit" ccc ) & u=$!
sleep 0.5
ok "king named urbit found" '[[ $(king_pid "$T/elsewhere/ccc") == $u ]]'
ok "down stops a king named urbit" 'echo y | fl down solo && [[ -z $(king_pid "$T/elsewhere/ccc") ]]'
kill "$u" 2>/dev/null || true; wait "$u" 2>/dev/null || true
( cd "$T/elsewhere" && exec ../bin/kern ccc ) & u=$!
sleep 0.5
ok "king run through a link to a kernels.conf vere found" '[[ $(king_pid "$T/elsewhere/ccc") == $u ]]'
ok "down stops it" 'echo y | fl down solo && [[ -z $(king_pid "$T/elsewhere/ccc") ]]'
kill "$u" 2>/dev/null || true; wait "$u" 2>/dev/null || true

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
ok "piers exist" 'fl up pair'
marker aaa v1; marker bbb v1
ok "snap while running" 'fl snap pair base'
ok "snapshot written" '[[ -f $(snap_path pair base) ]]'
ok "compaction ran" 'grep -q meld "$(ship_pier pair aaa)/.stub-ops"'
ok "snap does not roll" '! grep -q roll "$(ship_pier pair aaa)/.stub-ops"'
ok "snap restarts a running set" 'set_running pair'
marker aaa v2; marker bbb v2
ok "reset" 'fl reset pair base'
ok "reset restored aaa" 'marker_is aaa v1'
ok "reset restored bbb" 'marker_is bbb v1'
ok "reset leaves set running" 'set_running pair'
ok "no trash left" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
fails "reset to a missing snapshot" 'fl reset pair nope'
ok "missing snapshot touched nothing" 'marker_is aaa v1'
marker aaa v3
fails "reset whose ships never answer" 'FL_PRE="probe_ship() { return 1; }" FLEET_READY_WAIT=2 fl reset pair base'
ok "failed reset put old piers back" 'marker_is aaa v3'
ok "failed reset left nothing running" '! set_running pair'
ok "failed reset put bbb back too" 'marker_is bbb v1'
ok "failed reset left no trash" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
# extraction failure: a snapshot lacking bbb; both old piers must come back
mkdir -p "$FLEET_HOME/snaps/pair"
tar -cf - -C "$(dirname "$(ship_pier pair aaa)")" aaa | zstd -q -o "$(snap_path pair partial)"
marker bbb v4
fails "reset from a snapshot missing a ship" 'fl reset pair partial'
ok "extraction failure put aaa back" 'marker_is aaa v3'
ok "extraction failure put bbb back" 'marker_is bbb v4'
ok "extraction failure left no trash" '[[ -z $(ls -A "$FLEET_HOME/piers/.trash" 2>/dev/null) ]]'
# rollback whose stop fails: old piers stay in the trash, nothing is deleted
fails "reset whose rollback cannot stop" 'FL_PRE="probe_ship() { return 1; }; stop_pier() { die stuck; }" FLEET_READY_WAIT=2 fl reset pair base'
ok "stuck rollback kept old piers in trash" '[[ $(cat "$FLEET_HOME"/piers/.trash/*/aaa/marker) == v3 && $(cat "$FLEET_HOME"/piers/.trash/*/bbb/marker) == v4 ]]'
ok "stuck rollback left running piers alone" 'marker_is aaa v1 && set_running pair'
down_set pair; rm -rf "$FLEET_HOME/piers/.trash"
ok "claim" 'fl claim pair alice'
fails "reset a set claimed by another" 'fl --as bob reset pair base'
ok "release" 'fl release pair'
ok "chop" 'fl chop pair && [[ $(grep -c chop "$(ship_pier pair aaa)/.stub-ops") -ge 2 ]]'
ok "chop rolls" 'grep -q roll "$(ship_pier pair aaa)/.stub-ops"'
ok "down" 'fl down pair'
# every command must work on a stopped set
ok "snap of a stopped set" 'fl snap pair cold && [[ -f $(snap_path pair cold) ]] && ! set_running pair'
ok "fast snap" 'n=$(grep -c chop "$(ship_pier pair aaa)/.stub-ops"); fl --fast snap pair quick && [[ -f $(snap_path pair quick) ]] && [[ $(grep -c chop "$(ship_pier pair aaa)/.stub-ops") == "$n" ]]'
ok "fast snap does not meld" 'n=$(grep -c meld "$(ship_pier pair aaa)/.stub-ops"); fl --fast snap pair quick2 && [[ $(grep -c meld "$(ship_pier pair aaa)/.stub-ops") == "$n" ]]'
ok "a fast snapshot restores" 'fl reset pair quick && set_running pair && fl down pair'
ok "usage names --fast" '{ fl || true; } 2>&1 | grep -q -- "--fast"'
ok "chop of a stopped set" 'fl chop pair && ! set_running pair'
ok "reset of a stopped set" 'fl reset pair base && marker_is aaa v1 && set_running pair'
ok "down" 'fl down pair'

# --- golden ---
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb" "$FLEET_HOME/snaps/pair"
ok "golden" 'fl golden pair'
ok "golden booted both" 'grep -q booted "$(ship_pier pair bbb)/.stub-ops"'
ok "golden melds without rolling" 'grep -q meld "$(ship_pier pair bbb)/.stub-ops" && ! grep -q roll "$(ship_pier pair bbb)/.stub-ops"'
ok "golden linked" '[[ -f $FLEET_HOME/linked ]]'
ok "golden snapshot" '[[ -f $(snap_path pair golden) ]]'
ok "golden leaves set running" 'set_running pair'
fails "golden refuses existing piers" 'fl golden pair'
ok "down" 'fl down pair'
# a golden that fails to link stops its ships and leaves no snapshot
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb" "$FLEET_HOME/snaps/pair"
fails "golden whose link fails" 'FL_PRE="link_set() { return 1; }" fl golden pair'
ok "failed golden stopped its ships" '! set_running pair'
ok "failed golden wrote no snapshot" '[[ ! -f $(snap_path pair golden) ]]'
rm -rf "$FLEET_HOME/piers/aaa" "$FLEET_HOME/piers/bbb"

# --- adopt and archive ---
mkdir -p "$T/elsewhere/ccc/.urb"; echo old > "$T/elsewhere/ccc/marker"; echo booted > "$T/elsewhere/ccc/.stub-ops"
ok "adopt in place" 'fl adopt "$T/elsewhere/ccc" solo'
ok "adopt wrote golden" '[[ -f $(snap_path solo golden) ]]'
ok "adopt does not compact the golden" 'ops=$(zstd -dcq "$(snap_path solo golden)" | tar -xOf - ccc/.stub-ops) && [[ $ops == *booted* && $ops != *roll* && $ops != *chop* && $ops != *meld* ]]'
ok "adopt leaves the pier untouched" 'ops=$(<"$T/elsewhere/ccc/.stub-ops") && [[ $ops != *roll* && $ops != *chop* && $ops != *meld* ]]'
ok "adopt writes no pre-adopt" '[[ ! -e $(snap_path solo pre-adopt) ]]'
fails "adopt twice without --force" 'fl adopt "$T/elsewhere/ccc" solo'
ok "forced re-adopt" 'fl --force adopt "$T/elsewhere/ccc" solo'
mkdir -p "$T/other/ccc"
fails "adopt a pier the set does not point at" 'fl adopt "$T/other/ccc" solo'
mkdir -p "$T/x/sampel-palnet-dozzod-zod"
mkdir -p "$T/loose/eee/.urb"
ok "adopt of a pier in no set says how to add it" '! out=$(fl adopt "$T/loose/eee" solo 2>&1) && [[ $out == *"add path=eee:$T/loose/eee to its line"* ]]'
mkdir -p "$T/bare/ddd"
ok "adopt refuses a directory that is not a pier" '! out=$(fl adopt "$T/bare/ddd" bare 2>&1) && [[ $out == *"not a pier"* ]] && [[ ! -e $(snap_path bare golden) ]]'
fails "adopt protected" 'fl adopt "$T/x/sampel-palnet-dozzod-zod" solo'
mkdir -p "$T/old/zzz/.urb"; echo bye > "$T/old/zzz/marker"
ok "archive answered n" 'echo n | fl archive "$T/old/zzz"'
ok "n kept the pier" '[[ -d $T/old/zzz && -f $(archive_path "$T/old/zzz") ]]'
rm -f "$(archive_path "$T/old/zzz")"
ok "archive answered EOF keeps the pier" 'fl archive "$T/old/zzz" </dev/null && [[ -d $T/old/zzz && -f $(archive_path "$T/old/zzz") ]]'
rm -f "$(archive_path "$T/old/zzz")"
ok "archive answered y" 'echo y | fl archive "$T/old/zzz"'
ok "y deleted the pier" '[[ ! -e $T/old/zzz ]]'
ok "archive is readable" 'zstd -dcq "$(archive_path "$T/old/zzz")" | tar -tf - | grep -q zzz/marker'
fails "archive a pier a set uses" 'echo y | fl archive "$T/elsewhere/ccc"'
mkdir -p "$T/plain/stuff"; echo x > "$T/plain/stuff/file"
ok "archive refuses a directory that is not a pier" '! out=$(echo y | fl archive "$T/plain/stuff" 2>&1) && [[ $out == *"not a pier"* && -f $T/plain/stuff/file && ! -e $(archive_path "$T/plain/stuff") ]]'
fails "archive protected" 'echo y | fl archive "$T/precious"'
ok "archive name is the path under home" '[[ $(archive_path "$HOME/software/oss/zod") == $FLEET_HOME/archive/software_oss_zod.tar.zst ]]'
mkdir -p "$T/one/zod/.urb" "$T/two/zod/.urb"
ok "same-named piers archive side by side" 'echo n | fl archive "$T/one/zod" && echo n | fl archive "$T/two/zod" && [[ -f $(archive_path "$T/one/zod") && -f $(archive_path "$T/two/zod") ]]'
( cd "$T/old" && mkdir -p yyy && exec "$here/t/vere-stub" yyy ) &
sleep 0.5
fails "archive a running pier" 'echo y | fl archive "$T/old/yyy"'

# --- readiness ---
printf '#!/usr/bin/env bash\nsed -u "/^\\r$/q" >/dev/null; printf "HTTP/1.0 200 OK\\r\\n\\r\\n~aaa"\n' > "$T/host.sh"; chmod +x "$T/host.sh"
socat TCP-LISTEN:9399,bind=127.0.0.1,fork,reuseaddr EXEC:"$T/host.sh" & web=$!
sleep 0.5
ok "http probe sees the ship" 'probe_http 9399 aaa'
fails "http probe wants the right ship" 'probe_http 9399 bbb'
fails "http probe of a closed port" 'probe_http 9398 aaa'
kill "$web" 2>/dev/null || true; wait "$web" 2>/dev/null || true
bash -c 'exit 0' & dead=$!; wait "$dead" || true
mkdir -p "$FLEET_HOME/run" "$T/gone/fff/.urb"; echo "$dead" > "$(pidfile fff)"
ok "a dead king fails fast" 't=$SECONDS; ! ( READY_WAIT=60; await "$T/gone/fff" fff fff false ) && (( SECONDS - t < 15 ))'

# --- ship snapshots and clones ---
mkdir -p "$(ship_pier pair aaa)/.urb" "$(ship_pier pair bbb)/.urb"
ok "up for ship snaps" 'fl up pair'
marker aaa s1
ok "snap ~ship" 'fl --fast snap "~aaa" s1 && [[ $(<"$(snap_dir pair s1)/aaa/marker") == s1 ]]'
ok "ship snap restarts the ship" '[[ -n $(king_pid "$(ship_pier pair aaa)") ]]'
ok "ship snap leaves no socket or lock" '[[ -z $(find "$(snap_dir pair s1)/aaa" -type s -o -name .vere.lock) ]]'
ok "snap of a bare ship name" 'fl --fast snap bbb s1 && [[ -d $(snap_dir pair s1)/bbb ]]'
ok "snap of a set name is still a set snap" 'fl --fast snap pair whole && [[ -f $(snap_path pair whole) ]]'
CL='probe_http() { [[ -d $FLEET_HOME/clones ]]; }'   # the stub serves no HTTP
fails "clone a running pier" 'FL_PRE="$CL" fl clone aaa 1'
ok "clone 2 from a ship snap" 'out=$(FL_PRE="$CL" fl --as alice clone aaa 2 s1) && [[ $(echo "$out" | awk "{print \$1}" | tr "\n" " ") == "aaa-1 aaa-2 " ]]'
ok "clones get distinct ports" '[[ $(clone_meta aaa-1 port) != $(clone_meta aaa-2 port) && $(clone_meta aaa-1 ames) != $(clone_meta aaa-2 ames) ]]'
ok "clone holds the snapshot" '[[ $(<"$FLEET_HOME/clones/aaa-1/aaa/marker") == s1 ]]'
ok "each clone has its own session" 'tmux has-session -t =fleet-aaa-1 && tmux has-session -t =fleet-aaa-2'
ok "clone king found" '[[ -n $(king_pid "$FLEET_HOME/clones/aaa-1/aaa") ]]'
ok "clone is in its own network namespace" '[[ $(readlink /proc/$(king_pid "$FLEET_HOME/clones/aaa-1/aaa")/ns/net) != $(readlink /proc/$$/ns/net) ]]'
ok "original still runs beside its clones" '[[ -n $(king_pid "$(ship_pier pair aaa)") ]]'
ok "ls shows clones" 'fl ls | grep "^aaa-1"'
ok "clone from a set snapshot" 'fl down pair && FL_PRE="$CL" fl --as alice clone bbb 1 whole && [[ -d $(snap_dir pair whole)/bbb ]]'
ok "clone from a stopped pier" 'FL_PRE="$CL" fl --as alice clone aaa 1 && [[ -d $FLEET_HOME/clones/aaa-3 ]]'
ok "drop by someone else skips" 'fl --as bob drop aaa-1 && [[ -d $FLEET_HOME/clones/aaa-1 ]]'
ok "drop one" 'fl --as alice drop aaa-1 && [[ ! -e $FLEET_HOME/clones/aaa-1 ]] && ! tmux has-session -t =fleet-aaa-1 2>/dev/null'
ok "drop by ship" 'fl --as alice drop aaa && [[ -z $(clone_ids | grep aaa) ]]'
ok "drop all" 'fl --force drop all && [[ -z $(clone_ids) ]]'
fails "clone needs a count" 'fl clone aaa'
fails "clone of a ship in no set" 'fl clone zzz 1'

# --- ls ---
ok "ls lists sets" 'fl ls | grep "^pair"'
ok "ls shows claims" 'fl claim solo alice && fl ls | grep "^solo" | grep -q alice'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
