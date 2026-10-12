# Rollout report: furum

Status: **done**. Branch `dev-platform` in the worktree
`~/software/groundwire/furum-dev-platform`, unpushed, no upstream. The
shared checkout `~/software/groundwire/furum` was not touched: it is on
`master` at 3af000d with someone's uncommitted, partly staged edits to
`desk/app/furum.hoon` and `desk/lib/furum.hoon`, left as they were. Only
`git fetch origin` ran there. Nothing was pushed, merged, released or
deployed; ~ricsul-bilwyt, its boards and the old spike ships (~bus, ~wes)
were not contacted or touched.

## Standing rules followed

From `/project/furum/*` and `/feedback/*`: never publish grubbery or touch
~ricsul-bilwyt's boards; never |nuke; releases only at sneagan's word (a
push to master plus a forge pull), so nothing was pushed; the self-hosted
ssh origin is never pushed; the test mint is a local nutshell with
FakeWallet, never a real mint; nisfeb <business@nisfeb.com> (already the
repo-local identity); Doom types, no scope, lines <= 72, no AI trailers
(checked by script).

## Base

`git status` in the shared checkout says `master`, "up to date with
origin/master", but that was before the fetch: local master is 3af000d,
the old Gall-era tip. After `git fetch`, `origin/master` is 94cfa61,
"release: version 7, renames reach the directory and its copy stays",
which has `code/` (the grubbery nexus), `tests/nexus/` and the gate
scripts. `dev-platform` is based on origin/master 94cfa61 (its upstream
was unset so a pull can't go anywhere by mistake). The fetch also brought
`origin/{feat/extended-palette,logging-policy,review-and-build-fixes,tweak/family-icon}`.

## Fleet set

| | |
|---|---|
| set | `furum` (`furum  stock  8133  rup hus`, hoon-development 2e5813f) |
| ships | `~rup` host and registry, HTTP 8133; `~hus` reader and payer, HTTP 8134; piers `~/fleet/piers/{rup,hus}` |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix` on both, 838M), `compiled` (furum 7 on both, weir approved, registry pref ~rup on both, `%furum-test` and `%furum-nexus-test` set up on ~rup, 850M) |
| reset | `fleet reset furum golden`: 16 s; `snap compiled`: 29 s |
| state | stopped (`fleet down furum`) at the end |

Two ships because three of furum's five live gates (xship, access, pay)
are two-ship gates; those are where its real bugs have been. `rup` and
`hus` were checked against the given list, lattice memory, `~/software`,
`~/fleet/piers` and repo texts; 8133-8134 were free. Build:
`PLATFORM_SET=furum platform/build.sh`, exit 0; ~hus crashed once after
grubbery's first compile (the known vere 4.6 segfault) and build.sh
restarted it. Disk after: 30G free.

The platform pins grubbery eed73a6; users and ricsul ran 8686402 (per
`/project/furum/dev-ship-kernels`). Everything below passed on eed73a6.

## Installing furum

furum's own `scripts/dev-deploy.py` (mirror `code/` to `/furum-dev/code`,
stamp `version.json`, `desks/add`) gained `--approve`: it waits for the
instance's `weir.json`, posts it as `granted` to approve-weir and reloads
the app (8ff0c8e), and it now refuses any non-localhost URL. Both ships in
parallel, ~3 min. Jailed, the writer's fibers parked (sweep.sig etc.);
after the approval and reload every grub of `furum.furum_app` has `bang`
null, `/apps/furum` answers 200, weir 8 poke, 1 read, 1 write roads.
No cull was needed (unlike armillary).

One setup step the gates need: furum's registry pref defaults to
~ricsul-bilwyt, which a fake ship can't reach, so api-matrix's "renamed
board reaches the directory" check failed on the first run (111/112).
`compiled` sets the pref to ~rup on both ships
(`/apps/furum/admin/registry-ship who=~rup`), as the spike ships had it
set to ~bus.

## Kit change (hoon-development, rollout-tooling)

3780153, by itself with the kit README, keeping old behaviour:
- `offline-test.py` reads `$HOON_TEST_CONF` (default `hoon-test.conf`),
  as `hoon-test.sh` already did: furum has two confs.
- A `/=` path is also looked up under `CODE`, so a grubbery suite's
  `/=  app  /nex/furum/app` finds the nexus.
- A `/<` import of a file not ending `.hoon` (the nexus's
  `/<  icon  icon.svg`) binds the file as a `mime` instead of compiling
  the SVG as hoon.
Rechecked: dev desk offline unix 38, unix-prop 24, quiz 5;
`platform/unit.sh` 24; `bridge/unit.sh` 98; auspex-web 52 and
armillary-http 9 offline, unchanged. Re-vendored into furum by rsync,
`.kit-version` 3780153; furum's local `errors="replace"` patch to
`hoon-mutate.py` is kept on top (it isn't upstream).

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 93 passed, 0 failed, 9 suites (lib: cashu 9, furum 12, furum-rules 9; nexus: cashu 17, furum-board 9, furum 13, furum-registry 2, furum-rules 12, furum-theme 10), 58 s in parallel |
| offline `nexus/nexus` (fibers, 49) | ship-only: vere eval had not built the 127 KB nexus after 20 min (stopped at the controller's 10-min cap on a second probe); excluded by default, documented |
| ship, Gall suites (`hoon-test.sh ~/fleet/piers/rup`) | 30 passed, ~45 s |
| ship, nexus suites (`HOON_TEST_CONF=hoon-test-nexus.conf`) | 112 passed, ~1 min (before the gates and again from golden for `compiled`) |
| `api-matrix.py` (~rup) | 112 ok, 0 failed, 2 min (after the registry pref) |
| `xship.py` (~rup, ~hus) | 60 ok, 0 failed, 2.5 min |
| `access.py` (~rup host, ~hus reader) | 30 ok, 0 failed, 2 min (after the redirect fix) |
| `quiet-gate.py` on ~hus | passed: reload silent; refusing /sys/ames/registry one line, kept; whole grant again silent and cleared |
| `pay.py` (~rup host, ~hus payer, nutshell 0.21.0 FakeWallet on 127.0.0.1:3338 in the session scratchpad) | 25 ok, 0 failed, 3 min; mint stopped after |

After the gates the set was reset to golden, furum reinstalled, the
registry pref and test desks redone and both ship runs repeated before
`fleet snap furum compiled`, so `compiled` carries no gate residue.

Fix on the way (56df998): `access.py`'s raw reads of the usergroup weir
and member list (`?raw=1`) did not follow redirects; on eed73a6 they
answer 307, so the bodies were empty and the "not in" checks (paid
content not public, the public grant forgets deleted boards) would pass
on nothing. They follow redirects now; api-matrix, xship and pay make no
such reads.

Not run: mutation runs (`hoon-mutate.py`), which `docs/hoon-testing.md`
already records per phase.

## Commits

furum, branch `dev-platform` (on origin/master 94cfa61):

- 720843f bump: update the vendored hoon-test-kit, with offline-test.py
- 9df3bf4 bump: the vendored kit at 3780153, which runs the nexus suites offline
- c01d3f3 test: run the Gall and nexus Hoon suites offline through vere eval
- 8ff0c8e feat: dev-deploy.py approves the desk with its own weir.json
- 56df998 fix: access.py follows the ball's redirect when it reads a raw grub
- 4790108 docs: TESTING.md for the furum fleet set

hoon-development, branch `rollout-tooling`:

- 2e5813f feat: add fleet set furum (~rup, ~hus, ports 8133-8134)
- 3780153 feat: offline-test.py reads HOON_TEST_CONF and finds a nexus by CODE
- the state line and this report (docs commit)

## For sneagan

- Review and merge `dev-platform` locally when you want it (origin is
  your own ssh box; never pushed). `code/` is untouched, so it ships no
  new version.
- The shared checkout's local master is the old Gall tip 3af000d, 30 commits
  behind origin/master, with uncommitted, partly staged edits
  to `desk/app/furum.hoon` and `desk/lib/furum.hoon` (the deprecated
  Gall desk). Whose they are and whether to keep them is yours.
- 56df998 matters beyond the fleet: on any kernel where a raw ball read
  redirects, access.py's negative weir checks passed on empty reads.
- The fleet tests on the platform's grubbery eed73a6, not the 8686402
  users run; if furum needs gating on the users' kernel, the platform
  pin (or a per-set kernel) is your call.
- The nexus fiber suite stays ship-only unless vere eval gets fast enough
  on a 127 KB nexus (or the kit caches built libs).
