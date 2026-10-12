#!/usr/bin/env bash
# test.sh [--full]: fleet's whole lifecycle on two real throwaway fake
# ships. Needs the stock kernel in kernels.conf. FLEET_TEST_SHIPS picks
# the names (default: dem ret).
# Quick by default: it restores the set from a cached golden (about a
# minute). --full boots from the pill (10 to 15 minutes) and refreshes the
# cache; run it when fleet's boot path changes. A missing or stale cache
# (other ship names or another vere binary) also means a full run.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
full=0; [[ ${1:-} == --full ]] && full=1
CACHE=${FLEET_TEST_CACHE:-$HOME/fleet/e2e-cache}
read -r -a ships <<<"${FLEET_TEST_SHIPS:-dem ret}"
T=$HOME/fleet/e2e.$$
# the platform set (dev, ~pex) is read, never written, for the grubbery step
P=${FLEET_TEST_PLATFORM:-dev} P_HOME=${FLEET_HOME:-$HOME/fleet} P_CONF=${FLEET_CONF:-$here}
export FLEET_HOME=$T/home FLEET_CONF=$T/conf FLEET_SESSION=fleet-e2e-$$ FLEET_MIN_FREE_GB=${FLEET_MIN_FREE_GB:-10}
F=$here/fleet
for s in "${ships[@]}"; do
  pgrep -af "vere.* -F $s( |$)" >/dev/null && { echo "a ~$s is already running; pick other FLEET_TEST_SHIPS" >&2; exit 2; }
done
cleanup() { "$F" --force down e2e </dev/null 2>/dev/null || true; tmux kill-session -t "=$FLEET_SESSION" 2>/dev/null || true; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$FLEET_CONF"
grep -E '^stock[[:space:]]' "$here/kernels.conf" > "$FLEET_CONF/kernels.conf"
echo "e2e stock 8190 ${ships[*]}" > "$FLEET_CONF/sets.conf"
: > "$FLEET_CONF/protected"
source "$F"
a=${ships[0]}; pier=$(ship_pier e2e "$a"); vere=$(kernel_field stock 2)
write() { khan "$vere" "$pier" "=/  m  (strand ,vase)  ;<  =bowl  bind:m  get-bowl  =/  pax  /(scot %p our.bowl)/base/(scot %da now.bowl)/fleet-test/txt  ;<  ~  bind:m  (send-raw-card %pass /fleet %arvo %c %info (foal:space:userlib pax txt+!>(~['$1'])))  (pure:m !>(%ok))" >/dev/null; }
reads() { # value: poll until the file holds it
  local i; for ((i = 0; i < 30; i++)); do
    khan "$vere" "$pier" "=/  m  (strand ,vase)  ;<  t=(list @t)  bind:m  (scry (list @t) /cx/base/fleet-test/txt)  (pure:m !>(=(t ~['$1'])))" | grep -q 'noun 0\]' && return 0
    sleep 2
  done; return 1; }
step() { echo "== $*"; }
refused() { # glob cmd...: cmd must fail, and its output must match glob
  local out
  if out=$("${@:2}" 2>&1); then echo "should have failed: ${*:2}" >&2; return 1; fi
  [[ $out == $1 ]] || { echo "unexpected output: ${out:0:300}" >&2; return 1; }
}

# the cache is only good for the same ship names and the same vere binary
key="${ships[*]} $(sha256sum "$vere" | cut -c1-16)"
if (( !full )) && [[ -f $CACHE/golden.tar.zst && $(cat "$CACHE/key" 2>/dev/null) == "$key" ]]; then
  step "restore ${ships[*]} from the cached golden"
  mkdir -p "$(dirname "$(snap_path e2e golden)")"
  command cp -f "$CACHE/golden.tar.zst" "$(snap_path e2e golden)"
  "$F" reset e2e
else
  (( full )) || step "no usable cached golden in $CACHE: running in full"
  step "golden (boots ${ships[*]} and links them)"; "$F" golden e2e
  mkdir -p "$CACHE"
  command cp -f "$(snap_path e2e golden)" "$CACHE/golden.tar.zst.part"
  mv "$CACHE/golden.tar.zst.part" "$CACHE/golden.tar.zst"
  echo "$key" > "$CACHE/key"
fi
U=$here/../bridge/u
step "u evaluates"; [[ $("$U" e2e 'our') == "~$a" ]]
step "u adds"; [[ $("$U" e2e '(add 2 2)') == "4" ]]
step "u passes quotes and backslashes"; [[ $("$U" e2e '(lent "a'"'"'b\\c")') == "5" ]]
step "u returns a quote"; [[ $("$U" e2e '(crip "a'"'"'b")') == "'a\\'b'" ]]
step "u reports a syntax error"; refused '*syntax error*' "$U" e2e '(add 2'
step "u refuses a big result"; U_MAX_BYTES=10 refused '*over the 10-byte cap*' "$U" e2e '(gulf 1 100)'
step "u takes tall form"; [[ $("$U" e2e '=+  a=1  (add a 1)') == "2" ]]
step "u refuses a doubling noun quickly"; SECONDS=0
refused '*over the 65536-byte cap*' "$U" e2e '(reel (reap 21 0) |=([a=@ b=*] [b b]))'; (( SECONDS < 20 ))
step "a missing scry fails cleanly, and spider keeps its threads"
khan "$vere" "$pier" '=/  m  (strand ,vase)  ;<  ~  bind:m  (sleep ~s10)  (pure:m !>(%slept))' > "$T/sleep" &
sleeper=$!; sleep 2
refused "u: nope is not running on this ship" "$U" e2e state nope
refused "u: dojo does not use dbug" "$U" e2e state dojo
refused "u: grubbery is not running on this ship" "$U" e2e file /code/x.json
refused "u: file needs a path that names a file, got: '/'" "$U" e2e file /
wait "$sleeper"; grep -q '%slept' "$T/sleep"
if FLEET_HOME=$P_HOME FLEET_CONF=$P_CONF "$U" "$P" our >/dev/null 2>&1; then
  step "u reads a dotted grubbery file on set $P"
  [[ $(FLEET_HOME=$P_HOME FLEET_CONF=$P_CONF "$U" "$P" file /code/mar/md.hoon) == *"++  grab"* ]]
  [[ $(FLEET_HOME=$P_HOME FLEET_CONF=$P_CONF "$U" "$P" kids /sys/ames/usergroups/public.grp) == *'"man.md"'* ]]
else
  step "skipped: u reads a dotted grubbery file (set $P is not up)"
fi
# every command must also work on a stopped set
step "down"; "$F" down e2e
step "reset a stopped set to golden"; "$F" reset e2e
step "down"; "$F" down e2e
step "snap b while stopped"; "$F" snap e2e b
step "chop while stopped"; "$F" chop e2e
step "down a stopped set"; "$F" down e2e
step "up"; "$F" up e2e
step "ls"; "$F" ls
step "write v1"; write v1; reads v1
step "snap a"; "$F" snap e2e a
step "write v2"; write v2; reads v2
step "reset to a"; "$F" reset e2e a
step "v2 is gone"; reads v1; if reads v2; then echo "v2 survived the reset" >&2; exit 1; fi
step "reset to golden"; "$F" reset e2e
step "chop"; "$F" chop e2e
step "down"; "$F" down e2e
echo "e2e: passed"
