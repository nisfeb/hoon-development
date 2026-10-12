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

Checks: `./unit.sh` (seconds, no ships) and `./test.sh` (about 10 minutes, two real fake ships).

## The dev platform

`../platform/build.sh` builds set `dev` (~pex, port 8100): a fresh ship with grubbery (pinned in `../platform/grubbery.ref`) and the `%unix` desk, saved as its golden. Start new work from it with `fleet reset dev`, and use `../bridge/u dev ...` to look inside.
