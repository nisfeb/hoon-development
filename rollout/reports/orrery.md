# Rollout report: orrery

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/orrery-dev-platform` (nisfeb/orrery), unpushed, no
upstream. The main checkout `~/software/personal/orrery` was not
touched (still `main` at ec98efc, version 59); only `git fetch` ran
there, which moved `origin/main` to 3f54c93 (version 103) and added
`origin/tweak/family-icon`. Nothing was pushed, merged, released or
deployed, and ~ricsul-bilwyt was not contacted.

## Standing rules followed

From `/project/orrery/status`, `/project/orrery/release-procedure` and
`/feedback/*`: a push to main plus a forge pull on ricsul is a release,
only at sneagan's word; ricsul actions are sneagan's; nisfeb identity,
never Sneagan (the repo already had nisfeb <business@nisfeb.com>
locally); no AI attribution; commit lint (lowercase subjects, lines
<= 72); never reuse a fake ship's name; other sessions own orrery's
other test ships (~dem, ~ten, ~fyl, ~lyt, ~feb, ~nec on beast), which
were not touched.

## Base

`origin/main` 3f54c93, "feat: release version 103", the code ricsul
runs, not the shared checkout's stale `main` (version 59).

## Fleet set

| | |
|---|---|
| set | `orrery` (`orrery  stock  8122  wyl` appended to `fleet/sets.conf`) |
| ship | `~wyl`, pier `~/fleet/piers/wyl`, HTTP 8122, loopback 12326 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`, 419M), `compiled` (orrery 103 installed, 18 roads approved, `%orrery-test` set up, 441M) |
| reset | `fleet reset orrery compiled`: 8.7 s |

`wyl` was checked against the given list, lattice memory (also avoided
orrery's ten, fyl, dem, lyt, feb, nec, wex and hec, nym, pax),
`~/software`, `~/fleet/piers` and the tmux windows. Port 8122 was free.

Build: `PLATFORM_SET=orrery platform/build.sh`, about 7 minutes, exit
0; vere crashed once after grubbery's first compile, as expected, and
the script restarted it.

## Installing orrery

Orrery already had `scripts/dev-deploy.py <url> <jar> code [--add]`
(mirror `code/` into `/orrery-dev/code`, stamp `version.json`,
`desks/add`), so it was extended rather than replaced:

- `--approve`: waits for the instance's own `weir.json` (read through
  `/grubbery/api/file/...`; the ball's `?raw=1` answers 307 to the
  script's non-following client), posts it as `granted` to
  `approve-weir`, then `/apps/grubbery/permits/reload`. The wait is 15
  min: orrery's first build took over 5.
- A redeploy writes only files that differ (json always sent). The
  first deploy took 8 min 48 s for 42 files; the approve run after it
  1 min 24 s.
- It refuses any non-localhost URL. orrery's own dev ships are all on
  localhost, so their use is unchanged.

After approval: instance `bang` null, weir 10 poke, 7 read, 1 write
roads; `/apps/orrery` 200, `/apps/orrery/api/version` `{"version":103}`.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 249 passed, 0 failed (orrery 60, nexus 81, generator 108), 75 s in parallel |
| ship (`hoon-test.sh ~/fleet/piers/wyl`) | 249 passed, 48 s |
| `key-matrix.py` | ALL OK, 125 checks, 2.5 min |
| `mcp-matrix.py` | ALL OK, 46 checks, 1 min |
| `page-smoke.py` | ALL OK, 13 checks (page-test.js 153 inside) |
| `code-closure.py`, `load-rows.py` | clean |
| `api-matrix.py` | refuses to start without calendar and auspex desks; with `--partial` and `ONLY='time to leave,outdoors,place lookups,a reload keeps'` from a fresh `compiled`: 63 ok, 4 failed (two time-to-leave checks, the parks pass not landing within its 60 s wait; parks-last.json showed it landed later, near 1 added 1). Timing on this box, not set-up; not chased. |

The only pure lib, `code/lib/orrery.hoon`, already had all three
suites; `orrery-mcp.hoon` and `lib/tools/` use fibers and the nexus, so
they get no offline suite (the MCP gate covers them). The existing
`scripts/eval-tests.sh` (named in the release checklist) is kept.

The set was reset to `compiled` after the gates.

## Commits

orrery, branch `dev-platform` (on 3f54c93):

- 873479c bump: update the vendored hoon-test-kit, with offline-test.py
- c61bf21 test: run the Hoon suites offline, all three at once
- 1cb44f9 feat: dev-deploy.py approves the weir and skips unchanged files
- 7a7053f docs: TESTING.md for the orrery fleet set

hoon-development, branch `rollout-tooling`:

- a69f048 feat: add fleet set orrery (~wyl, port 8122)
- the state line and this report (docs commit)

The shared kit was not changed.

## For sneagan

- Review and push/merge `dev-platform` when you want it. `code/` is
  untouched, so it ships no new version; a push to main still lands on
  the forge at the next manual pull.
- The shared checkout sits on `main` at version 59, 44 releases behind
  origin; left alone, since other sessions may use it.
- Its `origin` is `git@github.com:nisfeb/orrery.git`. The release
  procedure pushes with `-i ~/.ssh/nisfeb`, and this machine has no
  `~/.ssh/nisfeb` key, so a push from here would use the default key.
  The fetch was read-only.
- The full api gate and the two-ship gates (ship-share, twins,
  location, pairing, sharing) need calendar and auspex desks and a
  second ship. Adding a second ship to `orrery` is a word in its
  sets.conf line and a rebuild; installing calendar and auspex on `~wyl`
  needs their dev-deploy scripts run against it. Your call whether
  foundation should carry the full gate.
