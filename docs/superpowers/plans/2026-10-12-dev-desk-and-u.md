# Dev desk, u bridge and dev platform Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring unix.hoon into the repo as `desk/`, add `bridge/u` to evaluate Hoon and read grubbery and dbug state on fleet ships from bash, and build a reproducible `dev` platform set (stock + %unix + grubbery) saved as a golden snapshot.

**Architecture:** `bridge/u` sources `fleet/fleet` for ship lookup and its `khan` call, wraps the user's Hoon in a ted-eval thread that measures and renders the result on the ship, and parses vere's raw-noun output in bash with a small python3 helper. `platform/build.sh` drives a fresh fleet set through its tmux dojo (`|new-desk`, `|mount`, `|commit`, `|install`) and uses `u` to wait for each step.

**Tech Stack:** bash 5, python3 (stdlib only, run with `-I`), tmux, vere v4.6, khan ted-eval threads, grubbery's peek paths, stock `dbug`.

**Spec:** `docs/specs/2026-10-12-dev-desk-and-u-design.md`

## Global Constraints

- Grubbery source is pinned in `platform/grubbery.ref` as `nisfeb/grubbery eed73a6bfb8c` (branch dist/single-release, 2026-10-10).
- `u` refuses to render a result whose `(met 3 (jam noun))` exceeds `U_MAX_BYTES`, default 65536. On 2026-10-12 rendering docket's whole state blocked ~zod for 30 minutes; never remove this cap.
- `u` only evaluates and reads. It never pokes or writes.
- Probe and test only on throwaway or platform fleet sets, never on ~zod, ~sev, ~tyr or ~fen, and never on ~ricsul-bilwyt.
- The dev platform set is `dev`, kernel `stock`, HTTP port 8100, ship `~pex`.
- System tar is bsdtar: never `tar -I`; use `zstd -dcq F | tar -xf -` or `gzip -dc F | tar -xf -`.
- Commits: repo-local identity nisfeb <business@nisfeb.com>, no AI attribution trailers, Doom commit lint (type prefix, no scope, subject at most 72 characters, body lines at most 72), never `--no-verify`. Push with `git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push`.
- Prose in docs and comments: no em-dashes.
- Run unit suites with `env -u TMUX` so test tmux sessions stay off the user's server.

## Review Focus

- A Hoon expression containing single quotes or backslashes must reach the ship intact, and a result containing them must come back intact. khan escapes the input; vere's quoting of output is only known from a real run. Pinned by the two quote steps in Task 5.
- A result that is a short cord like `'hi'` prints from vere as `%hi`, and `'0'` prints as `48`. `u_text` must turn every printed atom form back into the same text. Pinned in Task 2's decode checks.
- A ship that is down must give a one-line message naming `fleet up <set>`, not a socat error or an empty line. Pinned in Task 2.
- A huge result must come back as a refusal with its size, never a hang. Pinned in Task 5's e2e (`U_MAX_BYTES=10`).
- Building the platform twice must refuse the second time instead of clobbering the set. Pinned in Task 4.

---

## File Structure

```
desk/                 moved from ~/software/personal/dojo-unix, unchanged inside
bridge/u              the u command; sourceable (main runs only when executed)
bridge/unit.sh        fast checks, no ship
platform/build.sh     builds the dev set and saves its golden
platform/grubbery.ref "nisfeb/grubbery eed73a6bfb8c"
fleet/sets.conf       gains the dev set line
fleet/test.sh         gains u steps
```

---

### Task 1: Move dojo-unix into desk/

**Files:**
- Move: `~/software/personal/dojo-unix/*` to `desk/` (all files and dot-files)
- Modify: any file inside that names the old path

**Interfaces:**
- Produces: `desk/lib/unix.hoon`, `desk/scripts/make-desk.sh <pier>`, `desk/scripts/offline-test.py`.

- [ ] **Step 1: Record the old tree for comparison**

```bash
cd ~/software/personal && find dojo-unix -type f | sed 's|^dojo-unix/||' | sort > /tmp/claude-move-before.txt; wc -l /tmp/claude-move-before.txt
```

- [ ] **Step 2: Move it**

```bash
mkdir -p ~/software/personal/hoon-development/desk
mv ~/software/personal/dojo-unix/* ~/software/personal/dojo-unix/.[!.]* ~/software/personal/hoon-development/desk/ 2>/dev/null || true
rmdir ~/software/personal/dojo-unix
cd ~/software/personal/hoon-development && find desk -type f | sed 's|^desk/||' | sort | diff /tmp/claude-move-before.txt - && echo "same files"
```

Expected: `same files`, and `~/software/personal/dojo-unix` no longer exists.

- [ ] **Step 3: Fix references to the old path**

Run: `grep -rn 'dojo-unix' desk/`
Replace every hit that is a filesystem path with the new location (`hoon-development/desk`). Leave prose mentions of the project name alone if they read correctly. Expected afterwards: no path hits.

- [ ] **Step 4: Verify the desk still works offline**

Run: `cd desk && python3 -I scripts/offline-test.py 2>&1 | tail -3` (read `desk/README.md` for its exact usage first and use that).
Expected: the same pass result the README reports (67 tests on ~fen in its last run; the offline runner reports its own count). If the runner needs a ship, run `bash -n` on every script and `python3 -I -m py_compile` on every .py instead and say so in the report.

- [ ] **Step 5: Commit**

```bash
git add desk
git commit -F - <<'EOF'
feat: bring unix.hoon into the repo as the dev desk

Moves the dojo-unix tools lib, its tests, scripts and vendored test
kit into desk/ unchanged, so they live with fleet and u.
EOF
```

- [ ] **Step 6: Update lattice**

Update `/project/dojo-unix/status` so its path reads `~/software/personal/hoon-development/desk` (read it first and pass `expected_updated`).

---

### Task 2: bridge/u core: evaluate, decode, errors, cap

**Files:**
- Create: `bridge/u`, `bridge/unit.sh`

**Interfaces:**
- Consumes (from `fleet/fleet`, sourced): `need_set set`, `set_ships set`, `ship_port set ship` (dies if the ship is not in the set), `ship_pier set ship`, `set_kernel set`, `kernel_field kernel n`, `khan vere pier hoon` (prints vere's result line), `die msg`.
- Produces: `u_target spec` (prints `set ship`), `u_wrap mode hoon` (mode `sell` renders any value, `text` expects a cord), `u_text form` (vere's printed atom form to text), `u_leaves line` (error text from a failed thread), `u_print line` (prints text and returns 0, or prints the error to stderr and returns 1), `u_eval set ship mode hoon`, and `main`.

- [ ] **Step 1: Write the failing checks**

`bridge/unit.sh`:

```bash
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
ok "big result names its size" 'u_print "[0 %avow 0 %noun [%big 300000]]" 2>&1 | grep -q "300000 bytes"'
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
```

Run: `chmod +x bridge/unit.sh`

- [ ] **Step 2: Run to verify it fails**

Run: `env -u TMUX bridge/unit.sh`
Expected: FAIL, `bridge/u: No such file or directory`.

- [ ] **Step 3: Write bridge/u**

```bash
#!/usr/bin/env bash
# u: evaluate Hoon on a fleet ship, or read grubbery and dbug state, from
# bash. Spec: docs/specs/2026-10-12-dev-desk-and-u-design.md
set -euo pipefail

U_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$U_DIR/../fleet/fleet"
# a result is measured on the ship before it is rendered: rendering a big
# state with sell blocked ~zod for half an hour on 2026-10-12
U_MAX_BYTES=${U_MAX_BYTES:-65536}

u_target() { # set[:ship] -> "set ship"
  local set=${1%%:*} ship
  need_set "$set"
  if [[ $1 == *:* ]]; then ship=${1#*:}; else ship=$(set_ships "$set" | head -1); fi
  ship_port "$set" "$ship" >/dev/null
  echo "$set $ship"
}

u_wrap() { # mode hoon -> one-line thread source returning [%ok text] or [%big n]
  local render
  case $1 in
    sell) render='(crip (zing (join "\0a" (~(win re (sell v)) 0 120))))' ;;
    text) render='!<(@t v)' ;;
    *) die "u_wrap: unknown mode $1" ;;
  esac
  printf '%s' "=/  m  (strand ,vase)  ;<  =bowl  bind:m  get-bowl  =/  our  our.bowl  =/  now  now.bowl  =/  v=vase  !>($2)  =/  n=@ud  (met 3 (jam q.v))  ?:  (gth n $U_MAX_BYTES)  (pure:m !>([%big n]))  (pure:m !>([%ok $render]))"
}

u_text() { # vere's printed atom ('quoted', %term, decimal, 0xhex) -> text
  python3 -I -c '
import re, sys
s = sys.argv[1]
if s.startswith("\x27"):
    sys.stdout.write(re.sub(r"\\(.)", r"\1", s[1:-1]))
elif s.startswith("%"):
    sys.stdout.write(s[1:])
else:
    n = int(s.replace(".", ""), 0)
    sys.stdout.write(n.to_bytes((n.bit_length() + 7) // 8, "little").decode("utf-8", "replace"))
' "$1"
}

u_leaves() { # a failed thread line -> its %leaf texts, one per line
  python3 -I -c '
import re, sys
for m in re.findall(r"%leaf ((?:\d+ )*)0\]", sys.argv[1]):
    print("".join(chr(int(c)) for c in m.split()))
' "$1"
}

u_print() { # khan result line -> text on stdout (0), or error on stderr (1)
  local re_ok='^\[0 %avow 0 %noun \[%ok (.+)\]\]$' re_big='^\[0 %avow 0 %noun \[%big ([0-9.]+)\]\]$'
  if [[ $1 =~ $re_ok ]]; then u_text "${BASH_REMATCH[1]}"; echo; return 0; fi
  if [[ $1 =~ $re_big ]]; then
    echo "u: the result is ${BASH_REMATCH[1]//./} bytes, over the $U_MAX_BYTES-byte cap; narrow the query (or raise U_MAX_BYTES with care)" >&2
    return 1
  fi
  [[ -n $1 ]] || { echo "u: the ship did not answer" >&2; return 1; }
  local leaves; leaves=$(u_leaves "$1")
  if [[ -n $leaves ]]; then echo "$leaves" >&2; else echo "u: ${1:0:300}" >&2; fi
  return 1
}

u_eval() { # set ship mode hoon
  local pier vere out
  pier=$(ship_pier "$1" "$2"); vere=$(kernel_field "$(set_kernel "$1")" 2)
  [[ -S $pier/.urb/conn.sock ]] || die "~$2 is not running; run: fleet up $1"
  out=$(khan "$vere" "$pier" "$(u_wrap "$3" "$4")") || true
  u_print "$out"
}

u_usage() {
  cat >&2 <<'USAGE'
usage: u SET[:SHIP] '<hoon>'        evaluate Hoon (our, now, bowl are bound)
       u SET[:SHIP] tree [PATH]     grubbery tree under PATH (default /)
       u SET[:SHIP] kids [PATH]     grubbery file names at PATH
       u SET[:SHIP] file PATH       one grubbery file, as json
       u SET[:SHIP] state AGENT     a Gall agent's state through stock dbug
USAGE
  exit 2
}

main() {
  (( $# >= 2 )) || u_usage
  local t set ship
  t=$(u_target "$1") || exit 1
  set=${t% *}; ship=${t#* }
  shift
  case $1 in
    *) (( $# == 1 )) || u_usage; u_eval "$set" "$ship" sell "$1" ;;
  esac
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
```

Run: `chmod +x bridge/u`

- [ ] **Step 4: Run to verify all pass**

Run: `env -u TMUX bridge/unit.sh`
Expected: `unit: 21 passed, 0 failed`

- [ ] **Step 5: Commit**

```bash
git add bridge
git commit -F - <<'EOF'
feat: add u to evaluate Hoon on fleet ships from bash

u wraps an expression in a khan thread that measures the result
before rendering it, then turns vere's raw noun output back into
text. Results over U_MAX_BYTES are refused with their size.
EOF
```

---

### Task 3: u inspector subcommands

**Files:**
- Modify: `bridge/u` (the `case` in `main`, plus one helper)
- Test: `bridge/unit.sh`

**Interfaces:**
- Consumes: `u_eval set ship mode hoon` from Task 2.
- Produces: `u_scry_path app rest` (prints a Hoon path expression `/(scot %p our)/<app>/(scot %da now)/<rest>`), subcommands `tree`, `kids`, `file`, `state`.

- [ ] **Step 1: Write the failing checks** (above `# --- summary ---`)

```bash
# --- inspector ---
ok "scry path root" '[[ $(u_scry_path grubbery peek/tree/json) == "/(scot %p our)/grubbery/(scot %da now)/peek/tree/json" ]]'
ok "grub path joins" '[[ $(u_grub_path tree /apps/foo) == "peek/tree/apps/foo/json" ]]'
ok "grub path root" '[[ $(u_grub_path tree /) == "peek/tree/json" ]]'
ok "grub path no slash" '[[ $(u_grub_path kids apps) == "peek/kids/apps/json" ]]'
fails "file needs a path" 'main pair file'
fails "state needs an agent" 'main pair state'
```

- [ ] **Step 2: Run to verify they fail**

Run: `env -u TMUX bridge/unit.sh`
Expected: 6 FAIL lines.

- [ ] **Step 3: Implement**

Add above `u_usage`:

```bash
u_scry_path() { # app rest -> Hoon path to a Gall %x scry of app
  echo "/(scot %p our)/$1/(scot %da now)/$2"
}
u_grub_path() { # peek-kind [path] -> grubbery peek path ending in the json mark
  local p=${2:-/}
  p=${p#/}; p=${p%/}
  echo "peek/$1${p:+/$p}/json"
}
```

Replace the `case` in `main` with:

```bash
  case $1 in
    tree|kids)
      (( $# <= 2 )) || u_usage
      u_eval "$set" "$ship" text "(en:json:html .^(json %gx $(u_scry_path grubbery "$(u_grub_path "$1" "${2:-/}")")))" ;;
    file)
      (( $# == 2 )) || u_usage
      u_eval "$set" "$ship" text "(en:json:html .^(json %gx $(u_scry_path grubbery "$(u_grub_path file "$2")")))" ;;
    state)
      (( $# == 2 )) || u_usage
      u_eval "$set" "$ship" sell ".^(* %gx $(u_scry_path "$2" dbug/state/noun))" ;;
    *)
      (( $# == 1 )) || u_usage
      u_eval "$set" "$ship" sell "$1" ;;
  esac
```

Note: `state` renders the agent's state as an untyped noun (dbug's `/x/dbug/state` is served with mark `noun`), and the size cap applies before rendering.

- [ ] **Step 4: Run to verify all pass**

Run: `env -u TMUX bridge/unit.sh`
Expected: `unit: 27 passed, 0 failed`

- [ ] **Step 5: Commit**

```bash
git add bridge
git commit -F - <<'EOF'
feat: add u tree, kids, file and state

tree, kids and file read grubbery's peek paths as json; state reads
a Gall agent's state through stock dbug. All go through the same
size cap as plain evaluation.
EOF
```

---

### Task 4: dev platform build

**Files:**
- Create: `platform/build.sh`, `platform/grubbery.ref`
- Modify: `fleet/sets.conf` (add the dev line)

**Interfaces:**
- Consumes: `fleet/fleet` commands `golden`, `down`, `snap`, `up` and functions `set_ships`, `ship_pier`, `snap_path`, `FLEET_SESSION`; `bridge/u` as a command; `desk/scripts/make-desk.sh <pier>`.
- Produces: set `dev` with `~/fleet/snaps/dev/golden.tar.zst` holding a ship with %unix and grubbery installed.

- [ ] **Step 1: Pin and register**

`platform/grubbery.ref`:

```
nisfeb/grubbery eed73a6bfb8c
```

Append to `fleet/sets.conf`:

```
dev        stock  8100  pex
```

- [ ] **Step 2: Write platform/build.sh**

```bash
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

dojo() { # type one line into the ship's dojo
  tmux send-keys -t "=$FLEET_SESSION:$ship" -l "$1"
  tmux send-keys -t "=$FLEET_SESSION:$ship" Enter
}
wait_for() { # hoon-loobean seconds: poll until u prints %.y
  local i
  for ((i = 0; i < $2; i += 5)); do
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
new_desk unix
"$root/desk/scripts/make-desk.sh" "$pier"
dojo "|commit %unix"
wait_for ".^(? %cu /(scot %p our)/unix/(scot %da now)/lib/unix/hoon)" 120

say "saving the platform as golden"
"$F" down "$SET"
rm -f "$(snap_path "$SET" golden)"
"$F" snap "$SET" golden
"$F" up "$SET"
say "set $SET is the dev platform: grubbery $ref and %unix; fleet reset $SET returns here"
```

Notes for the implementer:
- `fleet golden` writes a golden of the bare ship first; the build replaces it at the end with the installed one. The `rm -f` is the one deletion and only ever removes that set's golden, which the build itself just wrote.
- If `|new-desk` creates its desk without `sys.kelvin`, `has_desk` never turns true. Check the real behavior on the first run and adjust `has_desk` to a file that `|new-desk` does create, noting the change in the report.
- Grubbery's first build compiles a large desk; 1500 s is the ceiling, not the expectation.

Run: `chmod +x platform/build.sh`

- [ ] **Step 3: Add the rebuild guard check**

Append to `bridge/unit.sh` above `# --- summary ---`:

```bash
# --- platform guard ---
mkdir -p "$FLEET_HOME/snaps/pair"; : > "$FLEET_HOME/snaps/pair/golden.tar.zst"
ok "build refuses a set that has a golden" '! out=$(PLATFORM_SET=pair FLEET_HOME=$FLEET_HOME FLEET_CONF=$FLEET_CONF "$here/../platform/build.sh" 2>&1) && [[ $out == *"already has a golden"* ]]'
```

Run: `env -u TMUX bridge/unit.sh`
Expected: `unit: 28 passed, 0 failed`

- [ ] **Step 4: Build the platform**

Tell sneagan first, in one line: "Building the dev platform: fresh fake ~pex on port 8100 with grubbery eed73a6 and %unix, about 15 to 25 minutes; no existing ship is touched." Run it in the background (`platform/build.sh > ~/fleet/platform.log 2>&1`) and post a progress line from the log at least every 5 minutes.

Expected: the last line is `set dev is the dev platform: ...`, and `fleet ls` shows `dev ... ~pex:up`.

If a step fails, read the ship's dojo (`tmux capture-pane -p -t '=fleet:pex'`) before changing anything, find the root cause, and fix the script.

- [ ] **Step 5: Check u against the platform**

Run each and confirm:
- `bridge/u dev 'our'` prints `~pex`
- `bridge/u dev tree /` prints json naming grubbery's top-level folders
- `bridge/u dev kids /apps` prints a json list
- `bridge/u dev state grubbery` prints the cap refusal or a rendering, and returns within seconds either way

Record the outputs (trimmed) in the report.

- [ ] **Step 6: Commit**

```bash
git add platform fleet/sets.conf bridge/unit.sh
git commit -F - <<'EOF'
feat: add the dev platform build

platform/build.sh boots set dev (~pex), installs grubbery pinned in
grubbery.ref and the %unix desk through the dojo, and saves the
result as the set's golden, so fleet reset dev returns to it.
EOF
```

---

### Task 5: u end-to-end steps and docs

**Files:**
- Modify: `fleet/test.sh`, `fleet/README.md`
- Create: `bridge/README.md`

**Interfaces:**
- Consumes: `bridge/u`.

- [ ] **Step 1: Add u steps to fleet/test.sh**

After the `golden` step, add:

```bash
U=$here/../bridge/u
step "u evaluates"; [[ $("$U" e2e 'our') == "~$a" ]]
step "u adds"; [[ $("$U" e2e '(add 2 2)') == "4" ]]
step "u passes quotes and backslashes"; [[ $("$U" e2e '(lent "a'"'"'b\\c")') == "5" ]]
step "u returns a quote"; [[ $("$U" e2e '(crip "a'"'"'b")') == "'a\\'b'" ]]
step "u reports a syntax error"; ! out=$("$U" e2e '(add 2' 2>&1) && [[ $out == *"syntax error"* ]]
step "u refuses a big result"; ! out=$(U_MAX_BYTES=10 "$U" e2e '(gulf 1 100)' 2>&1) && [[ $out == *"over the 10-byte cap"* ]]
```

- [ ] **Step 2: Run the end-to-end test**

Tell sneagan first: "Running fleet's end-to-end test on throwaway ~dem and ~ret, about 10 minutes." Run it in the background (`fleet/test.sh > ~/fleet/e2e.log 2>&1`), post progress every 5 minutes, and confirm the last line is `e2e: passed`. Afterwards confirm nothing is left (no dem/ret vere, no ~/fleet/e2e.* dir) and delete `~/fleet/e2e.log`.

If either quote step fails, print the raw khan line for that expression and fix `u_text`'s quoted-form handling against what vere actually prints.

- [ ] **Step 3: Write bridge/README.md**

````markdown
# u

Evaluate Hoon on a fleet ship, or read its state, from bash. Design: `../docs/specs/2026-10-12-dev-desk-and-u-design.md`.

```
u dev 'our'                     # ~pex
u dev '(add 2 2)'               # 4
u dev '.^(@ %cw /(scot %p our)/base/(scot %da now))'
u dev tree /apps                # grubbery tree, as json
u dev kids /apps
u dev file /apps/foo/bar.json
u dev state grubbery            # a Gall agent's state through dbug
u armillary:sev 'now'           # set:ship picks a ship in a set
```

`our`, `now` and `bowl` are bound. Results over 64 KB (jammed) are refused with their size, because rendering a huge state blocks the ship; raise `U_MAX_BYTES` only when you know the result is small enough to render quickly. Checks: `./unit.sh`.
````

- [ ] **Step 4: Point fleet/README.md at the platform**

Append:

```markdown
## The dev platform

`../platform/build.sh` builds set `dev` (~pex, port 8100): a fresh ship with grubbery (pinned in `../platform/grubbery.ref`) and the `%unix` desk, saved as its golden. Start new work from it with `fleet reset dev`, and use `../bridge/u dev ...` to look inside.
```

- [ ] **Step 5: Commit and push**

```bash
git add fleet/test.sh fleet/README.md bridge/README.md
git commit -F - <<'EOF'
docs: document u and the dev platform; test u end to end

test.sh now checks u's evaluation, quoting, error reporting and
size cap on its throwaway ships.
EOF
git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push origin main
```
