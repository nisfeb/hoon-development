# Rollout report: reins

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/reins-dev-platform`, unpushed, no upstream. The
main checkout `~/software/personal/reins` was not touched (still
`master` at f886fbc, clean); only `git fetch origin` ran there, and it
brought nothing new. Nothing was pushed, merged or deployed. The old
~zod and ~tyr (and `deploy.sh`, which is hardcoded to them) were not
touched; no other set was touched.

## Standing rules followed

From `/project/reins/impl-status` and `/feedback/*`: origin is
sneagan's self-hosted ssh remote, never pushed; nisfeb
<business@nisfeb.com> (already the repo-local identity); Doom types, no
scope, lines <= 72, no AI attribution (checked by script on every
commit); the old notes' ~zod/~tyr left alone. The `claude-code` driver
was never run (it spends real tokens through the Agent SDK); only the
`echo` driver was used. Each ship's `+code` went from conn.sock into the
test's environment and was never printed. No secrets were looked for.

## Base

`git status` gives `master` as current: f886fbc ("task completion
contract"), 2 commits **ahead** of `origin/master` (8c2687a), which is
its ancestor. So `dev-platform` is based on local master f886fbc, which
contains everything origin has plus the two newest commits. The repo's
own commits use `feat(reins):` scopes; the new commits follow the
rollout rule (no scope).

## What reins is

A plain Gall desk `%reins` (self-contained: carries its own
default-agent, dbug, skeleton, test-agent and marks), a TypeScript
harness daemon (lick socket to AI drivers), and a Kotlin Compose client.
Hoon suites: `desk/tests/lib/reins.hoon` (pure codecs) and
`desk/tests/app/reins.hoon` (the agent's door via `lib/test-agent`).
Live gate: the client's `LiveE2eTest` (REINS_E2E=1), built around ~zod
controlling ~tyr.

## Shared kit change

hoon-development eacf199 (by itself, with the kit README), keeping old
behaviour:
- `offline-test.py` builds a `/=  face  /app/x` import from a `FILES`
  entry placed at `app/x.hoon`, and reads every file as ford's pile does
  (a sequence of expressions under `=~ ... . ==`; `=~` needs two or more,
  hence the closing `.`), so an agent suite runs offline.
- A `/+` no longer takes a `FILES` entry placed under `sur/`, `app/`,
  `mar/`, `ted/` or `gen/` (reins has sur, app and lib files all named
  `reins`; `/+ reins` was getting the sur file).
- `hoon-test.sh` spares a `FILES` entry placed in `tests/lib/` from the
  `TESTS` rsync `--delete` (otherwise every run re-added it and
  recommitted) and counts it in the every-suite-ran check.
Rechecked: dev desk offline unix 38, unix-prop 24, quiz 5;
`platform/unit.sh` 24; `bridge/unit.sh` 98; ecash's 6 suites (120),
calendar ics/rules/rrule, mud character/defaults and orrery generator
offline, all unchanged.

## Fleet set

| | |
|---|---|
| set | `reins` (`reins  stock  8131  fus dux`, hoon-development c313d82) |
| ships | `~fus` (controller, 8131), `~dux` (echo harness host, 8132), piers `~/fleet/piers/<ship>` |
| snapshots | `bare` (449M), `golden` (grubbery eed73a6 + `%unix` on both, 838M), `compiled` (`%reins` on both, `%reins-test` set up and synced on ~fus, 840M) |
| state | stopped (`fleet down reins`) at the end, after a reset to `compiled` |

Two ships because the core cross-ship path (client to controller, Ames
to the host, lick to the harness) is the client's main live test.
`fus` and `dux` were checked against the given list, lattice memory,
`~/software`, `~/fleet/piers`, processes and tmux; 8131-8132 were free.
Build: `PLATFORM_SET=reins platform/build.sh`, about 25 minutes, exit
0; vere 4.6 crashed once per ship after grubbery's first compile (the
known segfault) and build.sh restarted each.

## Installing reins

New `scripts/fleet-deploy.sh <pier> [--test-desk]`: `|new-desk` and
`|mount` when missing, copies `desk/` as `deploy.sh` does, `|commit`
(landed when `%cz` moves), `|install our %reins` when `%gu` says it is
not running, waits for the lick socket. From golden: 9 s per ship.
Two findings on the way:
- `desk/sys.kelvin` is `[%zuse 409]`; the fleet kernel (and ~zod) is
  408. The script adds the ship's kelvin line to the copy on the ship;
  the repo file is unchanged (yours to fix, below).
- My first `running` check scried `/gu/reins` without the trailing `$`;
  a %gu miss in that form crashed spider on ~fus (own set only, before
  the agent was installed). It now uses `/gu/reins/$` as `u` does,
  which answers `%.n` for a missing agent (checked).

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | 35 passed, 2 suites (lib 23, agent 12), ~10 s |
| offline mutant check | `?=(%down harness)` to `%up` in the tick's due filter: agent suite fails |
| ship (`hoon-test.sh ~/fleet/piers/fus`) | 35 passed, ~4 s |
| `hoon-mutate.py` default ops on lib/reins.hoon | first run 15 survivors (missing-field guards), now all killed |
| `hoon-mutate.py --ops branch,equal,flag` | first run 1 survivor (allow/deny swap in `en-harness-req`), now killed |
| harness `npm test` / `npm run typecheck` | 29 passed / clean (no ship; fake lick socket) |
| `node --test tools/jamcue.test.mjs` | 6 passed |
| client `./gradlew :composeApp:desktopTest` (xvfb) | 98 passed (live e2e gated off) |
| `scripts/fleet-e2e.sh` (new): `LiveE2eTest.fullStackEchoSession` | PASS: login ~fus, echo session on ~dux over Ames, permission allowed, session killed |
| `scripts/fleet-e2e.sh`: `LiveE2eTest.taskLoopEcho` | PASS on ~dux (behn loop prompts, echo returns the token, task done) |

Fixes on the way:
- `desk/lib/test-agent.hoon` `+do-leave` called
  `(~(del by sup) duct [ship path])`: zuse 410 (vere eval) accepted it
  and deleted nothing; zuse 408 refuses to build the lib, so the agent
  suite could not run on any current ship. Now `(~(del by sup) duct)`.
  This file is in `desk/` (unused at runtime).
- New arms in `desk/tests/lib/reins.hoon` kill the 16 survivors.
- `LiveE2eTest` takes `REINS_CONTROLLER` / `REINS_HOST` (defaults
  ~zod/~tyr, unchanged).

Finding: `taskLoopEcho` fails on a ship that never had a task host:
the add times out at step 3 (`/x/tasks` empty, host set). It passes
once a host is already set, as on the old ~tyr. Most likely the
client's `setTaskHost` and `addTask` pokes are launched concurrently
and the add can land first and be refused ("no task-host set").
`fleet-e2e.sh` presets the host (commented); the race itself is not
fixed.

Not run: the `claude-code` driver (real tokens), the Android build,
the manual two-ship task mirror.

## Commits

reins, branch `dev-platform` (on master f886fbc):

- 81b3049 bump: vendor hoon-test-kit, with offline-test.py
- 4a1e877 fix: test-agent's do-leave deletes the subscription by its duct
- ac1a414 test: run both Hoon suites offline through vere eval
- f4afb23 feat: fleet-deploy.sh installs %reins on a fake fleet ship
- 3ec2f5d test: fleet-e2e.sh runs the live client e2e on the fleet set
- 802ea4a docs: TESTING.md for the reins fleet set
- 1985f31 test: kill the decoder and verdict mutants that survived
- 43928c8 docs: TESTING.md notes the preset task host and mutant run

hoon-development, branch `rollout-tooling`:

- c313d82 feat: add fleet set reins (~fus, ~dux, ports 8131-8132)
- eacf199 feat: kit runs an agent suite offline and beside a lib suite
- the state line and this report (docs commit)

## For sneagan

- Review `dev-platform` and merge it locally when you want it; the
  remote is your own ssh box. It touches `desk/lib/test-agent.hoon`
  (the do-leave fix) and the test files; the agent itself is unchanged.
- `desk/sys.kelvin` says 409 while ~zod and the fleet are on 408:
  adding `[%zuse 408]` is the real fix for any current ship (the deploy
  script works around it on fleet ships only).
- The fresh-ship task-host race in `taskLoopEcho` (or in the client's
  poke ordering): your call whether the client should await
  `setTaskHost` before `addTask`.
- Local master is 2 commits ahead of origin/master (unpushed, as found).
- The set holds 2.2G of snapshots; client/build in the worktree adds
  build output (gitignored).
