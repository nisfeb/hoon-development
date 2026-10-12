# Rollout report: grubbery

Status: **done**. Branch `dev-platform` in the worktree
`~/software/groundwire/grubbery-dev-platform`, unpushed, upstream unset.
The shared checkout `~/software/groundwire/grubbery` (on `orrery-stock`)
was not switched or edited: only `git fetch fork` and `git fetch origin`
ran there, plus the `worktree add`. Nothing was pushed, merged, published
or deployed; ~ricsul-bilwyt was not contacted.

## Standing rules followed

From lattice: `/feedback/nisfeb-identity-never-sneagan` (repo-local
identity is nisfeb <business@nisfeb.com>, checked before the first commit;
every commit on the branch is nisfeb), `/feedback/never-publish-grubbery-on-ricsul`
(nothing near ricsul), `/feedback/grubbery-upstream-prs-minimal-off-develop`
and `/feedback/name-grubbery-branches-fully` (branches named with repo).
Doom types, no scope, lines <= 72, no AI trailers (checked by awk).

## Base

`dev-platform` is cut from **nisfeb/grubbery dist/single-release eed73a6**
(after `git fetch fork`). Why: `/reference/grubbery-kernel-branch` (verified
2026-10-11) says dist/single-release is the kernel ricsul and every app
is built against, and our release line; gwbtc/grubbery develop is
upstream, where only single minimal PRs go. eed73a6 is also the platform's
pin (`platform/grubbery.ref`), so the set and the app sets run the same
grubbery until this branch moves. gwbtc/grubbery develop was force-updated
on fetch (d0158d9 -> fce2934); not used.

## Platform change (hoon-development, rollout-tooling)

ed99e52 `feat: build.sh installs grubbery from a local checkout with
GRUBBERY_SRC`, by itself, with platform/README.md:

- `GRUBBERY_SRC=<checkout>` copies `<checkout>/desk/` onto the stock ships
  instead of downloading the pin; same steps otherwise (%unix, compile
  report check, golden). Refused before boot if `desk/sys.kelvin` is
  missing. The closing line names the checkout and `git describe --dirty`.
- `GRUBBERY_BAD=<n>` overrides the expected compile-failure count.
- Default unchanged. `platform/unit.sh` 33 passed (24 before, +9:
  no download, the checkout's desk in the pier, same trace as the pin,
  closing line, missing desk refused with nothing booted, GRUBBERY_BAD
  and its default). `bridge/unit.sh` 98 passed.

Kit fix f5034e6 `fix: offline-test.py counts a failure whose verdict
spans lines`: the summary counted `%.n <<` on one line, but a failing
verdict prints `%.n` and `<<` on separate lines, so every earlier
offline run with failures printed "0 failed" (the exit code was right).
Rechecked: dev desk unix 38, unix-prop 24, quiz 5 offline unchanged.

## Fleet set

| | |
|---|---|
| set | `grubbery` (`grubbery  stock  8135  mun`, 7ce795f) |
| ship | `~mun`, HTTP 8135, pier `~/fleet/piers/mun` |
| build | `GRUBBERY_SRC=~/software/groundwire/grubbery-dev-platform PLATFORM_SET=grubbery platform/build.sh`, exit 0, ~15 min, compile report 4 (as the pin); no vere crash |
| snapshots | `bare`, `golden` (worktree desk at eed73a6 + %unix), `compiled` (+ `%grubbery-test` set up), 421M; `snap` 15 s, `reset` 6 s |
| state | stopped (`fleet down grubbery`) at the end |

One ship: grubbery's own suites are pure lib tests and need no second
ship. `mun` was checked against the given list, lattice memory (also
avoiding ~lyx/~ryx used in an earlier grubbery rehearsal), `~/software`,
`~/fleet/piers` and the rollout texts. 8135 was free. Disk 28G free after.

## Grubbery repo work (dev-platform, on eed73a6)

- 536d1e4 test: vendor hoon-test-kit at f5034e6
- b58f82e test: run desk/tests offline through vere eval and on a test desk
  (`hoon-test.conf`: DESK grubbery-test, LIBS the 10 desk/lib files the
  suites reach, CODE=desk, TESTS=desk/tests, FILES sur/push;
  `scripts/offline-tests.sh` runs all suites in parallel)
- 24e7c19 feat: ship-sync.sh puts desk/ on a fleet ship's %grubbery
  (the dev loop: rsync desk/ onto the pier's mounted %grubbery and
  kiln-commit over conn.sock; refuses piers outside ~/fleet/piers;
  leaves out names clay cannot hold, `WEBSOCKET.md`, `CLAY.md`)
- ee1617a docs: TESTING.md for the grubbery fleet set

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`) | 423 passed, 3 failed, of 426, 8 suites, ~25 s |
| ship (`hoon-test.sh ~/fleet/piers/mun`) | 423 passed, 3 failed, ~11 s (twice, the second from `compiled`) |
| ship-sync probe | a one-line comment in desk/lib/hkdf.hoon synced and committed in ~100 s, grubbery still running, the ship's file had the 20 extra bytes; `reset compiled` undid it in 6 s |
| HTTP smoke (cookie via ship-cookie.sh) | /grubbery/ball 200, /grubbery/ball/code/mar?list=1 200, /grubbery/explorer 307 |
| `tools/imports-resolve.py desk` | 6 unresolved (bar 0), see below |

The 3 failures are the same offline and on the ship, and are in files
identical on gwbtc/grubbery develop (lib/build, lib/tarball and their
tests do not differ), so they are pre-existing, not the platform:

- `build/test-build-all-no-key-for-failed-build`,
  `build/test-build-all-key-appears-after-fix`: `build-all` gives a file
  that fails to compile a key (0v5.k7m01...); the tests expect none.
  Either the tests are stale or the key on failure is a regression.
- `tarball/test-dap-exists-after-delete`: the expected lump literal has no
  `gain`/`bang` fields, which lump has since gained (stale test).

`desk/tests/lib/quiz.hoon` (5 tests) is excluded: it imports
`lattice-quiz`, which dist/single-release's trim removed.

`imports-resolve.py` (its own docstring says the bar is 0): the two
calendar marks import `/lib/calendar.hoon` (known, in grubbery.ref), and
four `gub/lib/docs-bundle/tools/{read-doc,read-source,search-docs,search-source}.hoon`
import `/lib/docs-mirror.hoon`, which is not on the desk. These four do
not show in grubbery's compile report.

Not run: mutation runs (`hoon-mutate.py`).

## For sneagan

- Review `dev-platform` (4 commits on nisfeb/grubbery dist/single-release
  eed73a6) when you want it; not pushed. It changes nothing under desk/.
- The 3 failing suites and quiz.hoon: fix the tests, or is `build-all`
  keying a failed build a bug? Your call; untouched here.
- docs-bundle's 4 tools import a missing `/lib/docs-mirror.hoon` on
  dist/single-release.
- The shared checkout's remotes are `git@github.com:` (default key is
  Sneagan); lattice says they should go through `git@nisfeb:`. Fetches
  only here, so nothing leaked, but fix before any push.
- Four prunable worktrees are registered in the shared checkout
  (/tmp/gw-*, a jobs dir); left alone.
