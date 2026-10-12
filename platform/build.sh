#!/usr/bin/env bash
# build.sh: build the dev platform set: a fresh fake ship with the %unix
# desk and grubbery (pinned in grubbery.ref) installed, saved as the set's
# golden snapshot. Takes about 15 to 25 minutes.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/.." && pwd)
F=$root/fleet/fleet; U=$root/bridge/u
SET=${PLATFORM_SET:-dev}
read -r repo ref bad < "$here/grubbery.ref"  # bad: files under /code known not to compile
source "$F"
ship=$(set_ships "$SET" | head -1); pier=$(ship_pier "$SET" "$ship")

[[ ! -f $(snap_path "$SET" golden) ]] || die "set $SET already has a golden; to rebuild, archive its pier (fleet archive $pier) and delete $(dirname "$(snap_path "$SET" golden)")"
[[ ! -e $pier ]] || die "$pier exists from an earlier build; archive it (fleet archive $pier) and delete $(dirname "$(snap_path "$SET" golden)") to rebuild"

log=$FLEET_HOME/run/$ship.build.log  # the ship's terminal, for grubbery's compile report
alive() { tmux list-windows -t "=$FLEET_SESSION" -F '#W' 2>/dev/null | grep -qx "$ship"; }
dojo() { # type one line into the ship's dojo
  alive || die "~$ship is not running; its window is gone (vere crash?)"
  tmux send-keys -t "=$FLEET_SESSION:$ship" -l "$1"
  tmux send-keys -t "=$FLEET_SESSION:$ship" Enter
}
wait_for() { # hoon-loobean seconds: poll until u prints %.y; revives a dead ship
  local deadline=$((SECONDS + $2)) crashes=0
  while ((SECONDS < deadline)); do
    # vere 4.6 segfaults right after grubbery's first compile; the event log
    # is intact, so bring the ship back and keep waiting, but not forever
    if ! alive; then
      ((++crashes < 3)) || die "~$ship crashed $crashes times while waiting for: $1"
      say "~$ship died (vere crash, $crashes); restarting it"; "$F" up "$SET"; watch_ship
    fi
    [[ $("$U" "$SET" "$1" 2>/dev/null) == '%.y' ]] && return 0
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
  [[ $n == "${bad:-0}" ]] || die "grubbery reports $n files under /code that did not compile; grubbery.ref expects ${bad:-0} (see platform/README.md and $log)"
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

say "booting set $SET"
"$F" golden "$SET"
bare_snap
: > "$log"; watch_ship

say "installing grubbery $repo@$ref"
src=$(mktemp -d); trap 'rm -rf "$src"' EXIT
gh api "repos/$repo/tarball/$ref" > "$src/g.tgz"
gzip -dc "$src/g.tgz" | tar -xf - -C "$src"
new_desk grubbery
cp -R "$src"/*/desk/. "$pier/grubbery/"
dojo "|commit %grubbery"
dojo "|install our %grubbery"
wait_for "$(running grubbery)" 1500

say "installing %unix"
new_desk unix
dojo "|mount %base"  # make-desk.sh copies sys.kelvin and the marks from it
for ((i = 0; i < 60; i++)); do [[ -f $pier/base/sys.kelvin ]] && break; sleep 1; done
[[ -f $pier/base/sys.kelvin ]] || die "the mount of %base did not appear at $pier/base"
"$root/desk/scripts/make-desk.sh" "$pier"
dojo "|commit %unix"
wait_for ".^(? %cu /(scot %p our)/unix/(scot %da now)/lib/unix/hoon)" 120

say "saving the platform as golden"
wait_for "$(running grubbery)" 300  # not a dead or half-replayed pier
check_compiled
"$F" down "$SET"
"$F" snap "$SET" golden
"$F" up "$SET"
say "set $SET is the dev platform: grubbery $ref and %unix; fleet reset $SET returns here"
