# Rollout report: ecash

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/ecash-dev-platform`, unpushed, no upstream. The
main checkout `~/software/personal/ecash` was not touched (still
`master` at eb7b56a, clean); only `git fetch origin` ran there.
Nothing was pushed, merged or deployed: not to origin (asimov), not to
the public GitHub mirror nisfeb/ecash, not to ricsul, mint.nisfeb.com
or ~minter. The old ~zod and its ecash test services were not touched;
no other set was touched.

## Standing rules followed

From `/project/ecash/*`, `/reference/ecash-*` and `/feedback/*`: never
push (and never `--all`/`--mirror`/`--tags` to GitHub: an old branch
carries a fakezod cookie); commits as nisfeb <business@nisfeb.com>
(already the repo-local identity); Doom types, lines <= 72, no AI
attribution; desks are zuse 408 only; the JS suites' `SHIP_URL` has no
default and destructive suites refuse non-loopback ships; mocks follow
real LNbits (201, async settle). Money safety: only fake ships, every
mint starts with Lightning `none`, the only Lightning backend ever
configured was the suites' own `mock-lnbits.mjs` on localhost, and no
keys, seeds, macaroons or tokens were looked for or used. The ships'
login codes went through the kit's `ship-cookie.sh` (never printed).

## Base

The checkout's `git status` gives `master` as current (tracking
`github/master`, eb7b56a, June). Lattice said origin was at 08c2bd1;
`git fetch origin` brought `master` eb7b56a..08c2bd1 (the 2026-09-28
review, the vendored kit, the Hoon suites, `%tessera`) and the old
`local-master-2026-03` branch. 08c2bd1 is a fast-forward of local
master, so `dev-platform` is based on **origin/master 08c2bd1**
("feat: tessera, blind-signed access tokens"); building on eb7b56a
would have tested June code with no Hoon suites. Local `master` was left
at eb7b56a: fast-forwarding it is your call.

## What ecash is

Two plain Gall desks built by `./build.sh` (peru pulls base-dev's
dbug, default-agent, marks into `dist/` and `dist-tessera/`):
`%ecash` (the Cashu mint, `/v1/*`, admin `/apps/ecash`) and `%tessera`
(NUT-22 access tokens, `/tessera/*`, `/apps/tessera`, plus the
`%tessera-demo` guestbook). Already vendored the kit (13bc43f) with six
suites in `tests/lib` (one per pure lib: curve, bdhke, ecash-http,
blind, ecash-rules, tessera-rules). Gates: `run-tests.mjs` (18 JS
suites, the release gate) and `test-tessera-ships.mjs` (three ships
over Ames).

## Fleet set

| | |
|---|---|
| set | `ecash` (`ecash  stock  8128  lut sep byn`, hoon-development dc5b0d2) |
| ships | `~lut` (issuer, 8128), `~sep` (holder, 8129), `~byn` (third, 8130), piers `~/fleet/piers/<ship>` |
| snapshots | `bare` (705M), `golden` (grubbery eed73a6 + `%unix` on all three, 1.3G), `compiled` (both desks on all three, `%tessera-demo` on ~lut, `%ecash-test` set up on ~lut, 1.3G) |
| state | stopped (`fleet down ecash`) at the end |

Three ships because `test-tessera-ships.mjs` is a gate and needs an
issuer, a holder and a third verifier ship. The names were checked
against the given list, lattice memory (~mep was rejected: armillary
used it), `~/software`, `~/fleet/piers`, processes and tmux windows;
8128-8130 were free. Build: `PLATFORM_SET=ecash platform/build.sh`,
about 35 minutes, exit 0; vere 4.6 segfaulted once per ship after
grubbery's first compile (the known crash) and build.sh restarted each.

## Installing ecash

New `scripts/fleet-deploy.sh <pier> <url> [--demo] [--test-desk]
[--no-build]`: runs `./build.sh`; per desk, `|new-desk` and `|mount`
when missing, rsyncs the mount to match the dist dir (what `build.sh -p`
does), `|commit` (landed when the desk's `%cz` hash changes, read over
conn.sock), `|install our` the first time, and waits for `/v1/info` and
`/apps/tessera/icon`. `--demo` runs `|rein %tessera [& %tessera-demo]`;
`--test-desk` makes `%ecash-test` and runs the kit setup. It refuses
piers outside `~/fleet/piers`, non-localhost URLs and a URL that is not
the pier's ship. First try waited on a `"pubkey"` field `/v1/info` does
not have (the install itself was fine); it now checks
`"name":"ecash-mint"`. From golden: ~lut 12 s (after the fix), ~sep and
~byn 18 s each.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 120 passed, 0 failed, 6 suites, 15 s |
| offline mutant check | `gth`->`gte` on the secret cap in ecash-rules (`OFFLINE_LIB_ecash_rules`): caught by `test-verify-proofs-secret-cap` |
| ship (`hoon-test.sh ~/fleet/piers/lut`) | 120 passed, 16 s |
| `run-tests.mjs` on ~lut (`scripts/fleet-test.sh`, new) | 18 of 18 suites, 302 checks passed, 0 failed, 2 min 14 s |
| `test-tessera-ships.mjs` on ~lut/~sep/~byn | 34 passed, 0 failed, 9 s |

Lightning suites ran against `mock-lnbits.mjs`, confirmed listening on
3420 (MOCK_PORT, clear of 3399/3410-3413 and of ~zod's 3338). After the
gates the set was reset to `compiled` (fleet reset, seconds) and
stopped. Every pure lib already had a suite, so none were added; the new
part is that they run offline and that all gates run on fleet ships.

Blocked (recorded, not attempted): the LND backend path and a real
LNbits. Both need a real Lightning node and its secrets (macaroon / API
key); that never goes near a fake ship. The mock models LNbits'
201/async semantics; LND has no mock.

Gotcha met: `pgrep -f run-tests.mjs` in a wait loop matches its own
bash (lattice already warns about `pkill -f mock-lnbits`); in an
interactive shell `ls` is aliased with colour, so
`VERE=$(ls -d ...)` breaks hoon-test.sh: set `VERE` to the literal path.

## Commits

ecash, branch `dev-platform` (on origin/master 08c2bd1):

- 5837d23 bump: update the vendored hoon-test-kit, with offline-test.py
- 21a713e test: run the Hoon suites offline through vere eval
- 94d563d feat: fleet-deploy.sh installs both desks on a fake fleet ship
- fe02f1f test: fleet-test.sh runs the JS suites on fleet ships
- 4cbccfb docs: TESTING.md for the ecash fleet set

hoon-development, branch `rollout-tooling`:

- dc5b0d2 feat: add fleet set ecash (~lut, ~sep, ~byn, ports 8128-8130)
- the state line and this report (docs commit)

No shared kit or platform change.

## For sneagan

- Review `dev-platform` and merge it locally when you want it. It
  touches only `scripts/`, the vendored kit and `TESTING.md`; `desk/`
  and `desk-tessera/` are untouched. Pushing it (origin or GitHub) is
  yours; the GitHub mirror needs master-only pushes.
- Local `master` is at eb7b56a, behind origin/master 08c2bd1; the
  shared checkout was not fast-forwarded.
- The LND backend is still untested against a real node (open since
  the 2026-09-28 review); that needs a regtest node or your call.
- The set is 3.4G of snapshots for three ships; drop ~sep/~byn (one-ship
  set) if you would rather not keep the Ames gate here.
