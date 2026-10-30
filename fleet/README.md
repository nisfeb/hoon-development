# fleet

Sets of fake ships, booted, snapshotted and restored together. Design: `../docs/specs/2026-10-11-fleet-design.md`.

```
fleet ls
fleet golden armillary        # boot from the pill once, snapshot as golden
fleet reset armillary         # back to golden in seconds
fleet snap armillary pre-fix  # keep a named point
fleet reset armillary pre-fix
fleet chop all                # drop old event-log epochs everywhere
fleet --as orrery-3 claim orrery orrery-3   # mark a set in use
```

Sets live in `sets.conf`, kernels in `kernels.conf`. Ships run in tmux session `fleet`, one window per ship, so `tmux attach -t fleet` gets you every dojo. Data lives in `~/fleet`. Set `FLEET_WHO` in each Claude session so claims know who is asking.

Checks: `./unit.sh` (seconds, no ships) and `./test.sh` (two real fake ships: about 4 minutes from a cached golden, about 7 to 15 with `--full`, which boots from the pill and refreshes the cache).

## The dev platform

`../platform/build.sh` builds set `dev` (~pex, port 8100): a fresh ship with grubbery (pinned in `../platform/grubbery.ref`) and the `%unix` desk, saved as its golden. Start new work from it with `fleet reset dev`, and use `../bridge/u dev ...` to look inside.

## Snapshot after expensive setup

Booting is not the only slow step. Installing and compiling a desk (grubbery, an app) takes minutes, and every test that starts from a fresh boot pays it again. Pay it once and snapshot the result:

```
fleet reset myapp                    # start from the set's golden
# install and compile the desk (dojo: |commit, |install; or the project's script)
fleet snap myapp compiled            # keep the compiled state
fleet reset myapp compiled           # every later test starts here, in seconds
```

For throwaway test points, `fleet --fast snap myapp before-test` skips chop and meld and compresses with zstd level 1: on ~pex it took 7 s and came out about 10% bigger than a compacted snapshot. Keep goldens compacted.

Name the snapshot after what it holds (`compiled`, `seeded`, `pre-migration`) and refresh it whenever the desk changes enough that a test should not start from the old build. `fleet ls` shows each set; the snapshots are in `~/fleet/snaps/<set>/`.

## Clones: many throwaway copies of one ship

For parallel test lanes, deploy once, snapshot the one ship, and clone it:

```
fleet --fast snap ~mec rel-77   # stop ~mec, copy its pier unpacked, start it again
fleet clone mec 4 rel-77        # prints "mec-1 8200" and so on, one line per clone
fleet drop mec-2                # stop and delete one; or fleet drop mec, fleet drop all
```

`snap ~SHIP NAME` (or a bare ship name that is not also a set name) copies one pier to `~/fleet/snaps/<set>/NAME.d/<ship>`. Without `--fast` it chops and melds first. `clone SHIP N SNAP` copies that, or, if there is no ship snapshot of that name, unpacks the ship from the set snapshot `SNAP` once (cached in the same `.d` directory). Without `SNAP` it copies the ship's own pier, which must be stopped.

Each clone is a `cp -a --reflink=auto` (a full copy on ext4) at `~/fleet/clones/<ship>-<k>/<ship>`, with its own HTTP port (from 8200, or `FLEET_CLONE_PORT`) and ames port (HTTP + 30000), in its own tmux session `fleet-<ship>-<k>`. Clones keep the source's `+code`, so one cookie works for all of them. `fleet ls` lists them with their owner (`FLEET_WHO`); only the owner, or `--force`, drops one. Four clones of ~rup (1.1 GB) took 4 s to copy and answered HTTP 3 s later.

Clones run in their own network namespace (`unshare -rn`). A fake ship sends ames to `127.0.0.1:31337+galaxy`, so a clone on the host loopback would reach the live ships its source was linked to, under the same identity. Inside its namespace a clone reaches nothing, not even the other clones. HTTP comes out through a unix socket in the clone's directory, bridged to the host port by socat in the session's `http` window. `conn.sock` works as usual, so `khan` and `../bridge/u` reach a clone by its pier path. Two-ship suites need a linked pair per lane, which clone does not do yet.

## Readiness

`up`, `reset` and `golden` wait for each ship by asking eyre for `/~/host` over HTTP. They used to send a khan thread over `conn.sock` through `socat -T 20`. On a busy ship the thread took longer, socat hung up, and vere 4.6's king segfaulted (`newt: write failed broken pipe`, then a fault in `u3_king_commence`, king.c:1093, in every build log in `~/fleet/run`); the wait then ran out its 600 s on a dead ship. Now the wait fails as soon as the king is gone, and `khan` waits up to `FLEET_KHAN_WAIT` (300 s) before it hangs up. Ships run at normal priority, not under `nice`.
