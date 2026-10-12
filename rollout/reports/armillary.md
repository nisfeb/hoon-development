# Rollout report: armillary

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/armillary-dev-platform` (nisfeb/armillary),
unpushed, no upstream. The main checkout `~/software/personal/armillary`
was not touched (still `main` at bd5da7a); only `git fetch` ran there,
which moved `origin/main` to bce9167 (version 28) and added
`origin/fix/link-lanes-list` and `origin/tweak/family-icon`. Nothing was
pushed, merged, released or deployed; ~ricsul-bilwyt, ~nisfeb and the
`armillary` set (~sev, ~lur, stubs on 3399 to 3402) were not touched.

## Standing rules followed

From `/project/armillary/status`, `/project/armillary/dev-ships` and
`/feedback/*`: a release is a push to main plus a forge pull, only at
sneagan's word, so nothing was pushed; never reuse a fake ship's name;
other sessions own ~sev and ~lur; never `|suspend` grubbery (segfaulted
vere 4.6), so the offline vendor is stopped with Ctrl-D; no AI
attribution; Doom types, lowercase subjects, lines <= 72; nisfeb
identity (the repo already had nisfeb <business@nisfeb.com> locally;
origin is `git@github.com:nisfeb/armillary.git`).

## Base

`origin/main` bce9167, "release: version 28, the browsing reader on the
zdr tier", which lattice's status entry says is live on both ships. The
shared checkout's `main` is at bd5da7a, behind origin; left alone.

## Two ships: build.sh now builds every ship of a set

Armillary's ship-matrix gate needs a vendor and a customer ship.
`platform/build.sh` booted every ship of a set but installed grubbery
and `%unix` only on the first, so it was extended (hoon-development
c4ab69a, by itself on rollout-tooling):

- per-ship state (`use_ship`: ship, pier, log), and `u` addressed as
  `set:ship`, so `wait_for` asks the ship being built;
- `install_ship` (grubbery, then `%unix`) runs for each ship in turn,
  after one download for the set; each ship's terminal goes to its own
  `~/fleet/run/<ship>.build.log`, and the compile report is checked per
  ship before the one golden snapshot;
- the leftover-pier refusal covers every ship; sourced, build.sh only
  defines its functions;
- a one-ship set runs the same sequence as before.

Checks: new `platform/unit.sh` (24 checks, no ship: fleet, u, dojo and
download stubbed): the one-ship trace in order; on a two-ship set
grubbery and `%unix` on both, each pier filled, u asks each ship, one
download, one golden, first ship finished before the second starts, the
snap after both are checked; refusals for a leftover second pier and a
bad compile report on the second ship. A mutant that installs only on
the first ship fails 6 of them. `bridge/unit.sh` (98) extracts
build.sh's helpers from `fl()` now and still passes; `fleet/unit.sh`
126 pass. platform/README.md documents multi-ship sets and unit.sh.

## Fleet set

| | |
|---|---|
| set | `armillary-dev` (`armillary-dev  stock  8124  syx dyr`, hoon-development b00e1fa) |
| ships | `~syx` vendor, HTTP 8124; `~dyr` customer, HTTP 8125; piers `~/fleet/piers/{syx,dyr}`, linked by fleet golden |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix` on both, 837M), `compiled` (armillary 28 on both, ask approved, `%armillary-test` set up on both, 846M) |
| reset | `fleet reset armillary-dev compiled`: 16 s |
| stubs | `scripts/dev-stubs.sh up`: 3410 provider, 3411 Stripe, 3412 BTCPay, 3413 Brave, pointed at ~syx |
| state | stopped (`fleet down armillary-dev`) at the end |

`syx` and `dyr` were checked against the given list, lattice memory,
`~/software`, `~/fleet/piers` and the tmux windows; 8124/8125 and
3410-3413 were free. Build: `PLATFORM_SET=armillary-dev
platform/build.sh`, about 13 minutes, exit 0; vere crashed once on each
ship right after grubbery's first compile (the known 4.6 segfault) and
build.sh restarted it.

## Installing armillary

Armillary already had `scripts/dev-deploy.py <url> <jar> --add`
(mirror `code/` into `/armillary-dev/code`, `desks/add`, approve-weir
with the ten-road ask as `granted`, cull fibers parked while jailed,
reload). It was used unchanged: armillary has no `weir.json` file; its
ask is written into the script. On both ships in parallel, 3 min each;
the platform kernel (eed73a6) parks inbox, client and tick while
jailed, and the script culled and reloaded them. Then `bang` null and
`/apps/armillary` 200 on both.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 167 passed, 0 failed (armillary 100, stripe 23, btcpay 18, openrouter 17, http 9), 12 s in parallel |
| ship (`hoon-test.sh ~/fleet/piers/syx`) | 167 passed, 9 s |
| `render-check.js`, `code-closure.py`, `weir-check.py` | ok; closed (28 files); 0 reached-but-undeclared |
| `api-matrix.py` (~syx, stubs 3410-3412) | first run 191/194: three checks read `?raw=1` with plain curl, and on eed73a6 that read answers 307 to `/grubbery/api/file/...`, so they read nothing (and the negative checks next to them passed on empty reads). Fixed with `curl -L` (47c56a0); rerun from `compiled`: ALL OK, 194, 8.5 min |
| `ship-matrix.py` (~syx vendor, ~dyr customer, offline section by Ctrl-D and `fleet up`) | ALL OK, 219, 29 min |
| `page-smoke.py` | ALL OK, 15, 5 s |
| `live-matrix.py` | not run: needs real Stripe test and BTCPay credentials |

All five libs are pure and already had suites, so no new suites were
written; the new part is that all of them run offline. The set was
reset to `compiled` after the gates.

## Commits

armillary, branch `dev-platform` (on bce9167):

- 9cfe835 bump: update the vendored hoon-test-kit, with offline-test.py
- a87924a test: run the five Hoon suites offline through vere eval
- fd366a5 tweak: ship-matrix.py takes its stub ports from the environment
- 47c56a0 fix: the gates follow the ball's redirect when they read a raw grub
- a5d78e1 feat: dev-stubs.sh runs the gates' stubs for the armillary-dev set
- 1e11cbd docs: TESTING.md for the armillary-dev fleet set

hoon-development, branch `rollout-tooling`:

- c4ab69a feat: build.sh installs the platform on every ship of a set
- b00e1fa feat: add fleet set armillary-dev (~syx, ~dyr, ports 8124-8125)
- the state line and this report (docs commit)

The shared kit was not changed.

## For sneagan

- Review and push/merge `dev-platform` when you want it. `code/` is
  untouched, so it ships no new version.
- 47c56a0 matters beyond this set: on any kernel where a ball `?raw=1`
  read redirects, api-matrix's "names the ship nowhere" checks passed on
  empty reads. Worth merging before the next release gate.
- build.sh's multi-ship path (c4ab69a) lets auspex (`xship.mjs`) and
  orrery (two-ship gates) get a second ship: add a ship to their
  sets.conf line and rebuild, or build a new set.
- The shared checkout sits on `main` at bd5da7a, behind origin; left
  alone.
