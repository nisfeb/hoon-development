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
ok "guarded wrap uses dotted cap" '[[ $(u_wrap each X) == *"(gth n 65.536)"* ]]'
fails "non-numeric cap refused" 'U_MAX_BYTES="1) (foo" bash -c "source $here/u"'
ok "inner quote and backslash stay raw" '[[ $(u_text "'"''"'a\\'"'"'b'"''"'") == "'"'"'a\\'"'"'b'"'"'" ]]'
ok "utf-8 inside quotes" '[[ $(u_text "'"'"'é'"'"'") == "é" ]]'
ok "empty ok result" '[[ $(u_print "[0 %avow 0 %noun [%ok 0]]" | wc -l) -eq 1 ]] && u_print "[0 %avow 0 %noun [%ok 0]]"'
ok "garbled ok fails cleanly" 'o=$(u_print "[0 %avow 0 %noun [%ok 0xzz]]" 2>&1) && exit 1; [[ $o == u:* && $o != *Traceback* ]]'
ok "truncated line fails cleanly" 'o=$(u_print "[0 %avow 0 %noun [%ok" 2>&1) && exit 1; [[ $o == u:* && $o != *Traceback* ]]'

# --- inspector ---
ok "list path joins" '[[ $(u_list_hoon tree /apps/foo) == *"/peek/tree (snoc (stab '"'"'/apps/foo'"'"') %json)"* ]]'
ok "list path trailing slash" '[[ $(u_list_hoon kids /apps/) == *"(stab '"'"'/apps'"'"')"* ]]'
ok "list path no slash" '[[ $(u_list_hoon kids apps) == *"(stab '"'"'/apps'"'"')"* ]]'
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

# --- final review: tall form, expanded-size cap, guarded reads, errors ---
ok "wrap takes tall form" '[[ $(u_wrap sell "=+  a=1  a") == *"=/  v=vase  !>  =+  a=1  a  "* ]]'
ok "wrap walks the noun, bounded by the cap" '[[ $(u_wrap sell 1) == *"?:  (gth k 65.536)  k"* && $(u_wrap sell 1) == *"(pure:m !>([%big w]))"* ]]'
ok "wrap walks before it jams" 'w=$(u_wrap sell 1); [[ ${w%%(met 3 (jam q.v))*} == *"(gth w 65.536)"* ]]'
ok "guarded wrap returns a refusal" '[[ $(u_wrap each X) == *"?:  ?=(%| -.r)  (pure:m !>([%fail p.r]))"* ]]'
ok "guarded wrap renders after the cap" 'w=$(u_wrap each X); [[ ${w%%%mime*} == *"(jam q.v)"* ]]'
ok "guarded wrap is one line" '[[ $(u_wrap each X | wc -l) -eq 1 ]]'
ok "refusal is printed as text" '[[ $(u_print "[0 %avow 0 %noun %fail '"'"'grubbery is not running'"'"']" 2>&1) == "u: grubbery is not running" ]]'
ok "bracketed refusal" '[[ $(u_print "[0 %avow 0 %noun [%fail '"'"'no dbug'"'"']]" 2>&1) == "u: no dbug" ]]'
fails "refusal fails" 'u_print "[0 %avow 0 %noun %fail '"'"'x'"'"']"'
ok "a cancelled thread is a failed scry, not a raw noun" 'o=$(u_print "[0 %avow 1 %thread-fail %cancelled 0]" 2>&1) && exit 1; [[ $o == *"the scry failed"* && $o != *avow* ]]'
ok "no answer says the thread may still run" 'o=$(u_print "" 2>&1) && exit 1; [[ $o == *"no answer in ${KHAN_WAIT} s"* ]]'
ok "big result is a lower bound" '(u_print "[0 %avow 0 %noun [%big 300000]]" 2>&1 || true) | grep -q "at least 300000 bytes"'
syn="[0 %avow 1 %thread-fail %crash [%leaf 115 121 110 116 97 120 32 101 114 114 111 114 0] [%leaf 123 49 32 49 50 48 125 0] [%rose [[58 0] 0 0] [%leaf 116 101 100 0] 0] [%leaf 104 111 111 110 0] 0]"
ok "leaves stop at the first trace frame" '[[ $(u_print "$syn" 100 30 2>&1) != *ted* && $(u_print "$syn" 100 30 2>&1) != *hoon* ]]'
ok "column is relative to the expression" '[[ $(u_print "$syn" 100 30 2>&1) == $'"'"'syntax error\n{1 20}'"'"' ]]'
ok "column past the expression is its end" '[[ $(u_print "$syn" 100 5 2>&1) == *"{1 6}"* ]]'
ok "u errors are u's" 'o=$(u_target nope 2>&1) && exit 1; [[ $o == u:* ]]'
ok "file path is built at runtime" 'h=$(u_file_hoon /code/mar/md.hoon); [[ $h == *"(stab '"'"'/code/mar'"'"')"* && $h == *"'"'"'md.hoon'"'"'"* ]]'
ok "file at the root" '[[ $(u_file_hoon /x.json) == *"(stab '"'"'/'"'"')"* ]]'
ok "file checks its name is there first" 'h=$(u_file_hoon /a/b.c); [[ ${h%%/peek/file*} == *"(~(get by files.u.fil.t) '"'"'b.c'"'"')"* ]]'
ok "file asks for its own mark, so nothing converts" '[[ $(u_file_hoon /a/b.c) == *"(snoc (snoc dir '"'"'b.c'"'"') mak.u.b)"* ]]'
ok "grubbery reads check grubbery runs" 'for h in "$(u_file_hoon /a/b)" "$(u_list_hoon kids /a)"; do [[ $h == *"?.  .^(? %gu (snoc pre %\$))"* ]] || exit 1; done'
ok "dotted dir for kids" '[[ $(u_list_hoon kids /sys/ames/usergroups/public.grp) == *"(stab '"'"'/sys/ames/usergroups/public.grp'"'"')"* ]]'
ok "tree of the root" '[[ $(u_list_hoon tree /) == *"(stab '"'"'/'"'"')"* ]]'
ok "state checks the agent runs and uses dbug" 'h=$(u_state_hoon hood); [[ $h == *"%gu"* && $h == *"agent:dbug"* && ${h%%dbug/state*} == *"%cx"* ]]'
ok "file / refused" 'o=$(main pair file / 2>&1) && exit 1; [[ $o == *"names a file"* ]]'
ok "file empty refused" 'o=$(main pair file "" 2>&1) && exit 1; [[ $o == *"names a file"* ]]'
ok "file trailing slash refused" 'o=$(main pair file /a/ 2>&1) && exit 1; [[ $o == *"names a file"* ]]'

# build.sh wait_for/dojo, extracted and run with stubs (no ship, no tmux)
bf=$(sed -n '/^fl()/,/^has_desk()/p' "$here/../platform/build.sh" | sed '$d')
bt() { # body: run wait_for/dojo with every ship call stubbed
  ( die() { echo "die: $*" >&2; exit 1; }; say() { :; }; sleep() { :; }
    FLEET_SESSION=x ship=pex SET=dev; F=: ; U=:
    eval "$bf"; eval "$1" )
}
ok "wait_for gives up after 3 crashes" 'o=$(bt '"'"'alive() { return 1; }; F() { :; }; wait_for h 1500'"'"' 2>&1) && exit 1; [[ $o == *"crashed 3 times"* ]]'
ok "wait_for survives one crash" 'bt '"'"'n=0; alive() { n=$((n+1)); [[ $n -gt 1 ]]; }; F() { :; }; ustub() { echo %.y; }; U=ustub; wait_for h 60'"'"''
ok "wait_for deadline is wall time" 'o=$(bt '"'"'alive() { return 0; }; U() { echo %.n; }; SECONDS=0; sleep() { SECONDS=$((SECONDS+100)); }; wait_for h 150'"'"' 2>&1) && exit 1; [[ $o == *"timed out after 150"* ]]'
esc=$'\e'
ok "compile report read through colour codes" 'bt "log=$T/l; printf %s\\\\n \"${esc}[33m>>  grubbery: 4 files under /code did not compile; the explorer\" > \$log; [[ \$(not_compiled) == 4 ]]"'
ok "compile report split by a wrap" 'bt "log=$T/l; printf %s\\\\r\\\\n \"grubbery: 12 files under /co\" \"de did not compile\" > \$log; [[ \$(not_compiled) == 12 ]]"'
ok "last compile report wins" 'bt "log=$T/l; printf %s\\\\n \"grubbery: 9 files under /code did not compile\" \"grubbery: 4 files under /code did not compile\" > \$log; [[ \$(not_compiled) == 4 ]]"'
ok "no compile report is 0" 'bt "log=$T/none; [[ \$(not_compiled) == 0 ]]"'
ok "known count passes" 'bt "log=$T/l; bad=4; printf %s\\\\n \"grubbery: 4 files under /code did not compile\" > \$log; check_compiled"'
ok "a new count stops the build" 'o=$(bt "log=$T/l; bad=4; printf %s\\\\n \"grubbery: 5 files under /code did not compile\" > \$log; check_compiled" 2>&1) && exit 1; [[ $o == *"reports 5"*"expects 4"* ]]'
ok "a missing report stops a build that expects failures" 'o=$(bt "log=$T/none; bad=4; check_compiled" 2>&1) && exit 1; [[ $o == *"reports 0"* ]]'
ok "the bare boot is not golden" 'bt "snap_path() { echo $T/snaps/\$2.tar.zst; }; mkdir -p $T/snaps; : > $T/snaps/golden.tar.zst; bare_snap; [[ -f $T/snaps/bare.tar.zst && ! -e $T/snaps/golden.tar.zst ]]"'
ok "build has no rm before its final snap" '! grep -q "rm -f \"\$(snap_path" "$here/../platform/build.sh"'
ok "build removes its download dir" 'grep -q "trap .rm -rf \"\$src\". EXIT" "$here/../platform/build.sh"'
ok "build dies when the base mount never appears" 'grep -q "the mount of %base did not appear" "$here/../platform/build.sh"'
ok "dojo refuses a dead ship" 'o=$(bt '"'"'alive() { return 1; }; dojo hi'"'"' 2>&1) && exit 1; [[ $o == *"~pex is not running"* ]]'

# --- platform guard ---
mkdir -p "$FLEET_HOME/snaps/pair"; : > "$FLEET_HOME/snaps/pair/golden.tar.zst"
ok "build refuses a set that has a golden" 'out=$(PLATFORM_SET=pair FLEET_HOME=$FLEET_HOME FLEET_CONF=$FLEET_CONF "$here/../platform/build.sh" 2>&1) && exit 1; [[ $out == *"already has a golden"* && $out == *"fleet archive"* && $out == *"delete $FLEET_HOME/snaps/pair"* ]]'
rm "$FLEET_HOME/snaps/pair/golden.tar.zst"
ok "build refuses a pier left by a failed build" 'out=$(PLATFORM_SET=pair FLEET_HOME=$FLEET_HOME FLEET_CONF=$FLEET_CONF "$here/../platform/build.sh" 2>&1) && exit 1; [[ $out == *"exists from an earlier build"* ]]'

# --- summary ---
echo "unit: $pass passed, $fail failed"
(( fail == 0 ))
