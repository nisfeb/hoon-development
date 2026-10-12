# fleet: fake-ship management

## Goal

Run fewer, smaller fake ships that reset in seconds, so many Urbit apps can be tested on one machine without filling the disk or slowing the desktop. On 2026-10-11 the piers in `~/software` held about 28 GB, about 16 GB of it event logs, on a disk that was 87% full.

fleet is the first piece of the hoon-development repo. The %dev desk (unix.hoon and friends), the `u` shell bridge and the scry-inspector library get their own specs.

## Model

A **set** is one or more fake ships that test together, such as armillary's ~sev and ~lur. Sets are the unit of every operation.

A pier cannot be renamed or cloned under a new name, because the ship's name and keys live in its event log. Restoring a snapshot of one ship while its peers keep newer state breaks ames. So a set is always snapshotted and restored as a whole, and two copies of the same set never run at once. Different sets use different ship names and run side by side.

A **kernel** is a named pair of vere binary and pill, with a loom size. Each set declares its kernel. Stock urbit, groundwire or grubbery kernels and armillary's policy kernel are all kernels.

A **golden** is a set's snapshot taken right after boot and linking. Other named snapshots work the same way.

## Layout

```
hoon-development/
  fleet/fleet         the script (bash)
  fleet/sets.conf     set definitions
  fleet/kernels.conf  kernel definitions
  fleet/test.sh       end-to-end check
  desk/               %dev desk (separate spec)
  bridge/             u shell bridge (separate spec)
```

Data lives outside the repo, under `~/fleet`, never in `/tmp` (a near-full tmpfs):

```
~/fleet/piers/<ship>/             piers fleet created
~/fleet/piers/.trash/             piers moved aside during a reset
~/fleet/snaps/<set>/<name>.tar.zst
~/fleet/archive/<path under ~, / as _>.tar.zst
~/fleet/claims/<set>              who is using a set
~/fleet/locks/<set>               flock files
```

## Config

`kernels.conf`, whitespace separated, `#` comments:

```
# name     vere                                pill                       loom
stock      ~/software/vere-v4.6-linux-x86_64   ~/fleet/pills/stock.pill   32
```

`loom` is the `--loom` bit count. 32 means 4 GB, which avoids the loom-full bails ~wex hit on the 2 GB default.

`sets.conf`:

```
# set      kernel     port  ships          [path=<ship>:<pier> ...]
armillary  armillary  8098  sev lur
calendar   stock      8085  ryc            path=ryc:~/software/ryc
```

Ship `i` of a set (counting from 0) gets HTTP port `port + i`. A `path=` entry points a ship at an adopted pier where it already lives. Without one the pier is `~/fleet/piers/<ship>`.

## Commands

| Command | Behavior |
|---|---|
| `fleet ls` | One line per set: ships, running or stopped, ports, disk use, claim |
| `fleet up <set>` | Start every ship in tmux session `fleet`, one window per ship, under `nice -n 10`, then wait until each answers |
| `fleet down <set>` | Stop every ship |
| `fleet golden <set>` | Boot from the kernel's pill, link, chop and meld, snapshot as `golden` |
| `fleet snap <set> [name]` | Stop, chop and meld, snapshot, restart if it was running |
| `fleet reset <set> [name]` | Restore a snapshot (default `golden`) and start the set |
| `fleet chop <set\|all>` | Stop, roll, chop and meld, restart if it was running |
| `fleet claim <set> <who>` / `fleet release <set>` | Mark a set in use, or clear the mark |
| `fleet adopt <pier> <set>` | Register an existing pier in place and snapshot it as `golden`, exactly as found (no compaction) |
| `fleet archive <pier>` | Tar and verify a pier, then delete it after a y/N prompt |

## Mechanics

**Booting.** `vere -F <ship> -B <pill> -c <pier> -t --http-port <p> --loom <n>`, run in its tmux window under `nice -n 10`.

**Readiness.** A ship is ready when it answers a khan thread over `<pier>/.urb/conn.sock` that returns `our.bowl`. This is the pattern hoon-test-kit's `ship-cookie.sh` uses: `vere eval --jam`, then socat, then `vere eval --cue`. The wait times out after 10 minutes with an error naming the ship.

**Linking.** In a multi-ship set, each ship runs a khan thread that sends `|hi` to every other member. The set counts as linked when every `|hi` succeeds.

**Finding a ship.** A ship's king is a process whose argv0 is named `vere*` or `urbit*`, or resolves to a vere listed in `kernels.conf`, that is not the `work` serf or a maintenance subcommand (`roll`, `chop`, `meld`, `melt`, `pack`, `prep`, `play`), and one of whose arguments resolves to the pier. tmux targets name the session exactly (`=fleet`), so a session whose name merely starts with `fleet` is never used.

**Stopping.** SIGTERM to the vere king process, then wait up to 60 seconds for it to exit. fleet never sends SIGKILL, since a killed ship can corrupt its loom snapshot. A ship that does not stop is reported and left running, and the command fails.

**Compacting.** With the ship stopped: `vere roll`, `vere chop`, `vere meld`. Each epoch holds its own snapshot copy, chop keeps the newest two epochs, and vere refuses to roll an epoch with no events. So on a stopped pier roll adds a snapshot-sized epoch and chop removes only an epoch older than the previous one: compaction pays off on ships that run between compactions, and grows an idle pier (measured 2026-10-11: ~bus 113M to 245M). Meld shrinks the snapshot. So only `fleet chop` rolls, for ships that run between chops; `snap` and `golden` run chop and meld only, and `adopt` does not compact at all.

**Snapshotting.** With every ship in the set stopped and compacted, `tar` the piers into one archive piped through `zstd`, written to a temp name and renamed into place only after `zstd -t` passes.

**Resetting.** Stop the set, move its piers to `piers/.trash/`, extract the snapshot, start the set. Delete the trash only after every ship answers. If extraction or startup fails, stop whatever started, put the trashed piers back and report the failure.

## Guards

- Every command that changes a set takes its flock first and fails at once if another fleet command holds it.
- `down`, `reset`, `chop`, `snap` and `archive` refuse on a set claimed by someone other than the caller (given by `--as <who>` or `$FLEET_WHO`) unless `--force` is passed.
- fleet never stops a ship it did not start (no matching window in tmux session `fleet`) without a y/N prompt naming the ship and its pier.
- `golden`, `snap` and `archive` refuse when the disk has less than 10 GB free.
- `archive` verifies the tarball with `zstd -t` and a full `tar -t` listing before prompting, and deletes nothing on any failure.
- A set not in `sets.conf` is an error, never a guess.
- `adopt` and `archive` refuse a directory without a `.urb` directory inside it, since it is not a pier.

## Migration of existing piers

Adoption happens in place, through `path=`, because other sessions' scripts and lattice entries name pier paths such as `~/software/ryc`. A ship that is running when adopted is snapshotted only after it is stopped, and fleet asks before stopping it.

Each existing pier gets a keep-or-archive decision from the owner, proposed from lattice. The starting proposal is to keep ~sev, ~lur, ~pyl, ~ryc, ~tyr, ~fen and ~zod (`~/software/zod`), and to archive ~nec, ~feb, ~wex, ~bus, ~wes and `~/software/oss/zod`. Archiving ~nec, ~feb and ~wex alone frees about 12 GB.

## Testing

`fleet/test.sh` runs the whole lifecycle against a throwaway set (`fleettest`, ship names chosen so they collide with nothing in `sets.conf` or `~/fleet/piers`): golden, up, a write to Clay, snap, a second write, reset to the snap, check that the second write is gone, chop, down, then delete the set's data. It asserts each step's exit status and the ship's answers over conn.sock. A run takes about 5 to 10 minutes, almost all of it the boot.

## Non-goals

- Running two copies of the same set at once.
- Copy-on-write clones. The disk is ext4, which has no reflinks.
- Stopping idle ships automatically.
- Managing live ships such as ~ricsul-bilwyt. fleet is for fake ships only. `adopt` and `archive` refuse any pier whose ship is listed in `fleet/protected`, which starts with `ricsul-bilwyt-dozzod-nisfeb` and `mister-botter-dozzod-nisfeb`.
