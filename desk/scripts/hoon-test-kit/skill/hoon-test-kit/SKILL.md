---
name: hoon-test-kit
description: Use when running, writing, auditing or measuring the coverage of a Hoon app's unit tests (-test suites, tests/lib/*.hoon), running offline vere eval suites, setting up a test desk on a fake ship, or mutation-testing Hoon libs to find what tests miss.
---

# hoon-test-kit

The kit runs a Hoon app's unit suites offline via `vere eval` (`offline-test.py`) and on a running fake ship over `conn.sock` through a dedicated test desk (`hoon-test.sh`), and checks test strength with mutation testing (`hoon-mutate.py`). Its home is `kit/` in `nisfeb/hoon-development`. An app using it carries a vendored copy at `scripts/hoon-test-kit/` and a `hoon-test.conf` at its root.

**Before the first run on an app, read `PLAYBOOK.md`.** It covers the rollout order, survivor triage rules, crash-loop checks, and known traps. This file is the short version.

## Find Out Where the App Stands

1. Check for `hoon-test.conf` at the repo root. If it is missing, follow "Installing it in an app" in `kit/README.md`, starting from `hoon-test.conf.example`.
2. Identify the target fake ship (or fleet set). Never assume a port or tmux pane; check `fleet ls` or `ss -ltn`. Never use a live ship (keep live ships listed in `fleet/protected`).
3. Check the test desk. If `<pier>/<DESK>/` does not exist, run `|new-desk %<DESK>` and `|mount %<DESK>` in that ship's dojo, then run `scripts/hoon-test-kit/hoon-test.sh <pier> setup`.

## Run

```sh
# Fast inner loop (no ship, pure libs and in-process test-agent suites)
python3 scripts/hoon-test-kit/offline-test.py tests/lib/<suite>.hoon [arm ...]

# Ship verdict (sync, commit, run every test- arm over conn.sock)
scripts/hoon-test-kit/hoon-test.sh <pier>              # all suites; exit 0 = pass
scripts/hoon-test-kit/hoon-test.sh <pier> <suite>      # one test file, no .hoon

# Mutation testing
scripts/hoon-test-kit/hoon-mutate.py <pier> --list     # always size a run first
scripts/hoon-test-kit/hoon-mutate.py <pier>            # boundary,conjunct (cheap pass)
scripts/hoon-test-kit/hoon-mutate.py <pier> --ops branch,equal,flag
scripts/hoon-test-kit/hoon-mutate.py <pier> --only <arm>,<arm>   # recheck fixed arms
scripts/hoon-test-kit/hoon-mutate.py <pier> --since <rev>        # arms touched by a diff
```

Each test prints `OK`, `FAILED` (with expected and actual), or `CRASHED` (with its trace) on stdout. `hoon-test.sh` exit codes: **0** all passed, **1** a test failed or crashed, **2** nothing ran or a suite was missing from the report, **3** a lib failed to build (compiler message is only on the ship's terminal), **4** the ship did not answer. **Exit 4 is never a test verdict.** Stop and report it.

For a **grubbery** app (libs importing with `/<` or `/&`), set `DIALECT=grubbery`, `CODE`, and `PRELUDE` (and `SHIP_FILES` for grubbery runtime libs) in `hoon-test.conf`. See `README.md`, "A grubbery app".

For **nexus code** (see `PLAYBOOK.md`, "Testing nexus code"), move pure arms into a lib behind one-line aliases, drive routes on a dev ship with a route script (logging in with `ship-cookie.sh`, never the dojo), and drive fibers in unit tests with `hoon/fiber-test.hoon` through the nexus's `+on-file`.

**Before releasing a grubbery app** with changes to start-up, crash handling, or stored-state reads, follow `PLAYBOOK.md`'s "Never ship a crash loop": test the upgrade on a ship holding old/malformed data (rule 7) and test with a refusing weir (rule 8). A spinning ship is interrupted only by `^C` in its dojo.

## Rules

- **Use `offline-test.py` for fast iteration, and `hoon-test.sh` for the verdict.** Offline runs skip clay, scries, and running agents, and use `vere eval`'s bundled zuse.
- **Size before mutating.** Each mutant takes roughly 10 s and one commit, and commits consume loom. For runs over ~50 mutants, report the count and estimated time first, and prefer a dedicated test ship.
- **Treat a crash as stop-and-report on shared ships.** Never restart a ship you do not own. If results suddenly return in 0 s, the ship is down regardless of the verdicts. Believe the runner when it says the ship stopped answering; a `vere` process still in `ps` is not a healthy ship.
- **Mutate new code while it is new.** Run `--since <rev>` right after a change to catch missing boundary and guard tests immediately.
- **After a crash, settle the desk** with `NOSYNC=1 scripts/hoon-test-kit/hoon-test.sh <pier>`. A clean mount is not a clean Clay desk.
- **Check the no-build rate per operator** before trusting survivors. A high rate means the site regex matched invalid syntax and that operator did not really run.
- **Re-trace every survivor before writing a test for it.** Many are equivalent (fast paths, comparators behind an equality guard, running maxima, cost-only bounds, `$~` defaults on molds never bunted). See `PLAYBOOK.md`.
- **For real gaps**, add the assertion to the test owning that rule, test caps as a pair (cap accepted, cap + 1 refused), and prove the fix by rerunning `--only <arm>` until the mutant is killed.
- **Keep docs current.** Record new method traps or techniques in `kit/PLAYBOOK.md` and re-vendor; record per-app findings in the app's own docs.
