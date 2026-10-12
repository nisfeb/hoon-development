# Rollout report: trunk

Status: **done**. Branch `dev-platform` in the worktree `~/software/groundwire/trunk-dev-platform`, unpushed, upstream unset. The shared checkout `~/software/groundwire/trunk` (on `main` at 367130a, clean) was not switched or edited: only `git fetch origin` and the `worktree add` ran there. Nothing was pushed, merged, published or deployed. ~ricsul-bilwyt, the older trunk ships (~hec, ~nym) and every ship outside the `trunk` set were not touched.

## Standing rules followed

From lattice: `/feedback/nisfeb-identity-never-sneagan` (the repo already had nisfeb <business@nisfeb.com> locally, and every commit on the branch is nisfeb), `/feedback/deploy-only-to-tyr` and the trunk release entries (ricsul deploys only on sneagan's word, so nothing went near it), `/feedback/never-reuse-fake-ship-names`, `/feedback/never-root-around-for-secrets` (the only secret used is the fake ship's own `+code`, read by the kit's `ship-cookie.sh` over conn.sock and never printed). Trunk's AGENTS.md: Doom types, no scope, lines <= 72, no AI attribution (checked by awk and grep over the range). The trunk desk's own code is unchanged.

## Base

`dev-platform` is cut from **origin/main d383bd4** ("Merge pull request #17 from gwbtc/docs/galene-ice-servers"), fetched first. Local `main` was 367130a, 11 commits behind: it lacked wire 17's security fixes, wire 18 (grubbery calls, 11980c5) and the browser checks. Per `/project/trunk/wire18-grubbery-calls`, ricsul runs main 11980c5 (desk revision 37); d383bd4 adds only docs on top, so the branch tests what ricsul runs. The remote is `git@github.com:gwbtc/trunk.git` (the default key is Sneagan); only fetched.

## Fleet set

| | |
|---|---|
| set | `trunk` (`trunk  stock  8136  rud`, hoon-development 6245add) |
| ship | `~rud`, HTTP 8136, pier `~/fleet/piers/rud` |
| build | `PLATFORM_SET=trunk platform/build.sh`, exit 0 on the second try (below); grubbery eed73a6, compile report 4 as the pin; ~rud segfaulted once after grubbery's first compile (the known vere 4.6 crash) and build.sh restarted it |
| snapshots | `bare`, `golden` (platform, 419M), `compiled` (trunk wire 18 from the worktree + `%trunk-test` set up, 422M); `snap` 15 s, `reset` about 10 s |
| state | stopped (`fleet down trunk`) at the end; 26G free on disk |

`rud` was checked against the given list, lattice memory (~mev is grubbery forge-ci's ship on beast, ~wet a real Groundwire galaxy, ~hec ~nym ~pyx ~tuc trunk's own; all avoided), `~/software`, `~/fleet/piers` and the repos. One ship: trunk's checks need no second ship (see "Not run").

The first `fleet golden trunk` failed: ~rud's vere exited during the boot (no window, no core dump, an empty 52K pier) and fleet timed out after 600 s. I removed that partial pier by hand (fleet archive refuses a pier its sets.conf names) and the second build ran clean. The stock pill already ships `%groups` and `%landscape`, which trunk's desk and its `%activity` watch need.

### Does trunk need grubbery or another app on the ship?

Its own checks (`gen/test-*`) are pure and need nothing. Its grubbery path (wire 18 `-as` actions) needs grubbery on the same ship, and the platform has it: eed73a6's `/code/mar/clay/trunk/trunk-action.hoon` is `docs/grubbery-trunk-action.hoon` (header comment aside), checked live. The push path needs `%groups`' `%activity`, which the stock pill has. Galène (the SFU) is outside the ship and is not on this machine.

## Trunk repo work (dev-platform, on d383bd4)

- 2884c72 test: vendor hoon-test-kit at f5034e6
- 5df8db1 test: run the desk's checks and new lib suites offline (`tests/lib/`: the three generators wrapped as suites, `trunk-jwt` with two tokens pinned after an outside HMAC check, `trunk-json`'s `+roster-from-json`, which nothing covered; `hoon-test.conf`, `scripts/offline-tests.sh`)
- a7daf32 feat: fleet-deploy.sh installs %trunk on a fake fleet ship (the README's desk steps typed into the dojo, the commit confirmed by sha-256 on the ship, waits for `version.json` to answer the worktree's wire; refuses non-fleet piers and non-local URLs)
- f281937 test: ship-checks.sh runs trunk's live checks on a fleet ship
- e1c8f1b test: check grubbery's trunk marc nests in action:trunk
- 18855b3 docs: TESTING.md for the trunk fleet set

`tests/` is outside the README's copy list, so it never lands on the `%trunk` desk.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`) | 15 passed of 15, 6 suites, about 15 s |
| ship (`hoon-test.sh ~/fleet/piers/rud`) | 15 passed, about 5 s (twice, the second from `compiled`) |
| `ship-checks.sh` | 13 of 13, about 7 s, twice from `compiled` |

The suites bite: a one-character mutant of `+endpoint` in trunk-guest fails `trunk-guest`; three roster mutants (the 'admin' role name, the 'sects' fallback, an unknown seats shape) each fail `trunk-json`; a marc whose `%app-room-rotate-as` gains a field fails two `grubbery-marc` tests. The JWT tokens were verified with Python's `hmac` and `base64` before pinning: the signatures check and the claims decode as expected.

`ship-checks.sh`:

- `version`: wire 18, matching the worktree.
- `gens`: `+trunk!test-push`, `test-guest`, `test-mnemonym` built from the ship's `%trunk` with a `%ca` scry (guarded by `%cu`) answer `%ok`.
- `allow`: from a khan thread (gall's `%spider`, another agent): `%set-call-mode` and `%app-hosting` are refused, and the nack's innermost trace frame is the allowlist `?>` at app/trunk.hoon line 739, not the `!<`. A first `%app-room-open-as` registers `spider/probe` switched off with no room. The owner switches it on through `/apps/trunk/action` (204). An open then makes room `party` and a close removes it. Every step reads `/x/guests` back and needs a positive match (a missing or empty read fails), so no negative check can pass on an empty read. No `?raw=1` reads are involved.
- `marc`: grubbery's marc on the ship has the docs copy's code.

The first `allow` draft expected a room straight after the first open; trunk's code registers the app switched off and denies the room, as guest-seats.md says, so the check was fixed, not trunk.

Not run:

- The browser checks (`test/browser/`, 23 checks): they need a local Galène 1.1, which this machine does not have (node 26 and chromium are here).
- Two-ship push end to end (DMs, channel posts, `%activity` reads, rings): needs a second ship and a local HTTP endpoint as the device.
- A real grubbery app calling trunk through the kernel, and app guest tickets (need an SFU). The marc suite, the marc check and the `allow` check cover the pieces.
- Mutation runs (`hoon-mutate.py`).

## Commits

trunk, branch `dev-platform` (on origin/main d383bd4): 2884c72, 5df8db1, a7daf32, f281937, e1c8f1b, 18855b3 (above).

hoon-development, branch `rollout-tooling`:

- 6245add feat: add fleet set trunk (~rud, port 8136)
- the state line and this report (docs commit)

No kit or platform change.

## For sneagan

- Review `dev-platform` (6 commits on gwbtc/trunk main d383bd4) when you want it; not pushed. It changes nothing under the desk's directories.
- The shared checkout's local `main` is 11 commits behind origin/main; its remote is `git@github.com:` (Sneagan's default key). Fix before any push.
- `lib/trunk-jwt.hoon`'s header promises a round-trip covered by `+test-vector`, which does not exist; `tests/lib/trunk-jwt.hoon` now is that vector. Worth a line in the lib, or leave it.
- Galène on foundation (or a second ship in the set) if you want the browser checks or push end to end on the fleet.
- ~rud's first boot died with no trace; the second was clean. One more data point for the vere 4.6 crashes in platform/README.md.
