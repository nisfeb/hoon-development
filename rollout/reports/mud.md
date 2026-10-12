# Rollout report: mud

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/mud-dev-platform`, unpushed, no upstream. The main
checkout `~/software/personal/mud` was not touched (still `master` at
7f7846e, level with origin, clean); only `git fetch` ran there, and it
brought nothing new. Nothing was pushed, merged, released or deployed:
~foppel, mud.nisfeb.com, the nisfeb.com uploads, ~zod, ~sev,
~ricsul-bilwyt and every other set were not touched.

## Standing rules followed

From `/project/mud/*`, `/feedback/mud/*`, `/reference/mud/*` and
`/feedback/*`: the origin is a self-hosted ssh remote, never pushed;
`deploy.sh` was only run with `--desk` and `--content` pointed at ~nux
(never `--client` or `--docs`, which upload to nisfeb.com, and so never
an rsync near `mud-app/audio/`); a hung `|commit %mud` needs a person,
so `fleet-deploy.sh` reports and stops rather than retrying; test ships
from plain vere 4.6, never the Groundwire pill (the platform's pill is
stock); no AI attribution; Doom types, lines <= 72; nisfeb identity (the
repo already had nisfeb <business@nisfeb.com> locally).

## Base

`master` 7f7846e, "feat: the Drawing Room, east of the Shattered
Belfry" (client v86), which `git status` gives as current and level with
`origin/master`. Lattice's newest status entries (2026-10-09/10) describe
v74 to v82 on ~foppel; the repo is ahead of them.

## What mud is

A plain Gall desk (`%mud`: agents `%mud-world` and `%mud-character`),
not a grubbery app. It already vendored the kit (at 06d9b5a) with
`hoon-test.conf` (desk `mud-test`, six libs, `SHIP_FILES` base's
`lib/server.hoon`) and 24 suites in `urbit/tests/lib`, run on the old
dev ship ~zod (8081). Its gates: the functional suite
(`functional-test.sh` through `live-check.sh`), `playtest-checks.py`,
`travel-e2e.py` (two worlds) and `validate-world.mjs`.

## Shared kit change

`kit/offline-test.py` looked up `FILES` entries only for `/+` imports,
so mud's `urbit/sur/mud.hoon=sur/mud.hoon` gave every suite "no source
for /- mud". A `/-` now takes a `FILES` entry whose destination is under
`sur/`; `/+` matching is unchanged. hoon-development 78a6d35, by itself,
with the kit README. Rechecked: dev desk offline unix 38, unix-prop 24,
quiz 5; `platform/unit.sh` 24; `bridge/unit.sh` 98.

## Fleet set

| | |
|---|---|
| set | `mud` (`mud  stock  8127  nux`, hoon-development f3bd9da) |
| ship | `~nux`, pier `~/fleet/piers/nux`, HTTP 8127 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`, 420M), `compiled` (`%mud` installed, both worlds loaded, owner character `Owner` logged out, `%mud-test` set up, 436M) |
| state | stopped (`fleet down mud`) at the end |

`nux` was checked against the given list, lattice memory, `~/software`,
`~/fleet/piers`, `~/.groundwire/piers`, processes, tmux windows and the
project scripts; port 8127 was free. One ship: only `travel-e2e.py`
needs two, and it names ~zod and ~sev throughout (below). Build:
`PLATFORM_SET=mud platform/build.sh`, about 10 minutes, exit 0; vere
crashed once after grubbery's first compile (the known 4.6 segfault)
and build.sh restarted it.

## Installing mud

New `scripts/fleet-deploy.sh <pier> <url> [--content] [--test-desk]`.
On a ship where `/mud/api/status` does not answer it types `|new-desk
%mud` and `|mount %mud` into the ship's tmux dojo, copies the base files
the desk needs from the mounted `%base` (dbug, default-agent, server,
skeleton, verb, sur/verb, and the bill, json and mime marks: the set
~zod's desk had), copies `urbit/` as `deploy.sh --desk` does, `|commit
%mud` (checked landed by a `%cu` scry over conn.sock), `|install our
%mud`, and waits for the status route. Otherwise it is `deploy.sh
--desk` on that ship. `--content` is `deploy.sh --content` plus the
owner's character `Owner`, logged in once and quit; `--test-desk` makes
`%mud-test` and runs the kit's setup. It refuses piers outside
`~/fleet/piers` and non-localhost URLs.

First try: `|new-desk` here gives no `mar/bill.hoon`, so the commit
failed on `/desk/bill` (no cast from mime); the script now copies the
bill mark. From `golden`, `fleet-deploy.sh ... --content --test-desk`
ran end to end in 57 s.

The functional suite's "setname refuses the owner's name" failed on a
fresh world: it assumes an owner character named Owner, which the suite
itself only creates later. ~zod has had one for months. `compiled` now
has it (above), and the suite passes from it.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 343 passed, 0 failed, 24 suites, 2 min 23 s on 16 cores (each suite builds the 2 MB engine) |
| `validate-world.mjs` | 0 errors, 3 warnings, 135 rooms |
| ship (`hoon-test.sh ~/fleet/piers/nux`) | 343 passed, ~25 s |
| functional suite (`live-check.sh`) | first run 120/121 (the Owner check above); from the new `compiled`: all 121 pass, 20 s |
| `playtest-checks.py` (default set) | PASS, 31 checks, 8 min |
| `playtest-checks.py --only idle` | PASS, from a fresh reset, 31 s |
| `travel-e2e.py` | not run: needs two worlds, and names ~zod/~sev in 173 places |
| mud-client tsc/vitest | not run: no `node_modules` in the worktree; outside the Hoon platform |

`playtest-checks.py` subscribed and poked `'ship': 'zod'` in its
channel calls; it now reads the ship from `/~/host` (81c2951), so it
runs on any ship and is unchanged on ~zod. All six libs already had
suites, so no new suites were written; the new part is that all 24 run
offline. The set was reset to `compiled` after the gates.

## Commits

mud, branch `dev-platform` (on master 7f7846e):

- 626b3e3 bump: update the vendored hoon-test-kit, with offline-test.py
- 8811624 test: run the 24 Hoon suites offline through vere eval
- 81c2951 tweak: playtest-checks.py addresses the ship that serves --url
- 899319f feat: fleet-deploy.sh installs %mud on a fake fleet ship
- a5063de docs: TESTING.md for the mud fleet set

hoon-development, branch `rollout-tooling`:

- 78a6d35 fix: offline-test.py finds a /- import in a FILES entry under sur/
- f3bd9da feat: add fleet set mud (~nux, port 8127)
- the state line and this report (docs commit)

## For sneagan

- Review and merge `dev-platform` into master when you want it (local
  merge; the remote is your own ssh box). `urbit/` and the client are
  untouched, so it ships nothing.
- Cross-world travel on the platform: `travel-e2e.py` and
  `two-ship.sh` are built around ~zod and ~sev. Running them on a fleet
  set means a second ship in `mud` (`mud stock 8127 nux <new>`, rebuild)
  and the scripts taking their ships' names. Your call whether that is
  worth it or ~zod/~sev stay the travel rig.
- The functional suite depends on an existing `Owner` character for one
  check; moving the owner login above that check would make it run on
  any fresh world. Left as is (app test, your call).
- `|new-desk` on this kernel gives no bill mark; `deploy.sh --desk`
  assumes a desk made the ~zod way. Only matters for a fresh ship.
