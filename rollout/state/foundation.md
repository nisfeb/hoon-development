# Rollout state on foundation

- tooling 1 quick mode: done (branch rollout-tooling; full 423 s, quick 215 s)
- tooling 2 snapshots after setup: done (docs; fleet snap/reset already take names)
- tooling 3 fast snapshots: done (fleet --fast snap; 7 s on ~pex)
- tooling 4 kit merge and offline runner: done except archiving nisfeb/hoon-test-kit (needs your go); hoon-test-kit-nexus is an older copy with nothing unique, left as is
- tooling 5 dev platform golden: done (built 2026-10-12, branch dev-desk-u)
- lattice: done dev-platform (lattice worktree ~/software/personal/lattice-dev-platform, 096ccc7; set lattice-dev, ~mec :8120; unpushed)
- calendar: done dev-platform (calendar worktree ~/software/personal/calendar-dev-platform, 6124feb on v31 9ebff35; set calendar, ~rux :8121; 76 tests offline and on ship; unpushed)
- orrery: done dev-platform (orrery worktree ~/software/personal/orrery-dev-platform, 7a7053f on v103 3f54c93; set orrery, ~wyl :8122; 249 tests offline and on ship; key/mcp/page gates ALL OK; unpushed)
- auspex: done dev-platform (auspex worktree ~/software/personal/auspex-dev-platform, 94ae1e8 on 19 c8e6b9f; set auspex, ~nep :8123; ship 202, offline web 52 (other 3 suites need kelvin 408 zuse); api-matrix OK; xship needs a 2nd ship; unpushed)
- armillary: done dev-platform (armillary worktree ~/software/personal/armillary-dev-platform, 1e11cbd on v28 bce9167; set armillary-dev, ~syx :8124 + ~dyr :8125, two ships via build.sh c4ab69a; 167 tests offline and on ship; api-matrix 194, ship-matrix 219 (two ships), page-smoke 15 ALL OK; unpushed)
- register: done dev-platform (register worktree ~/software/personal/register-dev-platform, 6f7a4c3 on main 1233ca0 (version 16); set register, ~tev :8126; 95 Hoon tests offline and on ship; api-matrix 332, weekend-sim 43, page-smoke, 6 of 7 click-throughs ALL OK; admin-click 1 fail (page race, see report); unpushed)
- mud: done dev-platform (mud worktree ~/software/personal/mud-dev-platform, a5063de on master 7f7846e; set mud, ~nux :8127; 343 Hoon tests offline and on ship; functional 121, playtest 31 + idle ALL OK; travel-e2e needs a 2nd ship and names ~zod/~sev; kit fix 78a6d35; unpushed)
- ecash: done dev-platform (ecash worktree ~/software/personal/ecash-dev-platform, 4cbccfb on origin/master 08c2bd1; set ecash, ~lut :8128 + ~sep :8129 + ~byn :8130; 120 Hoon tests offline and on ship; run-tests 18 suites 302 checks, tessera-ships 34 (three ships) ALL OK; LND/real LNbits not tested (needs a real node); unpushed)
- reins: done dev-platform (reins worktree ~/software/personal/reins-dev-platform, 43928c8 on master f886fbc (2 ahead of origin); set reins, ~fus :8131 + ~dux :8132; 35 Hoon tests offline and on ship, all lib mutants killed; harness 29, client 98, LiveE2eTest fullStack + taskLoop on fleet ships PASS; kit change eacf199; sys.kelvin 409 vs kernel 408 and a fresh-ship task-host race left for you; unpushed)
- furum: done dev-platform (furum worktree ~/software/groundwire/furum-dev-platform, 4790108 on origin/master 94cfa61; set furum, ~rup :8133 + ~hus :8134; ship 30 Gall + 112 nexus, offline 93 (fiber suite ship-only); api-matrix 112, xship 60, access 30, quiet gate, pay 25 (local FakeWallet mint) ALL OK; kit 3780153; access.py redirect fix 56df998; unpushed)
- grubbery: done dev-platform (grubbery worktree ~/software/groundwire/grubbery-dev-platform, ee1617a on nisfeb/grubbery dist/single-release eed73a6; set grubbery, ~mun :8135, grubbery from the worktree desk via build.sh GRUBBERY_SRC ed99e52; 423 of 426 offline and on ship, 3 pre-existing stale/failing tests; ship-sync dev loop; kit fix f5034e6; unpushed)
- trunk: pending
