# hoon-development

Development and testing toolkit for Urbit and Hoon projects. It manages sets of fake ships with fast snapshots and isolated clones, builds reproducible dev platforms, evaluates Hoon from bash, runs unit and mutation suites offline or on a ship, ships the `%unix` dojo text tools desk, and scaffolds new Gall desk repositories.

## Components

| Directory | Purpose | Docs |
|---|---|---|
| `fleet/` | Boot, snapshot, restore, compact, clone, and archive sets of fake ships | [fleet/README.md](fleet/README.md) |
| `platform/` | Build a reproducible dev set: a fresh fake ship with pinned `%grubbery` and `%unix` | [platform/README.md](platform/README.md) |
| `bridge/` | `u`: evaluate Hoon or inspect grubbery and Gall `dbug` state from bash | [bridge/README.md](bridge/README.md) |
| `kit/` | `hoon-test-kit`: fast on-ship Hoon suites over `conn.sock`, offline `vere eval` runner, and mutation testing | [kit/README.md](kit/README.md), [kit/PLAYBOOK.md](kit/PLAYBOOK.md) |
| `desk/` | The `%unix` desk (`lib/unix.hoon`, Unix-style text pipeline gates for dojo) | [desk/README.md](desk/README.md) |
| `projects/` | External test harnesses for repositories that carry no test tooling (such as `grubbery`) | [projects/grubbery/README.md](projects/grubbery/README.md) |
| `template/` | Project template filled in by `./new-project` | [template/README.md](template/README.md) |
| `docs/specs/` | Design specs for `fleet`, `bridge/u`, and `desk/` | [docs/specs/](docs/specs/) |

## Prerequisites

- Linux with `bash` 5+, `tmux`, `socat`, `zstd`, `tar`, `python3`, `rsync`, `perl`, `curl`, and `flock`
- A `vere` binary (tested with `vere` v4.6)
- `unshare` and `ip` (from `iproute2`) for network-isolated `fleet clone` instances
- GitHub CLI (`gh`) authenticated with GitHub if running `platform/build.sh` without `GRUBBERY_SRC`

## Quick Start

1. Copy the example fleet configuration files into place (they are gitignored so local paths and ships stay out of version control):

```sh
cp fleet/kernels.conf.example fleet/kernels.conf
cp fleet/sets.conf.example fleet/sets.conf
cp fleet/protected.example fleet/protected
cp fleet/retired.example fleet/retired
```

2. Edit `fleet/kernels.conf` to point `stock` at your `vere` binary, and add any live ship names or pier paths to `fleet/protected`.

3. Boot and snapshot a fake ship set (or build the full dev platform with `%grubbery` and `%unix`):

```sh
# Plain fake ship set from fleet/sets.conf
./fleet/fleet golden dev

# Or build the dev platform (grubbery + %unix) and snapshot it as golden
./platform/build.sh
```

4. Inspect the ship from bash and reset it to `golden` whenever needed:

```sh
./bridge/u dev 'our'
./bridge/u dev '(add 2 2)'
./fleet/fleet reset dev
./fleet/fleet down dev
```

Set `FLEET_WHO` in your shell or agent session so `fleet claim` and `fleet clone` record ownership.

## Scaffolding a New Project: `new-project`

```sh
./new-project <name> [--root ~/software/personal] [--dry-run] [--no-commit-set]
./new-project --cleanup <name> [--root ~/software/personal]
```

Creates `<root>/<name>` with a complete Gall desk and testing setup, non-interactively:

1. A git repository (`master` branch) holding a standalone Gall desk under `desk/`: an agent with versioned state, `dbug`, and a `%<name>-action [%bump n]` poke that increments a counter (read via scry `/x/count`), its `sur/`, a `lib/` with a pure arm, its mark, and the standard libs and marks the desk needs.
2. A fleet set `<name>` with a galaxy name never used on this machine (skipping names in `fleet/sets.conf` and its git history, `fleet/retired`, `fleet/protected`, and any pier, run file, or archive under `$FLEET_HOME` and `$NP_SOFTWARE` / `~/software`) and a free port above every existing set, built from the dev platform (7 to 25 minutes), with the desk installed, verified, saved as `fleet snap <name> compiled`, and stopped.
3. The test kit vendored into `scripts/hoon-test-kit/`, `hoon-test.conf`, `scripts/offline-tests.sh`, and suites for both the lib and the agent (using `test-agent`), executed offline and on the ship.
4. `TESTING.md` documenting reset, offline tests, ship tests, and `u <name>`.
5. The new project's initial commit. If `fleet/sets.conf` is tracked in git (and `--no-commit-set` is not passed), `new-project` also commits only its own line in `fleet/sets.conf` using a temporary index so unrelated edits are never swept in. When `fleet/sets.conf` is gitignored or untracked, the line is left uncommitted automatically.

Each `new-project` line in `fleet/sets.conf` ends with `# new-project root=<absolute path>`, and the project directory holds a gitignored `.new-project` marker (`set=`, `ship=`, `port=`, `proj=`, `tree=`, and `first=`). That pair lets `--cleanup` verify ownership before deleting anything.

`new-project` refuses an invalid name (`[a-z][a-z0-9-]*`), an existing `<root>/<name>`, an existing set or snapshot directory of that name, or (unless `--no-commit-set`) a `FLEET_CONF` outside any git repository. `--dry-run` prints all nine steps with the chosen ship and port without changing anything.

### Handling Failed Runs and `--cleanup`

If a run fails, `new-project` exits non-zero, leaves `fleet/sets.conf` uncommitted, and prints both the `--cleanup` command and manual cleanup commands so you can inspect piers and logs first.

`./new-project --cleanup <name>` reverses a project created by `new-project`. It stops the set, verifies every ship stopped, appends the ship name to `fleet/retired`, deletes piers, snapshots, run files, locks, and its own claim, removes the set's line from `fleet/sets.conf`, and deletes the project directory. It refuses and touches nothing if:

- The set line lacks `# new-project root=` or uses a `path=` pier.
- The recorded project directory is missing or `--root` disagrees with it.
- `.new-project` names a different set or path.
- The project contains work `new-project` did not create: uncommitted, untracked, or ignored files (other than `.new-project` and Python caches), extra branches, stashes, remotes, extra worktrees, commits past the recorded first commit, or (for a failed run) a tree differing from the initial scaffold.
- A ship appears in another set or in `fleet/protected`, the set is claimed by someone else, a ship remains running after `fleet down`, or nothing exists to clean up.

When a fake ship is deleted permanently, add its name to `fleet/retired`.

## Running the Test Suites

All four unit suites run in under two minutes with stubbed `vere` binaries and no live ships:

```sh
env -u TMUX ./fleet/unit.sh
./bridge/unit.sh
./platform/unit.sh
./new-project-unit.sh
```

`fleet/test.sh` runs an end-to-end lifecycle test on two real throwaway fake ships (quick mode from cache takes a few minutes; `--full` boots from a pill and refreshes the cache).

## Agent Documentation

- [AGENTS.md](AGENTS.md): repository overview, safety rules, and verification commands for coding agents working in or using this repository.
- [kit/skill/hoon-test-kit/SKILL.md](kit/skill/hoon-test-kit/SKILL.md): reusable agent skill for running, writing, and mutation-testing Hoon suites with `kit/`.

## License

[MIT](LICENSE)
