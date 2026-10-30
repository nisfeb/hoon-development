#!/usr/bin/env bash
# build.sh: build the dev platform set: fresh fake ships, each with the
# %unix desk and grubbery (pinned in grubbery.ref) installed, saved as the
# set's golden snapshot. Takes about 15 to 25 minutes a ship; the ships of
# a set are built one after another. GRUBBERY_SRC=<checkout> installs the
# desk/ of a local grubbery checkout instead of the pin (for grubbery's own
# development; GRUBBERY_BAD overrides the expected compile-failure count).
# Sourced (platform/unit.sh), it only defines its functions.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd); root=$(cd "$here/.." && pwd)
F=$root/fleet/fleet; U=$root/bridge/u
SET=${PLATFORM_SET:-dev}
read -r repo ref bad < "$here/grubbery.ref"  # bad: files under /code known not to compile
bad=${GRUBBERY_BAD:-$bad}
source "$F"
ship= pier= log= src=  # the ship being built (use_ship), grubbery's download
gdesk= glabel=$repo@$ref  # the grubbery desk to copy, and what it is

use_ship() { # ship: make it the one the functions below act on
  ship=$1; pier=$(ship_pier "$SET" "$ship")
  log=$FLEET_HOME/run/$ship.build.log  # the ship's terminal, for grubbery's compile report
}
fl() { "$F" "$@"; }                     # the fleet command
uq() { "$U" "$SET:$ship" "$1"; }        # u on the ship being built
alive() { tmux list-windows -t "=$FLEET_SESSION" -F '#W' 2>/dev/null | grep -qx "$ship"; }
dojo() { # type one line into the ship's dojo
  alive || die "~$ship is not running; its window is gone (vere crash?)"
  tmux send-keys -t "=$FLEET_SESSION:$ship" -l "$1"
  tmux send-keys -t "=$FLEET_SESSION:$ship" Enter
}
wait_for() { # hoon-loobean seconds: poll until u prints %.y; revives a dead ship
  local deadline=$((SECONDS + $2)) crashes=0
  while ((SECONDS < deadline)); do
    # vere 4.6's king segfaulted here when khan's socat hung up on a ship
    # busy compiling grubbery (fleet's khan now waits longer); the event log
    # is intact, so bring the ship back and keep waiting, but not forever
    if ! alive; then
      ((++crashes < 3)) || die "~$ship crashed $crashes times while waiting for: $1"
      say "~$ship died (vere crash, $crashes); restarting it"; fl up "$SET"; watch_ship
    fi
    [[ $(uq "$1" 2>/dev/null) == '%.y' ]] && return 0
    sleep 5
  done
  die "timed out after $2 s waiting for: $1"
}
watch_ship() { # copy the ship's terminal into $log (again after a restart)
  tmux pipe-pane -o -t "=$FLEET_SESSION:$ship" "cat >> $(printf %q "$log")"
}
not_compiled() { # -> the count in grubbery's last compile report in $log (0 if none)
  local n
  n=$(sed 's/\x1b\[[0-9;]*[A-Za-z]//g' "$log" 2>/dev/null | tr -d '\r\n' |
    grep -oE 'grubbery: [0-9]+ files under /code did not compile' | tail -1 | grep -oE '[0-9]+' || true)
  echo "${n:-0}"
}
check_compiled() { # die unless grubbery reports the known number of failed files
  local n; n=$(not_compiled)
  [[ $n == "${bad:-0}" ]] || die "~$ship: grubbery reports $n files under /code that did not compile; grubbery.ref (or GRUBBERY_BAD) expects ${bad:-0} (see platform/README.md and $log)"
}
bare_snap() { # keep fleet golden's bare boot as bare, so golden means a whole platform
  mv "$(snap_path "$SET" golden)" "$(snap_path "$SET" bare)"
}
has_desk() { echo ".^(? %cu /(scot %p our)/$1/(scot %da now)/sys/kelvin)"; }
running() { echo ".^(? %gu /(scot %p our)/$1/(scot %da now)/\$)"; }
new_desk() { # name: |new-desk and |mount, then wait for the mount
  local i
  dojo "|new-desk %$1"; wait_for "$(has_desk "$1")" 120
  dojo "|mount %$1"
  for ((i = 0; i < 60; i++)); do [[ -f $pier/$1/sys.kelvin ]] && return 0; sleep 1; done
  die "the mount of %$1 did not appear at $pier/$1"
}

fetch_grubbery() { # -> $gdesk: the pinned desk, from grubbery's tarball
  src=$(mktemp -d); trap 'rm -rf "$src"' EXIT
  gh api "repos/$repo/tarball/$ref" > "$src/g.tgz"
  gzip -dc "$src/g.tgz" | tar -xf - -C "$src"
  gdesk=$(echo "$src"/*/desk)
}
local_grubbery() { # -> $gdesk: $GRUBBERY_SRC/desk, no download
  local c
  [[ -f $GRUBBERY_SRC/desk/sys.kelvin ]] || die "GRUBBERY_SRC=$GRUBBERY_SRC has no desk/sys.kelvin"
  gdesk=$(cd "$GRUBBERY_SRC/desk" && pwd)
  c=$(git -C "$GRUBBERY_SRC" describe --always --dirty 2>/dev/null || echo 'not git')
  glabel="$GRUBBERY_SRC ($c)"
}
get_grubbery() { if [[ -n ${GRUBBERY_SRC:-} ]]; then local_grubbery; else fetch_grubbery; fi; }
make_unix() { "$root/desk/scripts/make-desk.sh" "$pier"; }
check_new() { # every ship of the set: refuse a pier left from an earlier build
  local s
  [[ -z ${GRUBBERY_SRC:-} || -f $GRUBBERY_SRC/desk/sys.kelvin ]] || die "GRUBBERY_SRC=$GRUBBERY_SRC has no desk/sys.kelvin"
  [[ ! -f $(snap_path "$SET" golden) ]] || die "set $SET already has a golden; to rebuild, archive its piers (fleet archive <pier>) and delete $(dirname "$(snap_path "$SET" golden)")"
  for s in $(set_ships "$SET"); do
    use_ship "$s"
    [[ ! -e $pier ]] || die "$pier exists from an earlier build; archive it (fleet archive $pier) and delete $(dirname "$(snap_path "$SET" golden)") to rebuild"
  done
}
install_ship() { # ship: grubbery and %unix on one running ship of the set
  local i
  use_ship "$1"
  say "~$ship: installing grubbery $glabel"
  new_desk grubbery
  cp -R "$gdesk"/. "$pier/grubbery/"
  dojo "|commit %grubbery"
  dojo "|install our %grubbery"
  wait_for "$(running grubbery)" 1500

  say "~$ship: installing %unix"
  new_desk unix
  dojo "|mount %base"  # make-desk.sh copies sys.kelvin and the marks from it
  for ((i = 0; i < 60; i++)); do [[ -f $pier/base/sys.kelvin ]] && break; sleep 1; done
  [[ -f $pier/base/sys.kelvin ]] || die "the mount of %base did not appear at $pier/base"
  make_unix
  dojo "|commit %unix"
  wait_for ".^(? %cu /(scot %p our)/unix/(scot %da now)/lib/unix/hoon)" 120
}
build() {
  local s ships
  ships=$(set_ships "$SET")
  check_new
  say "booting set $SET"
  fl golden "$SET"
  bare_snap
  for s in $ships; do use_ship "$s"; : > "$log"; watch_ship; done
  get_grubbery
  for s in $ships; do install_ship "$s"; done

  say "saving the platform as golden"
  for s in $ships; do
    use_ship "$s"
    wait_for "$(running grubbery)" 300  # not a dead or half-replayed pier
    check_compiled
  done
  fl down "$SET"
  fl snap "$SET" golden
  fl up "$SET"
  say "set $SET is the dev platform: grubbery $glabel and %unix on ~${ships//$'\n'/, ~}; fleet reset $SET returns here"
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then build; fi
