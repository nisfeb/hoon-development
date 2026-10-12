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

# --- fix round 1: cap literal, escapes, malformed input, text mode ---
ok "dots 0" '[[ $(u_dots 0) == 0 ]]'
ok "dots 999" '[[ $(u_dots 999) == 999 ]]'
ok "dots 1000" '[[ $(u_dots 1000) == 1.000 ]]'
ok "dots 65536" '[[ $(u_dots 65536) == 65.536 ]]'
ok "dots 1234567" '[[ $(u_dots 1234567) == 1.234.567 ]]'
ok "wrap uses dotted cap" '[[ $(u_wrap sell 1) == *"(gth n 65.536)"* ]]'
ok "text wrap" '[[ $(u_wrap text 1) == *"!<(@t v)"* && $(u_wrap text 1) == *"65.536"* ]]'
fails "non-numeric cap refused" 'U_MAX_BYTES="1) (foo" bash -c "source $here/u"'
ok "inner quote and backslash stay raw" '[[ $(u_text "'"''"'a\\'"'"'b'"''"'") == "'"'"'a\\'"'"'b'"'"'" ]]'
ok "utf-8 inside quotes" '[[ $(u_text "'"'"'é'"'"'") == "é" ]]'
ok "empty ok result" '[[ $(u_print "[0 %avow 0 %noun [%ok 0]]" | wc -l) -eq 1 ]] && u_print "[0 %avow 0 %noun [%ok 0]]"'
ok "garbled ok fails cleanly" 'o=$(u_print "[0 %avow 0 %noun [%ok 0xzz]]" 2>&1) && exit 1; [[ $o == u:* && $o != *Traceback* ]]'
ok "truncated line fails cleanly" 'o=$(u_print "[0 %avow 0 %noun [%ok" 2>&1) && exit 1; [[ $o == u:* && $o != *Traceback* ]]'

# --- inspector ---
ok "scry path root" '[[ $(u_scry_path grubbery peek/tree/json) == "/(scot %p our)/grubbery/(scot %da now)/peek/tree/json" ]]'
ok "grub path joins" '[[ $(u_grub_path tree /apps/foo) == "peek/tree/apps/foo/json" ]]'
ok "grub path root" '[[ $(u_grub_path tree /) == "peek/tree/json" ]]'
ok "grub path no slash" '[[ $(u_grub_path kids apps) == "peek/kids/apps/json" ]]'
fails "file needs a path" 'main pair file'
fails "state needs an agent" 'main pair state'

ok "path with space refused" 'o=$(main pair file "/a b" 2>&1); [[ $o == *"bad path: /a b"* ]]'
ok "path with uppercase refused" 'o=$(main pair file /Apps 2>&1); [[ $o == *"bad path: /Apps"* ]]'
ok "path with // refused" 'o=$(main pair tree /a//b 2>&1); [[ $o == *"bad path: /a//b"* ]]'
ok "lone // refused" 'o=$(main pair tree // 2>&1); [[ $o == *"bad path: //"* ]]'
ok "path with ) refused" 'o=$(main pair kids "/a)" 2>&1); [[ $o == *"bad path: /a)"* ]]'
ok "agent with / refused" 'o=$(main pair state a/b 2>&1); [[ $o == *"bad agent name: a/b"* ]]'
ok "agent with ) refused" 'o=$(main pair state "a)" 2>&1); [[ $o == *"bad agent name: a)"* ]]'
ok "agent leading digit refused" 'o=$(main pair state 1a 2>&1); [[ $o == *"bad agent name"* ]]'
ok "trailing // refused" 'o=$(main pair tree a// 2>&1); [[ $o == *"bad path: a//"* ]]'
ok "leading and trailing // refused" 'o=$(main pair file /a// 2>&1); [[ $o == *"bad path: /a//"* ]]'
ok "good paths accepted" 'for p in /apps/foo.json apps apps/ /; do u_check_path "$p" || exit 1; done'
ok "good agent accepted" 'u_check_agent dbug-x1'

ok "real vere ok form" '[[ $(u_print "[0 %avow 0 %noun 27503 '"'"'%.y'"'"']") == "%.y" ]]'
ok "real vere big form in hex" '(u_print "[0 %avow 0 %noun %big 0xf2aa0e]" 2>&1 || true) | grep -q "15903246 bytes"'
ok "real vere big form" '(u_print "[0 %avow 0 %noun %big 184]" 2>&1 || true) | grep -q "184 bytes"'

# build.sh wait_for/dojo, extracted and run with stubs (no ship, no tmux)
bf=$(sed -n '/^alive()/,/^has_desk()/p' "$here/../platform/build.sh" | sed '$d')
bt() { # body: run wait_for/dojo with every ship call stubbed
  ( die() { echo "die: $*" >&2; exit 1; }; say() { :; }; sleep() { :; }
    FLEET_SESSION=x ship=pex SET=dev; F=: ; U=:
    eval "$bf"; eval "$1" )
}
ok "wait_for gives up after 3 crashes" 'o=$(bt '"'"'alive() { return 1; }; F() { :; }; wait_for h 1500'"'"' 2>&1) && exit 1; [[ $o == *"crashed 3 times"* ]]'
ok "wait_for survives one crash" 'bt '"'"'n=0; alive() { n=$((n+1)); [[ $n -gt 1 ]]; }; F() { :; }; ustub() { echo %.y; }; U=ustub; wait_for h 60'"'"''
ok "wait_for deadline is wall time" 'o=$(bt '"'"'alive() { return 0; }; U() { echo %.n; }; SECONDS=0; sleep() { SECONDS=$((SECONDS+100)); }; wait_for h 150'"'"' 2>&1) && exit 1; [[ $o == *"timed out after 150"* ]]'
ok "dojo refuses a dead ship" 'o=$(bt '"'"'alive() { return 1; }; dojo hi'"'"' 2>&1) && exit 1; [[ $o == *"~pex is not running"* ]]'

# --- platform guard ---
mkdir -p "$FLEET_HOME/snaps/pair"; : > "$FLEET_HOME/snaps/pair/golden.tar.zst"
ok "build refuses a set that has a golden" '! out=$(PLATFORM_SET=pair FLEET_HOME=$FLEET_HOME FLEET_CONF=$FLEET_CONF "$here/../platform/build.sh" 2>&1) && [[ $out == *"already has a golden"* ]]'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
