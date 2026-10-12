# Rollout loop

Run with:

```
/loop Follow ~/software/personal/hoon-development/rollout/LOOP.md
```

Roll out the hoon-development dev and test system to this machine's Urbit projects, one step per iteration. This file and the project list may be edited between iterations: re-read both every iteration.

## Files

- Tooling: github.com/nisfeb/hoon-development at `~/software/personal/hoon-development`. Clone it there if missing. Read its READMEs and `docs/specs` once.
- Project list: `rollout/projects/<hostname>.md` (`hostname` output). If it does not exist, copy `rollout/projects/TEMPLATE.md` to it, stop the loop, and ask me to fill it in.
- State: `rollout/state/<hostname>.md`, one line per item: `pending`, `done <branch or commit>`, or `blocked <exact reason>`. Mirror it to lattice `/project/hoon-development/rollout/<hostname>`. Read it first every iteration and never redo a `done` item.

## Order

1. **Tooling queue first**, one item per iteration, on a branch of hoon-development (merge to main only after its tests pass and I say so):
   1. `fleet/test.sh` quick mode: reset a saved golden for the test set instead of booting from the pill; keep `--full` for boot-path changes.
   2. Named snapshots after expensive setup (for example `fleet snap <set> compiled`), with docs.
   3. A fast snapshot option for test sets: skip chop and meld, zstd level 1.
   4. Merge `nisfeb/hoon-test-kit` into the repo as `kit/` with `git subtree`, keeping history. Fold in any `hoon-test-kit-nexus` variant on this machine after a diff. Generalize `desk/scripts/offline-test.py` into the kit as an offline `vere eval` runner that takes `test.hoon` from the dev platform's `%base`. Commit the kit's pending PLAYBOOK note. Ask me before archiving the GitHub repo.
   5. If platform set `dev` has no golden, build it with `platform/build.sh`.
2. **Then each project** in the list, in order, one per iteration.

## Per project

1. `memory_recall` the project; read its status entry and standing rules, and obey them over these steps.
2. Clone it if the path is missing. Never switch branches in the project's own checkout: other sessions may be working in it. Make a worktree instead: `git -C <path> worktree add <path>-dev-platform -b dev-platform`, and do all of this project's work there. Set the repo-local identity to nisfeb <business@nisfeb.com> if it is not already, and check `git remote -v` uses an identity that is not Sneagan.
3. Give it its own fleet set: add a line to `fleet/sets.conf` with ship names never used before on this machine and free ports, build it from the platform (`PLATFORM_SET=<set> platform/build.sh`), install the project's desk, and save `fleet snap <set> compiled`.
4. Vendor the kit from `hoon-development/kit` into the project (`scripts/hoon-test-kit`), point `hoon-test.conf` at the new set, and get the project's existing Hoon suites running on it. Add offline suites for its pure libs.
5. Write `TESTING.md` in the project: how to reset its set, run offline tests, run ship tests, and inspect it with `u <set>`.
6. Run everything. Commit in small commits that pass the Doom commit lint, with no AI trailers. Do not push or open PRs; record the branch in the state file for me.
7. Stop its set (`fleet down <set>`) so finished projects do not keep ships running; `fleet reset <set> compiled` brings it back in seconds. Mark it `done` or `blocked`, and save one lattice entry describing the project's new test setup.

## Rules

- Never touch ~ricsul-bilwyt or the moon (`fleet/protected`).
- Never stop, reset or delete a ship that is not in a set this loop created, without asking me.
- Never SIGKILL a vere process.
- Probe only on this loop's own sets: a raw `.^` miss crashes spider on the ship.
- Post a progress line before any step over 30 seconds and at least every 5 minutes.
- If a step needs my decision or a secret, mark it `blocked` with what is needed, and move on.
- When everything is `done` or `blocked`, print a summary table (item, result, branch, what I need to do) and stop the loop.
