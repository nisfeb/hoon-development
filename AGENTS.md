# Agent Guide

This repository provides Urbit development and testing tooling: fake-ship lifecycle management (`fleet/`), a reproducible dev platform builder (`platform/`), a bash-to-dojo bridge (`bridge/`), a Hoon unit and mutation test kit (`kit/`), the `%unix` dojo text tools desk (`desk/`), external test runners (`projects/`), and a new-project scaffolder (`new-project` and `template/`).

## Repository Layout

| Path | Responsibility | Verification |
|---|---|---|
| `fleet/` | Boot, snapshot, restore, compact, clone, and archive sets of fake ships | `env -u TMUX ./fleet/unit.sh` (fast, stubbed); `./fleet/test.sh` (real fake ships) |
| `platform/` | Build a reproducible dev set with pinned `%grubbery` and `%unix` | `./platform/unit.sh` |
| `bridge/` | `u` CLI to evaluate Hoon and inspect grubbery or Gall `dbug` state | `./bridge/unit.sh` |
| `kit/` | On-ship (`hoon-test.sh`), offline (`offline-test.py`), and mutation (`hoon-mutate.py`) Hoon test runner | See `kit/README.md`, `kit/PLAYBOOK.md`, and `kit/skill/hoon-test-kit/SKILL.md` |
| `desk/` | `%unix` desk (`lib/unix.hoon`, `lib/unix-fuzz.hoon`, tests, `make-desk.sh`) | `cd desk && python3 scripts/hoon-test-kit/offline-test.py tests/lib/unix.hoon` |
| `projects/` | External test harnesses for repos that carry no test tooling (such as `projects/grubbery/`) | See `projects/grubbery/README.md` |
| `template/` and `new-project` | Scaffold a standalone Gall desk repo with its own fleet set and tests | `./new-project-unit.sh` |
| `docs/specs/` | Architecture and design specifications for `fleet`, `bridge/u`, and `desk/` | Keep aligned with code changes |

## Local Configuration

Machine-local fleet configs are gitignored. Copy the tracked `fleet/*.example` templates to `fleet/kernels.conf`, `fleet/sets.conf`, `fleet/protected`, and `fleet/retired` before running `fleet` or `bridge/u`. Override the config directory with `FLEET_CONF` and the data directory with `FLEET_HOME` (default `~/fleet`).

## Safety Rules

- Never touch live ships. List live ship names and pier paths in `fleet/protected`. `fleet adopt`, `fleet archive`, and `new-project --cleanup` refuse protected ships.
- Never `SIGKILL` a `vere` process. `fleet` stops ships with `SIGTERM` and waits up to `FLEET_STOP_WAIT` seconds because a hard kill can corrupt the loom checkpoint.
- Set `FLEET_WHO` in your session environment before claiming sets (`fleet claim`) or spawning clones (`fleet clone`). Never pass `--force` to override another session's claim without confirming first.
- Never interrupt or time out a `conn.sock` khan call abruptly on vere 4.6. Hanging up before the reply can segfault `vere` (`u3_king_commence` after `newt: write failed broken pipe`). `fleet` uses HTTP `/~/host` for readiness probes and waits `FLEET_KHAN_WAIT` (default 300 s) on khan calls.
- Guard scries in `bridge/u`. On vere 4.6, a `.^` scry miss does not return cleanly: spider cancels the thread and kills every other running thread on the ship. Prefer `u <set> tree`, `kids`, `file`, and `state` (which pre-check existence), or check paths with `%cu` or `%gu` before scrying in raw expressions.
- Keep `U_MAX_BYTES` bounded (default 65536). Rendering an unbounded noun with `sell` can stall a ship for minutes.
- Never reuse a deleted fake ship's name. Add retired ship names to `fleet/retired` so `new-project` skips them and peers do not drop ames pokes from a rebuilt ship under an old identity.

## Using the Hoon Test Kit

For tasks involving writing, running, or mutation-testing Hoon suites in any project using this kit, read `kit/skill/hoon-test-kit/SKILL.md` and `kit/PLAYBOOK.md` first.

`desk/scripts/hoon-test-kit/` is a vendored copy of `kit/` so `desk/` remains self-contained. Whenever you change files in `kit/`, re-sync `desk/scripts/hoon-test-kit/` with:

```sh
rsync -a --delete --exclude .git kit/ desk/scripts/hoon-test-kit/
```

## Coding and Testing Conventions

- Shell scripts use `#!/usr/bin/env bash` with `set -euo pipefail`. Keep core tools (`fleet/fleet`, `bridge/u`, `platform/build.sh`, `new-project`) sourceable for unit testing by guarding execution with `if [[ ${BASH_SOURCE[0]} == "$0" ]]; then ...; fi`.
- Python helpers use the standard library only and are invoked with `python3 -I` where appropriate to isolate from user site-packages.
- Do not use GNU-only `tar -I` flags. Pipe through `zstd -dcq` or `gzip -dc` so scripts work with both GNU tar and bsdtar.
- Run all four unit suites before finishing any change to the tooling:

```sh
env -u TMUX ./fleet/unit.sh
./bridge/unit.sh
./platform/unit.sh
./new-project-unit.sh
```

- When changing `fleet`'s boot, link, or reset path, also run `./fleet/test.sh --full` (boots real fake ships from a pill; takes several minutes).
- Keep documentation accurate and in sync with script flags, defaults, and behavior.
