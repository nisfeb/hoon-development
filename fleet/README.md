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
