# Rollout report: calendar

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/calendar-dev-platform` (nisfeb/calendar), unpushed,
upstream unset. The main checkout `~/software/personal/calendar` was not
touched (still `main` at 54a634d, version 22); only `git fetch` ran there,
which moved `origin/main` to 9ebff35 (version 31). Nothing was pushed,
merged or released, and ~ricsul-bilwyt was not contacted.

## Standing rules followed

Lattice has no `/project/calendar/status` entry. The rules came from the
calendar entries and `/feedback/*`: pushing to `main` is a release that
ricsul pulls (docs/releasing.md), releases only on sneagan's word; nisfeb
identity, never Sneagan (`/feedback/nisfeb-identity-never-sneagan`); no
AI attribution; never reuse a fake ship's name. The repo already had the
repo-local identity nisfeb <business@nisfeb.com>.

## Base

The worktree branches from `origin/main` 9ebff35 (version 31, the
released code on ricsul), not from the shared checkout's stale `main`
(version 22), so the set tests what ships.

## Fleet set

| | |
|---|---|
| set | `calendar` (`calendar  stock  8121  rux` appended to `fleet/sets.conf`) |
| ship | `~rux`, pier `~/fleet/piers/rux`, HTTP 8121 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`, 419M), `compiled` (calendar v31 installed and approved, `%calendar-test` set up, 429M) |
| reset | `fleet reset calendar compiled`: 6.6 s |

`rux` was checked against the given list, lattice memory (also avoided
`lyt`, used on beast for the calendar, and hec, nym, pax), `~/software`
and `~/fleet/piers`. Port 8121 was free.

Build: `PLATFORM_SET=calendar platform/build.sh`, 7 min 40 s, exit 0.

## Installing the calendar

The repo had no install script (memory names orrery's
`desk-dev-deploy.py`, which lived in a scratchpad on beast). New
`scripts/dev-deploy.py <url> <jar> [--add] [--approve]`, adapted from
lattice's: mirrors `code/` into `/calendar-dev/code`, stamps
`version.json` `"31-dev-<time>"`, `--add` POSTs
`/apps/grubbery/desks/add {name: calendar, code: /calendar-dev/code}`,
and `--approve` posts the instance's own `weir.json` as `granted` to
`approve-weir`, then `/apps/grubbery/permits/reload`. First deploy: 620
files in 11 min 9 s (pytz's 599 zones). Afterwards the instance had its
full weir (9 poke, 4 peek, 1 make road), `bang: null`, and
`/apps/calendar`, `calendars.json`, `config.json` answered 200.

## Tooling changes (hoon-development, rollout-tooling)

- The kit's `offline-test.py` could not run calendar's suites: it pasted
  only the test's direct `/+` imports and knew nothing of grubbery's `/<`
  and `/&`. It now follows imports inside libs (`/+`, `/-`), builds each
  lib once, and with `DIALECT=grubbery` reads `/<` under `CODE`, binds a
  `/&` directory as grubbery's `(axal (map @ta mime))`, and puts
  `PRELUDE` faces in every lib. Regression: dev desk 38/24/5 and lattice
  258 still pass. README documents it.
- `hoon-test.sh` and `ship-cookie.sh` exited immediately when `VERE` was
  unset on a fleet pier: the new fallback's `ls` exits 2 for the empty
  pier-side glob, and `set -e` with pipefail ended the script. Fixed.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`) | 76 passed, 0 failed, 5 suites, ~90 s in parallel (each suite ~55-80 s, mostly the 599 zone files) |
| ship (`hoon-test.sh ~/fleet/piers/rux`) | 76 passed; 86 s on the first run (pytz build), 10 s after, and 10 s after `reset compiled` |
| ship, `scripts/edge-matrix.py` | EDGE MATRIX PASSED (60 checks), 3 min; then reset to compiled |
| ship, `scripts/roundtrip.sh` | not a result: needs events on the ship, and `compiled` has none |

76 is the count release v31 recorded ("unit 76"). The pure libs in
`hoon-test.conf` were already covered (`dav` and `gcal` through the
`calendar-core` suite, which imports them), so no new suites were
written; the new part is that they run offline.

## Commits

calendar, branch `dev-platform` (on 9ebff35):

- c370541 bump: update the vendored hoon-test-kit, with offline-test.py
- c5fd864 test: run the Hoon suites offline through vere eval
- 8799f0c bump: the vendored kit at 789952a, its vere fallback fixed
- 961b0c1 feat: dev-deploy.py installs code/ on a fake fleet ship
- 6124feb docs: TESTING.md for the calendar fleet set

hoon-development, branch `rollout-tooling`:

- 1fa30ac feat: add fleet set calendar (~rux, port 8121)
- bdf67aa feat: offline-test.py follows imports and reads grubbery's
- 789952a fix: the vere fallback no longer exits when one glob is empty
- the state line and this report (docs commit)

## For sneagan

- Review and push/merge `dev-platform` when you want it. It changes
  scripts, the vendored kit and docs; `code/` is untouched, so it ships no
  new desk version, but a push to main still wakes ricsul's forge poll.
- The shared checkout `~/software/personal/calendar` sits on `main` at
  version 22, nine releases behind origin; left alone, since other
  sessions may use it.
- Its `origin` is `git@github.com:nisfeb/calendar.git`, and this machine
  has no `~/.ssh/config`, so no `git@nisfeb:` alias: a push from here
  would authenticate with the default key. Lattice's checkout is the
  same. The fetch was read-only.
- The ship-to-ship gates need a second ship; the set has one. Adding a
  second ship to `calendar` is a one-word change to its sets.conf line
  and a rebuild, if you want those gates on foundation.
