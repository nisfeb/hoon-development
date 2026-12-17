#!/usr/bin/env bash
# new-project-unit.sh: new-project's fast checks. No ship, tmux or vere:
# the fleet, build.sh, u, the dojo, the kit and the offline runner are
# stubbed and record what they did in a trace. Git is real, in temp dirs.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export FLEET_HOME=$T/home FLEET_CONF=$T/conf NP_SOFTWARE=$T/software
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
R=$T/root
mkdir -p "$FLEET_CONF" "$FLEET_HOME/run" "$FLEET_HOME/piers/wes" "$FLEET_HOME/archive" "$NP_SOFTWARE/sev/.urb" "$R"
: > "$FLEET_HOME/archive/software_per.tar.zst"
echo "stock /bin/true - 32" > "$FLEET_CONF/kernels.conf"
echo "sampel-palnet-dozzod-zod" > "$FLEET_CONF/protected"
printf '# retired\nbud\n' > "$FLEET_CONF/retired"
git -C "$FLEET_CONF" init -q -b unitbranch; git -C "$FLEET_CONF" config user.name unit; git -C "$FLEET_CONF" config user.email unit@example.com
# a set that once held ~sut, since removed: its name is used for good
printf 'one stock 9200 zod\nold stock 9250 sut\n' > "$FLEET_CONF/sets.conf"
git -C "$FLEET_CONF" add -A; git -C "$FLEET_CONF" commit -qm one
printf 'one stock 9200 zod\ntwo stock 9300 nec path=nec:~/x/nec\n' > "$FLEET_CONF/sets.conf"
git -C "$FLEET_CONF" commit -qam two
source "$here/new-project"
eval "real_$(declare -f uq)"   # kept for the timeout check

TR=$T/trace
rec() { echo "$*" >> "$TR"; }
fl() { rec "fleet $*"; [[ $1 != snap ]] || rec "conf-head-at-snap $(git -C "$FLEET_CONF" log -1 --format=%s)"; }
build_set() { rec "build $name"; mkdir -p "$pier/.urb" "$FLEET_HOME/snaps/$name"; : > "$FLEET_HOME/snaps/$name/golden.tar.zst"; }
dojo() { rec "dojo $1"; case $1 in "|mount %"*) d=${1#|mount %}; mkdir -p "$pier/$d"; : > "$pier/$d/sys.kelvin" ;; esac; }
uq() { rec "u $1"; if [[ $1 == *count/noun\)* && $1 != =\(* ]]; then echo 0; else echo '%.y'; fi; }
alive() { true; }
kit() { rec "kit $*"; }
offline() { rec "offline"; [[ -f $proj/desk/app/$name.hoon ]]; }
poke_bump() { rec "poke $1"; }
listening() { printf '22\n9301\n'; }
sleep() { :; }
run() { # args -> status; trace in $TR, output in $T/out
  : > "$TR"
  ( main "$@" ) > "$T/out" 2>&1
}
n() { grep -c -- "$1" "$TR" || true; }
line() { grep -n -- "$1" "$TR" | head -1 | cut -d: -f1; }
fingerprint() { (cd "$T" && find home conf software root -path conf/.git -prune -o -print0 | sort -z | xargs -0 -r stat -c '%n %s %Y' ; git -C "$FLEET_CONF" rev-parse HEAD); }

pass=0 fail=0
ok() { if ( eval "$2" ) >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1" >&2; fi; }
fails() { if ( eval "$2" ) >/dev/null 2>&1; then fail=$((fail+1)); echo "FAIL (should fail): $1" >&2; else pass=$((pass+1)); fi; }

# --- names ---
for bad in Bad 1abc a_b 'a b' -x ''; do fails "name '$bad' refused" "run '$bad' --root '$R' --dry-run"; done
for good in a ab-1 my-app x9; do ok "name $good accepted" "run $good --root '$R' --dry-run"; done
ok "a bad name says why" 'run Bad --root "$R"; grep -q "bad name" "$T/out"'

# --- refusals ---
mkdir "$R/taken"
fails "an existing project dir" 'run taken --root "$R"'
ok "and names it" 'run taken --root "$R"; grep -q "$R/taken exists" "$T/out"'
fails "an existing set" 'run two --root "$R"'
ok "and names it" 'run two --root "$R"; grep -q "fleet set .two. exists" "$T/out"'
mkdir -p "$FLEET_HOME/snaps/gone"
fails "an old set's snapshots" 'run gone --root "$R"'
fails "a missing root" 'run fine --root "$T/nope"'
fails "an unknown option" 'run fine --root "$R" --wat'
ok "refusals touch nothing" '[[ -z $(ls "$FLEET_HOME/piers" | grep -v wes) && $(n .) == 0 ]]'

# --- chosen names and ports avoid used ones ---
# galaxy order: zod nec bud wes sev per sut let; every one before let is
# used by a set (zod), a path= ship (nec), retired (bud), a pier (wes),
# a pier under ~/software (sev), an archive (per), sets.conf history (sut)
ok "picks the first unused galaxy" '[[ $(pick_ship) == let ]]'
ok "skips a listening port above every set" '[[ $(pick_port) == 9302 ]]'
ok "dry run names the ship and port" 'run fine --root "$R" --dry-run; grep -q "ship ~let, port 9302" "$T/out"'

# --- dry run changes nothing ---
before=$(fingerprint)
run dryapp --root "$R" --dry-run || true
ok "dry run: exit 0" 'run dryapp --root "$R" --dry-run'
ok "dry run: every step printed" '[[ $(grep -c "^new-project: \[[1-9]/9\]" "$T/out") == 9 ]]'
ok "dry run: nothing changed" '[[ $(fingerprint) == "$before" ]]'
ok "dry run: no ship, build or git work" '[[ $(n .) == 0 ]]'

# --- a whole run, stubbed ---
run app --root "$R" > /dev/null || { cat "$T/out" >&2; true; }
P=$R/app
cp "$TR" "$T/full"
ok "run: exit 0" '[[ -d $P/.git ]] && grep -q "project app is ready" "$T/out"'
for f in desk/app/app.hoon desk/sur/app.hoon desk/lib/app.hoon desk/mar/app/action.hoon desk/tests/lib/app.hoon desk/tests/app/app.hoon \
         desk/lib/dbug.hoon desk/lib/default-agent.hoon desk/lib/skeleton.hoon desk/lib/test-agent.hoon desk/mar/noun.hoon \
         desk/sys.kelvin desk/desk.bill .gitignore README.md TESTING.md hoon-test.conf scripts/offline-tests.sh \
         scripts/hoon-test-kit/hoon-test.sh scripts/hoon-test-kit/offline-test.py scripts/hoon-test-kit/.kit-version; do
  ok "run: $f exists" "[[ -s \$P/$f ]]"
done
ok "run: no placeholder left" '! grep -rq "@@" "$P" --exclude-dir=.git --exclude-dir=hoon-test-kit && [[ -z $(find "$P" -name "*@@*") ]]'
ok "run: kelvin 408" '[[ $(cat "$P/desk/sys.kelvin") == "[%zuse 408]" ]]'
ok "run: desk.bill starts the agent" '[[ $(cat "$P/desk/desk.bill") == "~[%app]" ]]'
ok "run: the mark is app-action" 'grep -q "%app-action" "$P/desk/app/app.hoon"'
ok "run: the conf's test desk" 'grep -qx "DESK=app-test" "$P/hoon-test.conf"'
ok "run: TESTING.md names the ship and port" 'grep -q "~let" "$P/TESTING.md" && grep -q "localhost:9302" "$P/TESTING.md"'
ok "run: offline-tests.sh is executable" '[[ -x $P/scripts/offline-tests.sh ]]'
ok "run: repo on master, nisfeb identity" '[[ $(git -C "$P" branch --show-current) == master && $(git -C "$P" config user.email) == business@nisfeb.com && $(git -C "$P" config user.name) == nisfeb ]]'
ok "run: one commit, by nisfeb" '[[ $(git -C "$P" rev-list --count HEAD) == 1 && $(git -C "$P" log -1 --format=%ae) == business@nisfeb.com ]]'
ok "run: commit subject" '[[ $(git -C "$P" log -1 --format=%s) == "feat: initial app desk with fleet set and tests" ]]'
ok "run: commit body lines fit" '! git -C "$P" log -1 --format=%B | awk "length > 72" | grep -q .'
ok "run: no trailers" '! git -C "$P" log -1 --format=%B | grep -qi "co-authored\|generated"'
ok "run: tree clean after commit" '[[ -z $(git -C "$P" status --porcelain) ]]'
ok "run: the set line" 'grep -qx "app  stock  9302  let  # new-project root=$R/app" "$FLEET_CONF/sets.conf"'
ok "run: the set line committed" '[[ $(git -C "$FLEET_CONF" log -1 --format=%s) == "feat: add fleet set app (~let, port 9302)" ]] && git -C "$FLEET_CONF" diff --quiet HEAD'
ok "run: steps in order" '(( $(line "^offline") < $(line "^build app") && $(line "^build app") < $(line "^dojo |install our %app") && $(line "^dojo |install our %app") < $(line "^kit setup") && $(line "^kit setup") < $(line "^kit $") && $(line "^kit $") < $(line "^fleet snap app compiled") && $(line "^fleet snap app compiled") < $(line "^poke 2") && $(line "^poke 2") < $(line "^fleet down app") ))'
ok "run: the desk copied into the mount" '[[ -f $FLEET_HOME/piers/let/app/app/app.hoon ]]'
ok "run: committed before install" '(( $(line "^dojo |commit %app") < $(line "^dojo |install our %app") ))'
ok "run: the test desk made" '[[ $(n "^dojo |new-desk %app-test") == 1 ]]'
ok "run: progress lines with timing" '[[ $(grep -c "^new-project: \[[1-9]/9\].*elapsed" "$T/out") == 9 && $(grep -c "done in" "$T/out") == 9 ]]'
L=a-very-long-project-name-that-runs-past-the-lint
ok "run: a long name still makes lint-sized commits" 'run $L --root "$R"; [[ $(git -C "$R/$L" log -1 --format=%s) == "feat: initial desk with fleet set and tests" ]] && ! git -C "$R/$L" log -1 --format=%B | awk "length > 72" | grep -q . && ! git -C "$FLEET_CONF" log -1 --format=%B | awk "length > 72" | grep -q .'
[[ $(git -C "$FLEET_CONF" log -1 --format=%s) != "feat: add a fleet set for a new project" ]] || git -C "$FLEET_CONF" reset -q --hard HEAD~1
ok "run: no-commit-set leaves the line uncommitted" 'run app2 --root "$R" --no-commit-set; grep -q "^app2 " "$FLEET_CONF/sets.conf" && ! git -C "$FLEET_CONF" diff --quiet HEAD'
git -C "$FLEET_CONF" checkout -q sets.conf
ok "run: a later project gets a new ship and port" 'run app3 --root "$R" --no-commit-set; grep -Eq "^app3  stock  9303  [a-z]{3}  # new-project root=$R/app3$" "$FLEET_CONF/sets.conf" && ! grep -Eq "^app3  stock  [0-9]+  (let|ful) " "$FLEET_CONF/sets.conf"'
git -C "$FLEET_CONF" checkout -q sets.conf

# --- failures exit non-zero and say where ---
build_set() { rec "build $name"; return 1; }
fails "a failed build fails the run" 'run broken --root "$R" --no-commit-set'
ok "and says which step" 'run broken2 --root "$R" --no-commit-set; grep -q "FAILED at step 4" "$T/out"'
ok "and makes no commit" '! git -C "$R/broken2" rev-parse HEAD'
git -C "$FLEET_CONF" checkout -q sets.conf
build_set() { rec "build $name"; mkdir -p "$pier"; }
offline() { rec offline; return 1; }
fails "failing offline tests stop before the set exists" 'run broken3 --root "$R"'
ok "and nothing is built" 'run broken4 --root "$R"; [[ $(n "^build") == 0 ]] && ! grep -q "^broken4 " "$FLEET_CONF/sets.conf"'

# --- the sets.conf commit comes last ---
build_set() { rec "build $name"; mkdir -p "$pier/.urb" "$FLEET_HOME/snaps/$name"; : > "$FLEET_HOME/snaps/$name/golden.tar.zst"; }
offline() { rec "offline"; [[ -f $proj/desk/app/$name.hoon ]]; }
git -C "$FLEET_CONF" checkout -q sets.conf
run late --root "$R" || cat "$T/out" >&2
ok "commit: not yet made at the compiled snapshot" '! grep -q "^conf-head-at-snap feat: add fleet set late" "$TR" && grep -q "^conf-head-at-snap" "$TR"'
ok "commit: made by the end" '[[ $(git -C "$FLEET_CONF" log -1 --format=%s) == "feat: add fleet set late (~"* ]]'
ok "commit: names the branch it lands on" 'grep -q "on branch unitbranch" "$T/out" && tail -1 "$T/out" | grep -q "unitbranch"'
ok "commit: the set line carries the marker" 'grep -Eq "^late  stock  [0-9]+  [a-z]{3}  # new-project root=$R/late$" "$FLEET_CONF/sets.conf"'
ok "commit: the project carries the marker" 'grep -qx "set=late" "$R/late/.new-project" && grep -qx "proj=$R/late" "$R/late/.new-project"'
ok "commit: the marker records the first commit" 'grep -qx "first=$(git -C "$R/late" rev-parse HEAD)" "$R/late/.new-project"'
ok "commit: the marker is ignored, the tree clean" '[[ -z $(git -C "$R/late" status --porcelain) ]]'
ok "commit: the index matches HEAD after the set commit" 'git -C "$FLEET_CONF" diff --cached --quiet'
ok "dry run names the branch" 'run dryb --root "$R" --dry-run; grep -q "unitbranch" "$T/out"'
head_before=$(git -C "$FLEET_CONF" rev-parse HEAD)
kit() { rec "kit $*"; [[ $* != "" ]]; }   # the ship suites fail
fails "a failed ship suite fails the run" 'run late2 --root "$R"'
ok "and sets.conf stays uncommitted, the line in place" '[[ $(git -C "$FLEET_CONF" rev-parse HEAD) == "$head_before" ]] && grep -q "^late2 " "$FLEET_CONF/sets.conf"'
kit() { rec "kit $*"; }

# --- failure prints the cleanup ---
[[ -z ${NP_UNIT_SHOW:-} ]] || cat "$T/out" >&2
ok "failure: prints the cleanup command" 'grep -q "new-project --cleanup late2 --root $R" "$T/out"'
ok "failure: and the steps by hand" 'grep -q "fleet down late2" "$T/out" && grep -q "rm -rf .*piers/" "$T/out" && grep -q "snaps/late2" "$T/out" && grep -q "sets.conf" "$T/out" && grep -q "retired" "$T/out" && grep -q "rm -rf .*$R/late2" "$T/out"'

# --- --cleanup ---
cleanup() { : > "$TR"; ( main --cleanup "$@" ) > "$T/out" 2>&1; }
s2=$(sed -n "s/^late2  stock  [0-9]*  \([a-z]*\)  # new-project root=.*/\1/p" "$FLEET_CONF/sets.conf")
: > "$FLEET_HOME/run/$s2.build.log"
ok "cleanup: the failed run" 'cleanup late2 --root "$R"'
ok "cleanup: stopped the set" '[[ $(n "^fleet down late2$") == 1 ]]'
ok "cleanup: pier, snaps, run files gone" '[[ ! -e $FLEET_HOME/piers/$s2 && ! -e $FLEET_HOME/snaps/late2 && ! -e $FLEET_HOME/run/$s2.build.log ]]'
ok "cleanup: sets.conf line gone, others kept" '! grep -q "^late2 " "$FLEET_CONF/sets.conf" && grep -q "^one " "$FLEET_CONF/sets.conf" && grep -q "^late " "$FLEET_CONF/sets.conf"'
ok "cleanup: project dir gone" '[[ ! -e $R/late2 ]]'
ok "cleanup: ship retired" '[[ -n $s2 ]] && grep -qw "$s2" "$FLEET_CONF/retired"'
ok "cleanup: other piers untouched" '[[ -d $FLEET_HOME/piers/wes ]]'
ok "cleanup: progress lines" 'grep -q "^new-project: \[1/" "$T/out"'
fails "cleanup: a set it did not make" 'cleanup two --root "$R"'
ok "cleanup: and leaves it alone" 'cleanup two --root "$R"; grep -q "^two " "$FLEET_CONF/sets.conf" && [[ $(n "^fleet") == 0 ]]'
fails "cleanup: a project dir without the marker" 'cleanup taken --root "$R"'
ok "cleanup: and leaves it" '[[ -d $R/taken ]]'
fails "cleanup: nothing by that name" 'cleanup nothing-here --root "$R"'
fails "cleanup: a bad name" 'cleanup Bad --root "$R"'
ok "cleanup: a project with only its first commit" 'cleanup late --root "$R" && [[ ! -e $R/late ]] && ! grep -q "^late " "$FLEET_CONF/sets.conf"'
git -C "$FLEET_CONF" checkout -q sets.conf
run more --root "$R" --no-commit-set; echo x > "$R/more/x"; git -C "$R/more" add x; git -C "$R/more" commit -qm "feat: more"
fails "cleanup: a project with work past the first commit" 'cleanup more --root "$R"'
ok "cleanup: and leaves it" '[[ -d $R/more ]] && grep -q "^more " "$FLEET_CONF/sets.conf"'
git -C "$FLEET_CONF" checkout -q sets.conf

# --- the sets.conf commit holds only this run's line ---
run solo1 --root "$R" --no-commit-set              # leaves a marked line uncommitted
echo "# a hand edit, uncommitted" >> "$FLEET_CONF/sets.conf"
run solo2 --root "$R" || cat "$T/out" >&2
ok "two marked lines: the run succeeds" '[[ $(git -C "$FLEET_CONF" log -1 --format=%s) == "feat: add fleet set solo2 (~"* ]]'
ok "two marked lines: the commit adds only its own line" '[[ $(git -C "$FLEET_CONF" show --format= HEAD -- sets.conf | grep -c "^+[^+]") == 1 ]] && git -C "$FLEET_CONF" show --format= HEAD -- sets.conf | grep -q "^+solo2 " && ! git -C "$FLEET_CONF" show --format= HEAD -- sets.conf | grep -q "^-[^-]"'
ok "two marked lines: the other line and the hand edit stay uncommitted" 'git -C "$FLEET_CONF" diff HEAD -- sets.conf | grep -q "^+solo1 " && git -C "$FLEET_CONF" diff HEAD -- sets.conf | grep -q "^+# a hand edit" && ! git -C "$FLEET_CONF" diff HEAD -- sets.conf | grep -q "^[-+]solo2"'
ok "two marked lines: the index holds HEAD" 'git -C "$FLEET_CONF" diff --cached --quiet'
ok "two marked lines: the commit touched only sets.conf" '[[ $(git -C "$FLEET_CONF" show --format= --name-only HEAD) == sets.conf ]]'
git -C "$FLEET_CONF" checkout -q sets.conf

# --- --cleanup finds the project by the recorded path, never by --root alone ---
mkdir -p "$T/elsewhere"
run lost --root "$R" --no-commit-set || true
cp -a "$R/lost" "$T/lost-copy"; rm -rf "$R/lost"
sl=$(awk '$1 == "lost" {print $4}' "$FLEET_CONF/sets.conf")
fails "cleanup: the set's recorded project dir is missing" 'cleanup lost --root "$R"'
ok "cleanup: and touches nothing" 'cleanup lost --root "$R"; grep -q "^lost " "$FLEET_CONF/sets.conf" && [[ -d $FLEET_HOME/piers/$sl && -d $FLEET_HOME/snaps/lost && $(n "^fleet") == 0 ]] && ! grep -qw "$sl" "$FLEET_CONF/retired"'
ok "cleanup: and says why" 'cleanup lost --root "$R"; grep -q "$R/lost" "$T/out"'
fails "cleanup: another --root than the recorded one" 'cleanup lost --root "$T/elsewhere"'
mv "$T/lost-copy" "$R/lost"
sed -i "s/^set=lost$/set=other/" "$R/lost/.new-project"
fails "cleanup: a marker for another set" 'cleanup lost --root "$R"'
sed -i "s/^set=other$/set=lost/" "$R/lost/.new-project"
sed -i "s#^proj=.*#proj=$T/elsewhere/lost#" "$R/lost/.new-project"
fails "cleanup: a marker for another path" 'cleanup lost --root "$R"'
sed -i "s#^proj=.*#proj=$R/lost#" "$R/lost/.new-project"
ok "cleanup: works once the marker matches" 'cleanup lost && [[ ! -e $R/lost && ! -e $FLEET_HOME/piers/$sl ]]'
git -C "$FLEET_CONF" checkout -q sets.conf

# --- --cleanup refuses a project holding real work ---
work() { # name setup -> make a project, apply setup, expect a refusal naming why
  run "$1" --root "$R" --no-commit-set
  ( cd "$R/$1" && eval "$2" ) >/dev/null 2>&1
  cleanup "$1" --root "$R"
}
for c in "modified|echo x >> README.md|uncommitted" \
         "untracked|echo x > notes.txt|uncommitted" \
         "ignored|mkdir -p .urb && echo x > .urb/y|uncommitted" \
         "branch|git branch other|branch" \
         "stash|echo x >> README.md && git stash -q|stash" \
         "remote|git remote add origin https://example.com/x.git|remote" \
         "commit|echo x > x && git add x && git commit -qm x|HEAD"; do
  IFS='|' read -r what setup why <<< "$c"
  ok "cleanup: refuses a project with a $what" '! work "w-$what" "$setup"'
  ok "cleanup: names it ($what)" 'grep -qi "$why" "$T/out"'
  ok "cleanup: and leaves it ($what)" '[[ -d $R/w-$what ]] && grep -q "^w-$what " "$FLEET_CONF/sets.conf"'
done
git -C "$FLEET_CONF" checkout -q sets.conf
build_set() { rec "build $name"; mkdir -p "$pier/.urb"; return 1; }
run nocommit --root "$R" --no-commit-set || true
echo mine > "$R/nocommit/mine.txt"
fails "cleanup: a failed run's dir with a file added" 'cleanup nocommit --root "$R"'
ok "cleanup: and leaves it" '[[ -f $R/nocommit/mine.txt ]]'
rm "$R/nocommit/mine.txt"
ok "cleanup: the failed run's dir as made" 'cleanup nocommit --root "$R" && [[ ! -e $R/nocommit ]]'
build_set() { rec "build $name"; mkdir -p "$pier/.urb" "$FLEET_HOME/snaps/$name"; : > "$FLEET_HOME/snaps/$name/golden.tar.zst"; }
git -C "$FLEET_CONF" checkout -q sets.conf

# --- --cleanup minors ---
run up1 --root "$R" --no-commit-set
su=$(awk '$1 == "up1" {print $4}' "$FLEET_CONF/sets.conf")
king_pid() { [[ ${1##*/} != "$su" ]] || echo 4242; }
fails "cleanup: a ship still running after fleet down" 'cleanup up1 --root "$R"'
ok "cleanup: then deletes nothing and retires nothing" '[[ -d $FLEET_HOME/piers/$su && -d $R/up1 ]] && ! grep -qw "$su" "$FLEET_CONF/retired"'
unset -f king_pid; source <(sed -n "/^king_pid()/,/^}/p" "$here/fleet/fleet")
mkdir -p "$FLEET_HOME/claims"; echo someone > "$FLEET_HOME/claims/up1"
fails "cleanup: a set claimed by someone else" 'cleanup up1 --root "$R"'
ok "cleanup: and the claim stays" '[[ $(cat "$FLEET_HOME/claims/up1") == someone && -d $R/up1 ]]'
echo "$FLEET_WHO" > "$FLEET_HOME/claims/up1"
printf 'bud' > "$FLEET_CONF/retired"   # no newline at the end
ok "cleanup: a set claimed by this tool" 'cleanup up1 --root "$R" && [[ ! -e $FLEET_HOME/claims/up1 ]]'
ok "cleanup: the retired append is newline-safe" 'grep -qx bud "$FLEET_CONF/retired" && grep -qx "$su" "$FLEET_CONF/retired"'
git -C "$FLEET_CONF" checkout -q sets.conf

# --- round 3: own repo, basename, a scaffold that fails before git init ---
mkdir -p "$T/nested"; git -C "$T/nested" init -q
run nest --root "$T/nested" --no-commit-set
rm -rf "$T/nested/nest/.git"
fails "cleanup: a project dir that is not its own git repo" 'cleanup nest --root "$T/nested"'
ok "cleanup: says so, and leaves it" 'cleanup nest --root "$T/nested"; grep -q "not its own git repo" "$T/out" && [[ -d $T/nested/nest ]]'
git -C "$FLEET_CONF" checkout -q sets.conf
run bn --root "$R" --no-commit-set
mv "$R/bn" "$R/bn-x"
sed -i "s#^proj=.*#proj=$R/bn-x#" "$R/bn-x/.new-project"
sed -i "s#root=$R/bn\$#root=$R/bn-x#" "$FLEET_CONF/sets.conf"
fails "cleanup: a recorded path not named after the set" 'cleanup bn'
ok "cleanup: says so, and leaves it" 'cleanup bn; grep -q "not named" "$T/out" && [[ -d $R/bn-x ]] && grep -q "^bn " "$FLEET_CONF/sets.conf"'
git -C "$FLEET_CONF" checkout -q sets.conf
rsync() { return 1; }
run early --root "$R" || true
unset -f rsync
ok "scaffold failing before git init: no --cleanup command" '! grep -q -- "--cleanup" "$T/out"'
ok "scaffold failing before git init: by-hand removal of the dir" 'grep -q "rm -rf .*$R/early" "$T/out" && [[ ! -d $R/early/.git ]]'

# --- small things ---
ok "sed replacement escapes # & \\ /" '[[ $(printf x | sed "s#x#$(sed_esc "a#b&c\\d/e")#") == "a#b&c\\d/e" ]]'
mkdir -p "$T/nogit"; cp "$FLEET_CONF"/{kernels.conf,protected,retired,sets.conf} "$T/nogit/"
fails "a FLEET_CONF outside git" 'FLEET_CONF=$T/nogit run ng --root "$R"'
ok "says so" 'FLEET_CONF=$T/nogit run ng --root "$R"; grep -q "not in a git repo" "$T/out"'
mkdir -p "$T/ignored"; cp "$FLEET_CONF"/{kernels.conf,protected,retired,sets.conf} "$T/ignored/"
git -C "$T/ignored" init -q -b main; git -C "$T/ignored" config user.name unit; git -C "$T/ignored" config user.email unit@example.com
printf 'sets.conf\n' > "$T/ignored/.gitignore"
git -C "$T/ignored" add .gitignore kernels.conf protected retired; git -C "$T/ignored" commit -qm init
ok "an untracked/gitignored sets.conf leaves the line uncommitted" 'FLEET_CONF=$T/ignored run ig --root "$R" && grep -q "^ig " "$T/ignored/sets.conf" && grep -q "left uncommitted" "$T/out"'
printf '#!/bin/sh\nexec sleep 20\n' > "$T/slow-u"; chmod +x "$T/slow-u"
ok "uq gives up after its timeout" 's0=$(date +%s); U=$T/slow-u NP_UQ_TIMEOUT=1 real_uq x; (( $(date +%s) - s0 < 5 ))'

echo "new-project unit: $pass passed, $fail failed"
((fail == 0))
