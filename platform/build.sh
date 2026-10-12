#!/usr/bin/env bash
# build.sh: build the dev platform set: a fresh fake ship with the %unix
# desk and grubbery (pinned in grubbery.ref) installed, saved as the set's
# golden snapshot. Takes about 15 to 25 minutes.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/.." && pwd)
F=$root/fleet/fleet; U=$root/bridge/u
SET=${PLATFORM_SET:-dev}
read -r repo ref < "$here/grubbery.ref"
source "$F"
ship=$(set_ships "$SET" | head -1); pier=$(ship_pier "$SET" "$ship")

[[ ! -f $(snap_path "$SET" golden) ]] || die "set $SET already has a golden; reset it with fleet reset $SET, or archive its pier and delete its snaps to rebuild"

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
      say "~$ship died (vere crash, $crashes); restarting it"; "$F" up "$SET"
    fi
    [[ $("$U" "$SET" "$1" 2>/dev/null) == '%.y' ]] && return 0
    sleep 5
  done
  die "timed out after $2 s waiting for: $1"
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

say "installing grubbery $repo@$ref"
src=$(mktemp -d)
gh api "repos/$repo/tarball/$ref" > "$src/g.tgz"
gzip -dc "$src/g.tgz" | tar -xf - -C "$src"
new_desk grubbery
cp -R "$src"/*/desk/. "$pier/grubbery/"
dojo "|commit %grubbery"
dojo "|install our %grubbery"
wait_for "$(running grubbery)" 1500

say "installing %unix"
i=0
new_desk unix
dojo "|mount %base"  # make-desk.sh copies sys.kelvin and the marks from it
for ((i = 0; i < 60; i++)); do [[ -f $pier/base/sys.kelvin ]] && break; sleep 1; done
"$root/desk/scripts/make-desk.sh" "$pier"
dojo "|commit %unix"
wait_for ".^(? %cu /(scot %p our)/unix/(scot %da now)/lib/unix/hoon)" 120

say "saving the platform as golden"
wait_for "$(running grubbery)" 300  # not a dead or half-replayed pier
"$F" down "$SET"
rm -f "$(snap_path "$SET" golden)"
"$F" snap "$SET" golden
"$F" up "$SET"
say "set $SET is the dev platform: grubbery $ref and %unix; fleet reset $SET returns here"
