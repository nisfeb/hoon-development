#!/usr/bin/env bash
# unit.sh: build.sh's fast checks. No ship, tmux or network: the fleet,
# u, the dojo and the grubbery download are stubbed, and each build
# records what it did in a trace.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export FLEET_HOME=$T/home FLEET_CONF=$T/conf
mkdir -p "$FLEET_CONF" "$FLEET_HOME/run"
echo "stock /bin/true - 32" > "$FLEET_CONF/kernels.conf"
cat > "$FLEET_CONF/sets.conf" <<EOF
one stock 9200 aaa
two stock 9300 aaa bbb
EOF
: > "$FLEET_CONF/protected"
source "$here/build.sh"

TR=$T/trace
bad=0  # the stub logs carry no compile report
rec() { echo "$*" >> "$TR"; }
fl() { rec "fleet $*"; [[ $1 != golden ]] || { mkdir -p "$(dirname "$(snap_path "$2" golden)")"; : > "$(snap_path "$2" golden)"; }; }
uq() { rec "u $SET:$ship"; echo '%.y'; }
alive() { true; }
watch_ship() { rec "watch $ship $log"; }
dojo() { rec "dojo $ship $1"; [[ $1 != '|mount %base' ]] || { mkdir -p "$pier/base"; : > "$pier/base/sys.kelvin"; }; }
new_desk() { rec "new-desk $ship $1"; mkdir -p "$pier/$1"; }
fetch_grubbery() { src=$T/src; mkdir -p "$src/g/desk"; echo x > "$src/g/desk/sys.kelvin"; gdesk=$src/g/desk; rec fetch; }
make_unix() { rec "make-unix $pier"; }
run_build() { # set -> 0 or 1; trace in $TR, messages in $T/err
  rm -rf "$FLEET_HOME/snaps" "$FLEET_HOME/piers"; : > "$TR"
  ( SET=$1; build ) 2> "$T/err"
}
n() { grep -c -- "$1" "$TR" || true; }

pass=0 fail=0
ok() { if ( eval "$2" ) >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1" >&2; fi; }
fails() { if ( eval "$2" ) >/dev/null 2>&1; then fail=$((fail+1)); echo "FAIL (should fail): $1" >&2; else pass=$((pass+1)); fi; }

# --- one ship: the build it always was ---
run_build one || true; cp "$TR" "$T/one"
ok "one ship builds" '[[ -f $(snap_path one bare) ]]'
ok "one ship: the trace in order" 'diff <(sed "s/ .*//" "$T/one" | uniq) <(printf "%s\n" fleet watch fetch new-desk dojo u new-desk dojo make-unix dojo u fleet)'
ok "one ship: golden, down, snap, up once each" '[[ $(n "^fleet golden one$") == 1 && $(n "^fleet down one$") == 1 && $(n "^fleet snap one golden$") == 1 && $(n "^fleet up one$") == 1 ]]'
ok "one ship: u asks the set's ship" '[[ $(n "^u one:aaa$") -ge 3 && $(n "^u ") == $(n "^u one:aaa$") ]]'
ok "one ship: grubbery copied into its pier" '[[ -f $FLEET_HOME/piers/aaa/grubbery/sys.kelvin ]]'
ok "one ship: log per ship" '[[ $(n "^watch aaa $FLEET_HOME/run/aaa.build.log$") == 1 ]]'

# --- two ships: every ship gets the platform ---
run_build two || true; cp "$TR" "$T/two"
ok "two ships build" '[[ -f $(snap_path two bare) ]]'
ok "grubbery on both" '[[ $(n "^dojo aaa |install our %grubbery$") == 1 && $(n "^dojo bbb |install our %grubbery$") == 1 ]]'
ok "unix on both" '[[ $(n "^dojo aaa |commit %unix$") == 1 && $(n "^dojo bbb |commit %unix$") == 1 ]]'
ok "make-desk on each pier" '[[ $(n "^make-unix $FLEET_HOME/piers/aaa$") == 1 && $(n "^make-unix $FLEET_HOME/piers/bbb$") == 1 ]]'
ok "grubbery copied into both piers" '[[ -f $FLEET_HOME/piers/aaa/grubbery/sys.kelvin && -f $FLEET_HOME/piers/bbb/grubbery/sys.kelvin ]]'
ok "u asks each ship by name" '[[ $(n "^u two:aaa$") -ge 3 && $(n "^u two:bbb$") -ge 3 ]]'
ok "one download for the set" '[[ $(n "^fetch$") == 1 ]]'
ok "the set booted and saved once" '[[ $(n "^fleet golden two$") == 1 && $(n "^fleet snap two golden$") == 1 ]]'
ok "each ship has its own log" '[[ $(n "^watch aaa $FLEET_HOME/run/aaa.build.log$") == 1 && $(n "^watch bbb $FLEET_HOME/run/bbb.build.log$") == 1 ]]'
ok "the first ship is done before the second starts" '[[ $(grep -n "^dojo aaa |commit %unix" "$TR" | cut -d: -f1) -lt $(grep -n "^new-desk bbb grubbery" "$TR" | cut -d: -f1) ]]'
ok "snap after both are checked" '[[ $(grep -n "^u two:bbb" "$TR" | tail -1 | cut -d: -f1) -lt $(grep -n "^fleet snap" "$TR" | cut -d: -f1) ]]'
ok "the closing line names both ships" 'grep -q "on ~aaa, ~bbb;" "$T/err"'

# --- refusals ---
fails "a second ship's leftover pier stops the build" 'rm -rf "$FLEET_HOME/snaps" "$FLEET_HOME/piers"; mkdir -p "$FLEET_HOME/piers/bbb"; : > "$TR"; ( SET=two; build )'
ok "and names that pier" 'o=$( ( SET=two; build ) 2>&1 ); [[ $o == *"piers/bbb exists"* ]]'
ok "and boots nothing" '! grep -q "^fleet golden" "$TR"'
ok "the leftover check runs before the boot" '( SET=two; build ) 2>/dev/null; [[ ! -s $TR ]]'
rm -rf "$FLEET_HOME/piers/bbb"
fails "a bad compile report on the second ship stops the save" '
  watch_ship() { rec "watch $ship"; [[ $ship != bbb ]] || echo "grubbery: 9 files under /code did not compile" > "$log"; }
  run_build two'
ok "and names that ship" 'watch_ship() { [[ $ship != bbb ]] || echo "grubbery: 9 files under /code did not compile" > "$log"; }; run_build two; grep -q "~bbb: grubbery reports 9" "$T/err" && ! grep -q "^fleet snap" "$TR"'

# --- GRUBBERY_SRC: a local checkout's desk instead of the pin ---
L=$T/local; mkdir -p "$L/desk"; echo local > "$L/desk/sys.kelvin"; echo y > "$L/desk/only-local.hoon"
( export GRUBBERY_SRC=$L; run_build one ) || true; cp "$TR" "$T/local.trace"
ok "local: builds" '[[ -f $(snap_path one bare) ]]'
ok "local: no download" '[[ $(grep -c "^fetch$" "$T/local.trace") == 0 ]]'
ok "local: the checkout's desk is in the pier" '[[ $(cat "$FLEET_HOME/piers/aaa/grubbery/sys.kelvin") == local && -f $FLEET_HOME/piers/aaa/grubbery/only-local.hoon ]]'
ok "local: the same steps as the pin" 'diff <(sed "s/ .*//" "$T/local.trace" | uniq) <(printf "%s\n" fleet watch new-desk dojo u new-desk dojo make-unix dojo u fleet)'
ok "local: the closing line names the checkout" 'grep -q "grubbery $L (not git) and" "$T/err"'
fails "local: a checkout without desk/ stops the build" 'GRUBBERY_SRC=$T/nowhere run_build one'
ok "and boots nothing" 'GRUBBERY_SRC=$T/nowhere run_build one; ! grep -q "^fleet golden" "$TR" && grep -q "has no desk/sys.kelvin" "$T/err"'
ok "GRUBBERY_BAD overrides the expected count" '( GRUBBERY_BAD=7; source "$here/build.sh"; [[ $bad == 7 ]] )'
ok "without it, the count is the pin's" '( unset GRUBBERY_BAD; source "$here/build.sh"; [[ $bad == $(head -1 "$here/grubbery.ref" | cut -d" " -f3) ]] )'

echo "platform unit: $pass passed, $fail failed"
((fail == 0))
