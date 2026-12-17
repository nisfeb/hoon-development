# fleet

Manage sets of fake Urbit ships, booted, snapshotted, restored, compacted, and cloned together. Design spec: [../docs/specs/2026-10-11-fleet-design.md](../docs/specs/2026-10-11-fleet-design.md).

## Setup

Copy the example config files in this directory (the live files are gitignored so machine-local paths and ships stay out of version control):

```sh
cp fleet/kernels.conf.example fleet/kernels.conf
cp fleet/sets.conf.example fleet/sets.conf
cp fleet/protected.example fleet/protected
cp fleet/retired.example fleet/retired
```

Edit `fleet/kernels.conf` to point at your `vere` binary, edit `fleet/sets.conf` to define your ship sets, and list any live ships or pier paths in `fleet/protected`. Ships run in tmux session `fleet`, one window per ship (`tmux attach -t fleet` reaches every dojo). Pier data, snapshots, clones, claims, locks, and archives live under `~/fleet` (`$FLEET_HOME`). Set `FLEET_WHO` in each shell or agent session so claims and clones record who owns them.

## Commands

```sh
fleet [--as WHO] [--force] [--fast] COMMAND
```

| Command | Behavior |
|---|---|
| `fleet ls` | Show every set (kernel, base port, disk use, ship state, claim) and every active clone |
| `fleet up <set>` | Start all ships in the set and wait until each answers HTTP `/~/host` |
| `fleet down <set>` | Stop all ships in the set with `SIGTERM` (prompts before stopping ships not started by `fleet`) |
| `fleet golden <set>` | Boot all ships in the set from the kernel's pill, link peers with `|hi`, chop and meld, snapshot as `golden`, and leave the set running |
| `fleet snap <set> [name]` | Stop the set, chop and meld (skipped with `--fast`), write `<name>.tar.zst` (default timestamp), and restart if it was running |
| `fleet snap ~<ship> [name]` | Stop one ship, chop and meld (skipped with `--fast`), copy its unpacked pier to `snaps/<set>/<name>.d/<ship>` for `clone`, and restart if it was running |
| `fleet clone <ship> <n> [snap]` | Spawn `n` network-isolated throwaway copies of a ship snapshot (or stopped pier), each on its own port in tmux session `fleet-<ship>-<k>`; prints `<id> <port>` per clone |
| `fleet drop <id...\|ship\|all>` | Stop and delete matching clones (restricted to the clone's `FLEET_WHO` owner unless `--force`) |
| `fleet reset <set> [name]` | Stop the set, swap in snapshot `<name>` (default `golden`), start the set, and roll back if startup fails |
| `fleet chop <set\|all>` | Stop, run `vere roll`, `vere chop`, and `vere meld`, and restart if it was running |
| `fleet claim <set> <who>` | Mark a set in use by `<who>` |
| `fleet release <set>` | Clear a set's claim |
| `fleet adopt <pier> <set>` | Snapshot an existing `path=` pier in place as `<set>`'s `golden` without compacting it |
| `fleet archive <pier>` | Compress and verify an unreferenced, stopped pier into `~/fleet/archive/`, then prompt before deleting the pier |

Global flags:

- `--as WHO`: set caller identity for claims and clone ownership (same as `FLEET_WHO`).
- `--force`: override another caller's claim, drop another owner's clones, or overwrite an existing golden during `adopt`.
- `--fast`: skip `chop` and `meld` during `snap` and compress set snapshots with `zstd -1`.

## Configuration Files

All config files are whitespace-separated with `#` comments and live in `$FLEET_CONF` (default `fleet/`). Ship names are written without `~`.

- `kernels.conf`: `<name> <vere-path> <pill-or--> <loom-bits>`. A pill of `-` lets `vere` fetch its default pill. `loom` 32 means 4 GiB.
- `sets.conf`: `<set> <kernel> <base-port> <ship1> [ship2 ...] [path=<ship>:<pier> ...]`. Ship `i` (from 0) gets HTTP port `base-port + i`. Without `path=`, a pier lives at `$FLEET_HOME/piers/<ship>`.
- `protected`: live ship names (without `~`) or pier paths that `fleet adopt`, `fleet archive`, and `new-project --cleanup` refuse to touch.
- `retired`: retired fake ship names skipped by `new-project` so a rebuilt ship never reuses an old identity.

## Environment Variables

| Variable | Default | Purpose |
|---|---|---|
| `FLEET_HOME` | `~/fleet` | Root directory for piers, snapshots, clones, claims, locks, run files, and archives |
| `FLEET_CONF` | `<repo>/fleet` | Directory holding `kernels.conf`, `sets.conf`, `protected`, and `retired` |
| `FLEET_SESSION` | `fleet` | tmux session name for set ships |
| `FLEET_WHO` | empty | Caller identity for `claim`, `clone`, and `drop` |
| `FLEET_STOP_WAIT` | `60` | Seconds to wait after `SIGTERM` before failing (never sends `SIGKILL`) |
| `FLEET_READY_WAIT` | `600` | Seconds to wait for a ship to answer HTTP `/~/host` |
| `FLEET_MIN_FREE_GB` | `10` | Minimum free disk space required by `golden`, `snap`, `clone`, `adopt`, and `archive` |
| `FLEET_KHAN_WAIT` | `300` | `socat` idle timeout in seconds for `conn.sock` khan calls |
| `FLEET_CLONE_PORT` | `8200` | Starting HTTP port allocated to `fleet clone` instances |

## The Dev Platform

`../platform/build.sh` builds set `dev` (`~pex`, port 8100, kernel `stock`): a fresh ship with `%grubbery` (pinned in `../platform/grubbery.ref`) and the `%unix` desk, saved as its `golden` snapshot. Start new work from it with `fleet reset dev`, and use `../bridge/u dev ...` to inspect it.

## Snapshot After Expensive Setup

Booting is not the only slow step. Installing and compiling a desk takes minutes, and every test that starts from a fresh boot pays that cost again. Pay it once and snapshot the result:

```sh
fleet reset myapp                    # start from the set's golden
# install and compile the desk (dojo: |commit, |install; or your project's script)
fleet snap myapp compiled            # keep the compiled state
fleet reset myapp compiled           # every later test starts here, in seconds
```

For throwaway test points, `fleet --fast snap myapp before-test` skips `chop` and `meld` and compresses with `zstd -1`. On `~pex` that took 7 s and came out about 10% larger than a compacted snapshot. Keep goldens compacted.

Name snapshots after what they hold (`compiled`, `seeded`, `pre-migration`) and refresh them whenever the desk changes enough that tests should not start from the old build. `fleet ls` lists each set, and snapshots live in `~/fleet/snaps/<set>/`.

## Clones: Many Throwaway Copies of One Ship

For parallel test lanes, deploy once, snapshot the ship, and clone it:

```sh
fleet --fast snap ~mec rel-77   # stop ~mec, copy its pier unpacked, start it again
fleet clone mec 4 rel-77        # prints "mec-1 8200" and so on, one line per clone
fleet drop mec-2                # stop and delete one; or fleet drop mec, fleet drop all
```

`snap ~SHIP NAME` (or a bare ship name that is not also a set name) copies one pier to `~/fleet/snaps/<set>/NAME.d/<ship>`. Without `--fast`, it chops and melds first. `clone SHIP N SNAP` copies that unpacked pier, or unpacks the ship from set snapshot `SNAP` once and caches it in the same `.d` directory. Without `SNAP`, it copies the ship's own pier, which must be stopped.

Each clone is created with `cp -a --reflink=auto` (a full copy on ext4) at `~/fleet/clones/<ship>-<k>/<ship>`, with its own HTTP port (starting at `FLEET_CLONE_PORT`, default 8200) and ames port (HTTP + 30000), inside its own tmux session `fleet-<ship>-<k>`. Clones keep the source ship's `+code`, so one cookie works for all of them. `fleet ls` lists active clones with their owner (`FLEET_WHO`), and only the owner (or `--force`) can drop one. Four clones of a 1.1 GB pier took 4 s to copy and answered HTTP 3 s later.

Clones run in their own network namespace (`unshare -rn`). A fake ship sends ames packets to `127.0.0.1:31337+galaxy`, so a clone on the host loopback would reach live fake ships its source was linked to under the same identity. Inside its namespace a clone reaches nothing, not even other clones. HTTP is bridged out through a unix socket in the clone directory by `socat` in the clone tmux session's `http` window. `conn.sock` works as usual, so `khan`, `kit/hoon-test.sh`, and `kit/ship-cookie.sh` reach a clone by its pier path (`~/fleet/clones/<ship>-<k>/<ship>`). `../bridge/u` targets named sets from `sets.conf` rather than clone pier paths. Two-ship suites need a linked pair per lane, which `clone` does not support yet.

## Readiness

`up`, `reset`, and `golden` wait for each ship by querying eyre at `/~/host` over HTTP. Earlier versions sent a khan thread over `conn.sock` through `socat -T 20`. On a busy ship that thread took longer, `socat` hung up, and `vere` 4.6's king segfaulted (`newt: write failed broken pipe`, then a fault in `u3_king_commence` at `king.c:1093`); the wait then ran out its 600 s on a dead ship. Now readiness fails as soon as the king exits, and `khan` waits up to `FLEET_KHAN_WAIT` (default 300 s) before closing. Ships run at normal priority rather than under `nice`.

## Checks

Run `./unit.sh` (fast stubbed checks, no ships; use `env -u TMUX ./unit.sh` inside tmux) and `./test.sh` (two real throwaway fake ships: a few minutes from a cached golden, or 7 to 15 minutes with `--full` to boot from a pill and refresh the cache).
