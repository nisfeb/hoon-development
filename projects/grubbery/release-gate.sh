#!/usr/bin/env bash
# release-gate.sh: unified pre-release gate for nisfeb/grubbery.
#
# Runs every required automated check against the exact checkout in GRUBBERY
# and a running fleet ship, failing loudly on any error or missing prerequisite:
#   1. Offline grubbery Hoon suites (desk/tests/*.hoon)
#   2. Shell library Hoon suites (desk/gub/lib/tests/*.hoon)
#   3. JS syntax checks across all shell UI scripts
#   4. Exact-commit ship sync + HTTP readiness + all shell routes 200 / unauth 403
#   5. Zero compile failures in bins for shell/helper + zero shell bangs
#   6. On-ship Hoon suites (desk/tests on %grubbery-test; fails if unmounted)
#   7. Real headless Chromium browser smoke test (browser-smoke.mjs)
#
# Usage:
#   GRUBBERY=<checkout> release-gate.sh <pier> <http-url>
#   release-gate.sh --install-browser
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
P=$(cd "$here/../.." && pwd)
PW_DIR="$HOME/.cache/grubbery-playwright"

if [[ ${1:-} == "--install-browser" ]]; then
  mkdir -p "$PW_DIR"
  cd "$PW_DIR"
  [[ -f package.json ]] || npm init -y >/dev/null
  npm install --no-audit --no-fund playwright
  npx playwright install chromium
  echo "Playwright + Chromium installed in $PW_DIR"
  exit 0
fi

PIER=${1:?usage: GRUBBERY=<checkout> release-gate.sh <pier> <http-url>}
URL=${2:?usage: GRUBBERY=<checkout> release-gate.sh <pier> <http-url>}
URL=${URL%/}
G=$(cd "${GRUBBERY:-$HOME/software/personal/grubbery}" && pwd)
VERE=${VERE:-$(ls -1d ~/software/vere-*-linux-x86_64 | sort -V | tail -1)}
SET_NAME=${FLEET_SET:-grubbery}

[[ -d $G/desk ]] || { echo "BLOCKED: no desk/ under $G" >&2; exit 2; }
[[ -d $PW_DIR/node_modules/playwright ]] || {
  echo "BLOCKED: Playwright not installed in $PW_DIR. Run: $0 --install-browser" >&2
  exit 2
}

echo "=== Grubbery Pre-Release Gate ==="
echo "Checkout: $G ($(git -C "$G" rev-parse --short HEAD 2>/dev/null || echo unknown))"
echo "Pier:     $PIER ($URL)"

echo ""
echo "==> [1/7] Offline Hoon suites (desk/tests)"
GRUBBERY="$G" "$here/test.sh" offline

echo ""
echo "==> [2/7] Shell library Hoon suites (desk/gub/lib/tests)"
python3 - "$VERE" "$G" <<'PY'
import subprocess, sys, re, os
vere, g = sys.argv[1], sys.argv[2]
def strip_imports(src):
    return '\n'.join(l for l in src.splitlines() if not re.match(r'^\s*/[<>+=-]', l))
test_lib = open(os.path.join(g, 'desk/gub/lib/test.hoon')).read()
suites = [
    ('brand', 'desk/gub/lib/shell/brand.hoon', 'desk/gub/lib/tests/brand.hoon'),
    ('shell-tiles', 'desk/gub/lib/shell/tiles.hoon', 'desk/gub/lib/tests/shell-tiles.hoon'),
    ('shell-uninstall', 'desk/gub/lib/shell/uninstall.hoon', 'desk/gub/lib/tests/shell-uninstall.hoon'),
    ('shell-distributor', 'desk/gub/lib/shell/distributor.hoon', 'desk/gub/lib/tests/shell-distributor.hoon'),
    ('shell-helper', 'desk/gub/lib/shell/helper.hoon', 'desk/gub/lib/tests/shell-helper.hoon'),
]
total_pass = total_fail = 0
for name, lib_rel, test_rel in suites:
    src = open(os.path.join(g, test_rel)).read()
    m = re.search(r'/<  (\S+)  /lib/shell/', src)
    face = m.group(1) if m else name
    expr = f"=/  test\n{test_lib}\n=/  {face}\n{open(os.path.join(g, lib_rel)).read()}\n{strip_imports(src)}\n"
    p = subprocess.run([vere, 'eval'], input=expr, text=True, capture_output=True)
    ok = p.stdout.count('ok=%.y')
    bad = p.stdout.count('ok=%.n')
    total_pass += ok; total_fail += bad
    print(f"  {name:20s} pass={ok} fail={bad}")
    if p.returncode != 0 or bad > 0 or ok == 0:
        print(p.stdout); print(p.stderr)
        sys.exit(1)
print(f"  total: {total_pass} passed, {total_fail} failed")
PY

echo ""
echo "==> [3/7] Shell JS syntax checks"
for f in "$G"/desk/gub/nex/shell/ui/app.js \
         "$G"/desk/gub/nex/shell/ui/permit-summary.js \
         "$G"/desk/gub/nex/shell/ui/push.js \
         "$G"/desk/gub/nex/shell/ui/contacts/app.js \
         "$G"/desk/gub/nex/shell/ui/nautilus/app.js \
         "$G"/desk/gub/nex/shell/ui/notifications/app.js \
         "$G"/desk/gub/nex/shell/ui/tools/app.js; do
  node --check "$f"
  echo "  ok   ${f#"$G/"}"
done

echo ""
echo "==> [4/7] Exact-commit sync to $PIER and HTTP route checks"
GRUBBERY="$G" "$here/ship-sync.sh" "$PIER"

CODE=$("$P/bridge/u" "$SET_NAME" '.^(@p %j /(scot %p our)/code/(scot %da now)/(scot %p our))' | tr -d '~ \n')
JAR=$(mktemp)
trap 'rm -f "$JAR"' EXIT
curl -sS -c "$JAR" -X POST -d "password=$CODE" "$URL/~/login" >/dev/null

ready=0
for _ in $(seq 60); do
  if [[ $(curl -sS -m 5 -b "$JAR" -o /dev/null -w "%{http_code}" "$URL/apps/grubbery" 2>/dev/null || echo 000) == "200" ]]; then
    ready=1; break
  fi
  sleep 2
done
[[ $ready -eq 1 ]] || { echo "BLOCKED: $URL/apps/grubbery did not return 200 within 120s" >&2; exit 1; }

for p in /apps/grubbery /apps/grubbery/helper/status /grubbery/tiles/tiles.json \
         /grubbery/tiles/app.js /grubbery/tiles/style.css /apps/grubbery/permits \
         /grubbery/contacts /grubbery/inbox /grubbery/explorer /grubbery/tools /grubbery/nautilus; do
  code=$(curl -sS -m 10 -b "$JAR" -o /dev/null -w "%{http_code}" "$URL$p")
  echo "  HTTP $code  $p"
  [[ $code == "200" ]] || { echo "FAIL: $p returned HTTP $code" >&2; exit 1; }
done
for p in /apps/grubbery/helper/status /apps/grubbery/helper/ask; do
  code=$(curl -sS -m 10 -o /dev/null -w "%{http_code}" "$URL$p")
  echo "  HTTP $code  unauth $p"
  [[ $code == "403" || $code == "307" ]] || { echo "FAIL: unauth $p returned HTTP $code" >&2; exit 1; }
done

echo ""
echo "==> [5/7] Zero shell/helper compile failures and zero shell bangs"
FAILS=$("$P/bridge/u" "$SET_NAME" '=/  st  q:.^(vase %gx /(scot %p our)/grubbery/(scot %da now)/dbug/state/noun)  =/  bs  ;;((map @uv [@ud *]) +510:st)  =/  ts  (murn ~(tap by bs) |=([k=@uv * b=*] ?:(=(%tang -.b) `(turn (scag 6 ;;(tang +.b)) |=(t=tank ~(ram re t))) ~)))  (skim ts |=(l=(list tape) (lien l |=(x=tape |(?=(^ (find "shell" x)) ?=(^ (find "helper" x)))))))')
if [[ "$FAILS" != "~" ]]; then
  echo "FAIL: shell/helper compile errors in bins:" >&2
  echo "$FAILS" >&2
  exit 1
fi
echo "  ok   0 shell/helper compile failures in bins"

BANG_JSON=$(curl -sS -m 10 -b "$JAR" "$URL/grubbery/api/bang/apps/shell")
python3 - "$BANG_JSON" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
shell_hits = [h for h in d.get('hits', []) if not h.get('where', '').startswith('/apps/shell/desks/hatchery.desk/')]
if shell_hits:
    print("FAIL: non-hatchery bangs under /apps/shell:", json.dumps(shell_hits, indent=2), file=sys.stderr)
    sys.exit(1)
print(f"  ok   0 shell bangs (ignored {len(d.get('hits', []))} legacy hatchery.desk hits)")
PY

echo ""
echo "==> [6/7] On-ship Hoon test desk (%grubbery-test)"
if [[ ! -d "$PIER/grubbery-test" ]]; then
  echo "BLOCKED: $PIER/grubbery-test is not mounted. Mount it on the ship (|mount %grubbery-test) and re-run." >&2
  exit 2
fi
GRUBBERY="$G" "$here/test.sh" ship "$PIER"

echo ""
echo "==> [7/7] Real headless browser smoke test (Playwright Chromium)"
node "$here/browser-smoke.mjs" "$URL" "$CODE"

echo ""
echo "=== ALL 7 AUTOMATED PRE-RELEASE GATES PASSED ==="
