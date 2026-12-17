# fleet: Fake-Ship Management

## Goal

Run fewer, smaller fake ships that reset in seconds so many Urbit apps can be tested on one machine without filling the disk or keeping idle ships around.

`fleet` is the core ship lifecycle tool in `hoon-development`. The `%unix` desk (`desk/`), the `u` shell bridge (`bridge/`), and the dev platform builder (`platform/`) build on top of it.

## Model

A **set** is one or more fake ships that test together (for example a single-ship app set or a linked two-ship pair). Sets are the unit of lifecycle operations.

A pier cannot be renamed under a new ship identity because the ship's name and keys live in its event log. Restoring a snapshot of one ship while its peers retain newer state breaks ames. So a set is snapshotted and restored as a whole, and two live instances of the same set do not share the host loopback. Different sets use different ship names and run side by side.

A **kernel** is a named combination of `vere` binary, pill (`-` for the default pill), and loom size. Each set declares its kernel. Stock Urbit, grubbery, or custom kernels are each configured as named kernels.

A **golden** is a set's snapshot taken right after boot and linking (or after installing a dev platform with `platform/build.sh`). Additional named snapshots (such as `compiled` or `seeded`) work the same way.

A **clone** is a throwaway copy of a single ship created with `fleet clone` inside its own Linux network namespace (`unshare -rn`), so parallel test lanes can run identical copies without colliding on loopback ames ports or talking to live peers.

## Layout

```
hoon-development/
  fleet/fleet                  the script (bash, sourceable for tests)
  fleet/kernels.conf.example   example kernel definitions (copy to kernels.conf)
  fleet/sets.conf.example      example set definitions (copy to sets.conf)
  fleet/protected.example      example protected ship/path list (copy to protected)
  fleet/retired.example        example retired fake ship names (copy to retired)
  fleet/unit.sh                fast unit tests against t/vere-stub
  fleet/test.sh                end-to-end check on real throwaway fake ships
  desk/                        %unix desk
  bridge/                      u shell bridge
```

Machine-local config files (`kernels.conf`, `sets.conf`, `protected`, `retired`) are gitignored. Runtime data lives outside the repo under `$FLEET_HOME` (default `~/fleet`), never in `/tmp`:

```
~/fleet/piers/<ship>/               piers fleet created
~/fleet/piers/.trash/               piers moved aside during a reset
~/fleet/snaps/<set>/<name>.tar.zst  compressed set snapshots
~/fleet/snaps/<set>/<name>.d/<ship> unpacked ship snapshots for clone
~/fleet/clones/<ship>-<k>/<ship>/   throwaway network-isolated clones
~/fleet/archive/<path>.tar.zst      archived piers
~/fleet/claims/<set>                who is using a set
~/fleet/locks/<set>                 flock files
~/fleet/run/<ship>.pid              pidfiles and maintenance logs
```

## Config

`kernels.conf`, whitespace-separated with `#` comments:

```
# name     vere                                pill  loom
stock      ~/software/vere-v4.6-linux-x86_64   -     32
```

`loom` is the `--loom` bit count. `32` means 4 GiB, avoiding the loom-full bails seen on the 2 GiB default.

`sets.conf`:

```
# set      kernel  port  ships          [path=<ship>:<pier> ...]
dev        stock   8100  pex
pair       stock   8110  bus wes
legacy     stock   8081  zod            path=zod:~/piers/zod
```

Ship `i` of a set (counting from 0) gets HTTP port `port + i`. A `path=` entry points a ship at an adopted pier in place. Without one, the pier lives at `$FLEET_HOME/piers/<ship>`.

## Commands

| Command | Behavior |
|---|---|
| `fleet ls` | One line per set (kernel, port, disk use, ship state, claim) plus active clones |
| `fleet up <set>` | Start every ship in tmux session `fleet`, one window per ship, then wait until each answers HTTP `/~/host` |
| `fleet down <set>` | Stop every ship with `SIGTERM` |
| `fleet golden <set>` | Boot from the kernel's pill, link peers, chop and meld, snapshot as `golden`, leave running |
| `fleet snap <set> [name]` | Stop, chop and meld (skipped with `--fast`), snapshot as `<name>.tar.zst`, restart if it was running |
| `fleet snap ~<ship> [name]` | Stop one ship, chop and meld (skipped with `--fast`), copy unpacked pier for `clone`, restart if it was running |
| `fleet clone <ship> <n> [snap]` | Spawn `n` network-isolated clones on unique ports in tmux sessions `fleet-<ship>-<k>` |
| `fleet drop <id...\|ship\|all>` | Stop and remove clones owned by `$FLEET_WHO` (or any clone with `--force`) |
| `fleet reset <set> [name]` | Restore a snapshot (default `golden`) and start the set, rolling back on failure |
| `fleet chop <set\|all>` | Stop, roll, chop and meld, restart if it was running |
| `fleet claim <set> <who>` / `fleet release <set>` | Mark a set in use, or clear the mark |
| `fleet adopt <pier> <set>` | Snapshot an existing `path=` pier in place as `golden` without compaction |
| `fleet archive <pier>` | Tar and verify a stopped, unreferenced pier, then delete it after a `y/N` prompt |

## Mechanics

**Booting.** `vere -F <ship> -c <ship> [-B <pill>] --http-port <p> --loom <n>`, run in its tmux window at normal priority.

**Readiness.** A ship is ready when `<pier>/.urb/conn.sock` exists and HTTP `GET http://127.0.0.1:<port>/~/host` returns `~<ship>`. Readiness fails fast if the king process exits. Earlier versions polled readiness with a short-timeout khan thread over `conn.sock`, which could trigger a `vere` 4.6 segfault (`u3_king_commence` after `newt: write failed broken pipe`) when a busy ship did not reply before `socat` closed. `khan` now waits up to `FLEET_KHAN_WAIT` (default 300 s).

**Linking.** In a multi-ship set, each ship runs a khan thread that sends `|hi` to every other member. The set counts as linked when every peer reports `%known` via `/ax//peers`.

**Finding a ship.** A ship's king is a process whose argv0 matches `vere*` or `urbit*`, or resolves to a `vere` listed in `kernels.conf`, that is not the `work` serf or a maintenance subcommand (`roll`, `chop`, `meld`, `melt`, `pack`, `prep`, `play`), and one of whose arguments resolves to the pier. tmux targets use exact session names (`=fleet`).

**Stopping.** `SIGTERM` to the `vere` king process, waiting up to `FLEET_STOP_WAIT` (default 60 s). `fleet` never sends `SIGKILL`, since a hard kill can corrupt the loom checkpoint. A ship that does not exit is reported and left running, and the command fails.

**Compacting.** With the ship stopped: `vere roll`, `vere chop`, `vere meld`. Because `roll` creates a new snapshot-sized epoch and `chop` keeps the newest two epochs, rolling an idle pier grows disk usage. Therefore only `fleet chop` rolls; `snap` and `golden` run `chop` and `meld` only (or skip both with `--fast`), and `adopt` does not compact at all.

**Snapshotting.** With every ship stopped, `tar` archives the piers piped through `zstd` (level 3, or level 1 with `--fast`), written to a `.part` file and renamed into place only after `zstd -qt` passes.

**Resetting.** Stop the set, move existing piers to `piers/.trash/`, extract the snapshot, and start the set. Delete the trash only after every ship answers. If extraction or startup fails, stop whatever started, restore the trashed piers, and report the failure.

**Cloning.** `fleet clone` copies an unpacked ship snapshot (or stopped pier) with `cp -a --reflink=auto`, launches each copy inside `unshare -rn` with loopback enabled, and bridges HTTP out through a unix socket in the clone directory via `socat` to a free host port starting at `FLEET_CLONE_PORT` (default 8200).

## Guards

- Every mutating set command takes a non-blocking `flock` on `locks/<set>` and fails immediately on contention.
- `down`, `reset`, `chop`, `snap`, and `adopt` refuse on a set claimed by someone other than `$FLEET_WHO` / `--as <who>` unless `--force` is passed. `drop` applies the same ownership check to clones.
- `fleet` never stops a ship it did not start (no matching pidfile) without a `y/N` prompt naming the ship and pier.
- `golden`, `snap`, `clone`, `adopt`, and `archive` refuse when `$FLEET_HOME` has less than `FLEET_MIN_FREE_GB` (default 10 GB) free.
- `archive` verifies the archive with `zstd -qt` and `tar -tf` before prompting, and deletes nothing on failure or EOF.
- `adopt` and `archive` refuse any directory without `.urb/`, and refuse any ship or pier listed in `fleet/protected`.
- Unknown sets and kernels fail explicitly rather than guessing.

## Testing

`fleet/unit.sh` runs fast checks with `fleet/t/vere-stub` (no real ships). `fleet/test.sh` exercises the full lifecycle on two throwaway fake ships: golden (or cached golden), `u` evaluation, a Clay write, snap, a second write, reset to the snap, verification that the second write is gone, chop, down, and cleanup. Quick mode restores a cached golden; `--full` boots from a pill and refreshes the cache.

## Non-Goals

- Linked multi-ship clone pairs (`fleet clone` currently isolates single ships).
- Stopping idle ships automatically.
- Managing live ships. `fleet` is for fake ships only; live ships and pier paths belong in `fleet/protected`.
