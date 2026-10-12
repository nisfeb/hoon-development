# Rollout report: register

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/register-dev-platform` (nisfeb/register),
unpushed, no upstream. The main checkout `~/software/personal/register`
was not touched (still `main` at 1233ca0, level with origin); only
`git fetch` ran there, and it brought nothing new. Nothing was pushed,
merged, released or deployed; the user-test comet ~hadmyn, ~ricsul-bilwyt
and every other set were not touched.

## Standing rules followed

From `/project/register/status`, `/project/register/hoon-testing`,
`/project/register/user-test-ship` and `/feedback/*`: never write to the
comet or ricsul (a push to main is what the forge pulls, so nothing was
pushed); never abandon a conn.sock request (only the kit and `u` spoke
to ~tev); no AI attribution; Doom commit types, lines <= 72; nisfeb
identity (the repo already had nisfeb <business@nisfeb.com> locally;
origin is `git@github.com:nisfeb/register.git`). Register's own history
uses plain sentence subjects; the new commits use Doom types as the
loop asks.

## Base

`origin/main` 1233ca0, "Filter the roster for parties with a first-time
pilgrim in them", `code/version.json` 16. Lattice's status entry still
describes version 13 on ~wex; the comet entry describes version 15.

## Fleet set

| | |
|---|---|
| set | `register` (`register  stock  8126  tev`, hoon-development 70a5c10) |
| ship | `~tev`, pier `~/fleet/piers/tev`, HTTP 8126 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`, 420M), `compiled` (register 16 installed, weir approved, stub mode, `%register-test` set up, 424M) |
| state | stopped (`fleet down register`) at the end |

`tev` was checked against the given list, lattice memory, `~/software`,
`~/fleet/piers`, the processes and the tmux windows; port 8126 was free.
One ship: register's gates need no second one. Build:
`PLATFORM_SET=register platform/build.sh`, about 7 minutes, exit 0, no
vere crash this time.

## Installing register

New `scripts/dev-deploy.py <url> <jar> [--add] [--approve]`, from
auspex's, with three register-specific changes:

- the four PNGs (logo, favicon, the two icons) are not text, so they go
  up through the explorer's multipart upload, which lays them `%mime`
  as the nexus's `/&` imports want; a changed one is deleted and
  uploaded again;
- register's `weir.json` lists `{road, why}` objects, so the grant is
  built from the roads (poke bowl.sig, eyre, iris, behn; peek link);
- after approve-weir it culls a `main.sig` or `web.sig` that parked
  while jailed (armillary's step), then reloads.

`--add --approve` took 80 s; `bang` null, both fibers unbanged,
`/apps/register/` 200, `logo.png` served byte-identical. The app stays
in stub mode: no key is set, so no card or mail leaves the ship.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 95 passed, 0 failed (register 65, register-http 11, register-mail 5, register-stripe 14), 9 s |
| offline, `node scripts/checkin-test.js` | ALL OK, 201 |
| `code-closure.py code` | closed, 34 files |
| ship (`hoon-test.sh ~/fleet/piers/tev`) | 95 passed, 8 s |
| `api-matrix.py` | first run 325/332: seven audit-ring checks read `?raw=1` with plain curl, and on eed73a6 that read answers 307 to `/grubbery/api/file/...` (armillary's finding). Fixed by following the redirect on raw reads (eb63623); rerun from `compiled`: ALL OK, 332, 8 min |
| `page-smoke.py` | ALL OK, 5 s |
| `weekend-sim.py` | ALL OK, 43, 1.5 min |
| `public-form-click`, `public-edit-click`, `public-checkin-click`, `admin-refresh-click`, `checkin-click` | ALL OK (31, 65, 13, 17, 22) |
| `admin-click.js` | 32 of 33; one check fails reproducibly, below |

All four libraries are pure and already had suites, so no new suites
were written; the new part is that they all run offline. The nexus is
still covered only by the HTTP gate.

### admin-click: typing right after a note save is lost

"and saying no keeps the page and the typing" fails on ~tev on every
run from `compiled`. Sampling the field showed the leave guard is fine:
the typed note is repainted away 300 to 1000 ms after it is typed, with
no navigation. A note is an op `runAll` does not paint locally, so the
save ends in `later()`, a `refresh()` 400 ms after the write returns,
and `refresh()` repaints the record from the ship without checking
`dirty` (unlike `reconcile` and `catchUp`). On ~wex the write took
seconds, longer than the test waits; on a fast fake ship the race
shows. An organizer who saves a note and keeps typing within half a
second loses the new typing. `code/` was not changed: that is an app
fix for sneagan to decide on (guard `refresh()`'s reg branch with
`dirty`, or paint the note op locally).

## Commits

register, branch `dev-platform` (on 1233ca0):

- 2ffb861 bump: update the vendored hoon-test-kit, with offline-test.py
- 14f0a44 test: run the four Hoon suites offline through vere eval
- 97d5990 feat: dev-deploy.py installs code/ on a fake fleet ship
- eb63623 fix: the gates follow the ball's redirect when they read the ring
- 6f7a4c3 docs: TESTING.md for the register fleet set

hoon-development, branch `rollout-tooling`:

- 70a5c10 feat: add fleet set register (~tev, port 8126)
- the state line and this report (docs commit)

The shared kit and platform were not changed.

## For sneagan

- Review and push/merge `dev-platform` when you want it. `code/` is
  untouched, so it ships no new version.
- eb63623 matters before the next release gate: on the current kernel
  seven api-matrix ring checks read nothing without it.
- The admin note race above: a small `admin.js` fix, your call.
- The click-throughs still default to `http://localhost:8080`, which is
  ~tyr (the lattice harness). TESTING.md says always set `REG_BASE`;
  changing the default is a one-line change if you want it.
- Live mode (Stripe and Resend test keys) is not exercised on this set:
  it needs your keys, which stay on the comet.
