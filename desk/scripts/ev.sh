#!/usr/bin/env bash
# ev.sh <expr-file>: evaluate a hoon expression with lib/unix.hoon as face ux, offline, via vere eval.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
vere=${VERE:-$(ls ~/software/vere-*-linux-x86_64 | sort -V | tail -1)}
{ echo '=/  ux'; cat "$here/lib/unix.hoon"; cat "$1"; } | "$vere" eval 2>&1 | sed '1,/^eval (run):/d' | sed 's/\x1b\[[0-9;]*m//g'
