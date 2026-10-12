#!/usr/bin/env bash
# test.sh: run grubbery's own Hoon suites (desk/tests) from outside the
# grubbery repo, against any checkout.
#
#   test.sh offline [suite ...]          no ship, through vere eval (~25 s)
#   test.sh ship <pier> [setup|suite ...]  on a fleet ship's test desk
#
# GRUBBERY names the checkout (default ~/software/groundwire/grubbery). A
# suite is a file name in desk/tests without .hoon. The kit resolves the
# conf's paths relative to the conf, so this runs from a scratch dir that
# holds hoon-test.conf and a link to the checkout's desk/: nothing is
# written into the checkout. desk/tests/lib/quiz.hoon is not run: it
# imports lattice-quiz, which grubbery's desk does not ship.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
kit=$(cd "$here/../../kit" && pwd)
G=$(cd "${GRUBBERY:-$HOME/software/groundwire/grubbery}" && pwd)
[[ -d $G/desk/tests ]] || { echo "test.sh: no desk/tests in $G (set GRUBBERY)" >&2; exit 2; }
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
ln -s "$here/hoon-test.conf" "$w/hoon-test.conf"
ln -s "$G/desk" "$w/desk"
cd "$w"

case ${1:-} in
  offline)
    shift
    if (($#)); then names=("$@"); else
      names=()
      for f in desk/tests/*.hoon; do n=${f#desk/tests/}; names+=("${n%.hoon}"); done
    fi
    mkdir out; pids=()
    for n in "${names[@]}"; do
      python3 -I "$kit/offline-test.py" "desk/tests/$n.hoon" > "out/$n" 2>&1 &
      pids+=($!)
    done
    fail=0
    for i in "${!names[@]}"; do
      n=${names[i]}; rc=0; wait "${pids[i]}" || rc=$?
      printf '%-10s %s\n' "$n" "$(tail -1 "out/$n")"
      ((rc == 0)) || { fail=1; sed -n '1,40p' "out/$n"; }
    done
    exit $fail ;;
  ship)
    shift
    exec "$kit/hoon-test.sh" "$@" ;;
  *)
    sed -n '4,6p' "$here/test.sh" | sed 's/^# //' >&2; exit 2 ;;
esac
