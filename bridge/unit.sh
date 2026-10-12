#!/usr/bin/env bash
# unit.sh: u's fast checks. No ship is needed.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export FLEET_HOME=$T/home FLEET_CONF=$T/conf
mkdir -p "$FLEET_CONF" "$T/piers/aaa" "$T/piers/bbb"
echo "stock /bin/true - 32" > "$FLEET_CONF/kernels.conf"
echo "pair stock 9100 aaa bbb path=aaa:$T/piers/aaa path=bbb:$T/piers/bbb" > "$FLEET_CONF/sets.conf"
: > "$FLEET_CONF/protected"
source "$here/u"

pass=0 fail=0
ok() { if ( eval "$2" ) >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1" >&2; fi; }
fails() { if ( eval "$2" ) >/dev/null 2>&1; then fail=$((fail+1)); echo "FAIL (should fail): $1" >&2; else pass=$((pass+1)); fi; }

# --- targets ---
ok "set alone is its first ship" '[[ $(u_target pair) == "pair aaa" ]]'
ok "set:ship" '[[ $(u_target pair:bbb) == "pair bbb" ]]'
fails "unknown set" 'u_target nope'
fails "ship not in set" 'u_target pair:zzz'

# --- decoding vere's printed atoms ---
ok "quoted cord" '[[ $(u_text "'"'"'[~zod 4 %hi]'"'"'") == "[~zod 4 %hi]" ]]'
ok "term form" '[[ $(u_text "%hi") == "hi" ]]'
ok "decimal form" '[[ $(u_text "48") == "0" ]]'
ok "zero is empty" '[[ -z $(u_text "0") ]]'
ok "hex multi-line" '[[ $(u_text "0x620a61") == $'"'"'a\nb'"'"' ]]'
ok "hex with dots" '[[ $(u_text "0x62.0a61") == $'"'"'a\nb'"'"' ]]'
ok "utf-8" '[[ $(u_text "0xa9c3") == "é" ]]'

# --- result lines ---
ok "ok result" '[[ $(u_print "[0 %avow 0 %noun [%ok '"'"'[~zod 4 %hi]'"'"']]") == "[~zod 4 %hi]" ]]'
ok "ok term result" '[[ $(u_print "[0 %avow 0 %noun [%ok %hi]]") == "hi" ]]'
fails "big result fails" 'u_print "[0 %avow 0 %noun [%big 300000]]"'
ok "big result names its size" '(u_print "[0 %avow 0 %noun [%big 300000]]" 2>&1 || true) | grep -q "300000 bytes"'
fails "thread failure fails" 'u_print "[0 %avow 1 %thread-fail %crash [%leaf 115 121 110 116 97 120 32 101 114 114 111 114 0] [%leaf 123 49 32 49 55 48 125 0] 0]"'
ok "thread failure shows its leaves" '[[ $(u_print "[0 %avow 1 %thread-fail %crash [%leaf 115 121 110 116 97 120 32 101 114 114 111 114 0] [%leaf 123 49 32 49 55 48 125 0] 0]" 2>&1) == $'"'"'syntax error\n{1 170}'"'"' ]]'
fails "no answer fails" 'u_print ""'

# --- a ship that is down ---
ok "down ship names fleet up" '! out=$(u_eval pair aaa sell 1 2>&1) && [[ $out == *"fleet up pair"* ]]'

# --- the thread source ---
ok "wrap measures before rendering" '[[ $(u_wrap sell 1) == *"(met 3 (jam q.v))"* ]]'
ok "wrap is one line" '[[ $(u_wrap sell 1 | wc -l) -eq 1 ]]'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
