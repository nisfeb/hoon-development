#!/usr/bin/env bash
# make-desk.sh <pier>: fill that ship's mounted %unix desk with lib/unix.hoon,
# plus sys.kelvin and the marks a desk needs, copied from the ship's own %base
# (they are tied to its kelvin, so they are never vendored here).
set -eu
pier=$1
here=$(cd "$(dirname "$0")/.." && pwd)
d=$pier/unix
[ -d "$d" ] || { echo "no $d: in the dojo, |new-desk %unix then |mount %unix" >&2; exit 2; }
mkdir -p "$d/lib" "$d/mar"
cp "$here/lib/unix.hoon" "$d/lib/"
cp "$pier/base/sys.kelvin" "$d/"
echo '~' > "$d/desk.bill"
for m in hoon kelvin bill noun mime txt txt-diff; do cp "$pier/base/mar/$m.hoon" "$d/mar/"; done
echo "filled $d. In the dojo: |commit %unix, then |public %unix so other ships can |install"
