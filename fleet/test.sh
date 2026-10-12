#!/usr/bin/env bash
# test.sh: fleet's whole lifecycle on two real throwaway fake ships.
# Takes 10 to 15 minutes, mostly the boot. Needs the stock kernel in
# kernels.conf. FLEET_TEST_SHIPS picks the names (default: dem ret).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
read -r -a ships <<<"${FLEET_TEST_SHIPS:-dem ret}"
T=$HOME/fleet/e2e.$$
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

step "golden (boots ${ships[*]} and links them)"; "$F" golden e2e
U=$here/../bridge/u
step "u evaluates"; [[ $("$U" e2e 'our') == "~$a" ]]
step "u adds"; [[ $("$U" e2e '(add 2 2)') == "4" ]]
step "u passes quotes and backslashes"; [[ $("$U" e2e '(lent "a'"'"'b\\c")') == "5" ]]
step "u returns a quote"; [[ $("$U" e2e '(crip "a'"'"'b")') == "'a\\'b'" ]]
step "u reports a syntax error"; ! out=$("$U" e2e '(add 2' 2>&1) && [[ $out == *"syntax error"* ]]
step "u refuses a big result"; ! out=$(U_MAX_BYTES=10 "$U" e2e '(gulf 1 100)' 2>&1) && [[ $out == *"over the 10-byte cap"* ]]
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
