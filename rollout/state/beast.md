# Rollout state on beast

Machine notes: a global git rule here rewrites `https://github.com/` to `git@github.com:`, which authenticates as Sneagan. Every HTTPS GitHub URL on beast must carry the user (`https://nisfeb@github.com/...`) or use the `git@nisfeb:` ssh alias. Live ships here that fleet did not create: piers in ~/software (dem fyl hec lat-pyl lyt mev nym ryc ten tyr zod), ~/software/armillary-ships (bud lur mep sev), ~/software/furum-spikes (bus wes) and ~/software/personal/zod. The `armillary`, `zod`, `unix` and `lattice` lines in fleet/sets.conf are foundation's: never run fleet on them here. Ports in use on 2026-10-12: 8080-8083, 8091-8093, 8096-8099, 8110, 8111, 8123, 8193, loopback 12321-12328, 3338, 3400, 3401. Run `ss -ltn` before adding a set.

- tooling 1 quick mode: done (merged in main e735f2a)
- tooling 2 snapshots after setup: done (merged in main e735f2a)
- tooling 3 fast snapshots: done (merged in main e735f2a)
- tooling 4 kit merge and offline runner: done (merged in main e735f2a) except archiving nisfeb/hoon-test-kit (needs your go); beast's hoon-test-kit master 06d9b5a is all in kit/ history, and its hoon-test-kit-nexus worktree (nexus-tests 747273f) is an ancestor of master with nothing unique
- tooling 5 dev platform golden: done (built 2026-10-12 on main e735f2a: ~pex :8100, grubbery eed73a6 + %unix, 4 known compile failures; ~/fleet/snaps/dev bare 225M, golden 418M; one vere 4.6 segfault during grubbery's first compile, recovered by build.sh; fleet, platform and bridge unit checks 126, 33, 98 passed; set left stopped)
- athenaeum: skipped (your call, 2026-10-12)
- urbit-mcp-server: skipped (your call, 2026-10-12)
- archivist: skipped (your call, 2026-10-12)
