# Testing @@NAME@@

`%@@NAME@@` is tested on its own fleet set from
[hoon-development](https://github.com/nisfeb/hoon-development), a fake
ship built from the dev platform (grubbery and `%unix`), with the desk
installed.

| | |
|---|---|
| set | `@@NAME@@` (in hoon-development's `fleet/sets.conf`) |
| ship | `~@@SHIP@@`, fake, pier `~/fleet/piers/@@SHIP@@` |
| HTTP | http://localhost:@@PORT@@ |
| dojo | `tmux attach -t fleet`, window `@@SHIP@@` |
| snapshots | `golden` (the platform only), `compiled` (`%@@NAME@@` installed and running) |
| test desk | `%@@NAME@@-test` on `~@@SHIP@@`, mounted, set up for the kit |

Below, `F=@@HD@@/fleet/fleet` and `U=@@HD@@/bridge/u`. Set `FLEET_WHO`
to your session's name so claims know who is asking.

```sh
export VERE=~/software/vere-v4.6-linux-x86_64
```

## Reset

```sh
$F reset @@NAME@@ compiled   # %@@NAME@@ installed and running, the test desk set up
$F reset @@NAME@@            # golden: the platform only
$F ls                        # is the ship up?
$F up @@NAME@@               # restart from the event log (vere 4.6 sometimes segfaults)
$F down @@NAME@@             # stop the set when you are done
```

Start every test from `compiled`. Refresh it after a change tests should
start from: `$F snap @@NAME@@ compiled`. For a throwaway point,
`$F --fast snap @@NAME@@ before-x` takes seconds.

## Offline tests (no ship)

```sh
scripts/offline-tests.sh                                 # every suite, a few seconds
scripts/offline-tests.sh desk/tests/app/@@NAME@@.hoon    # one suite
python3 scripts/hoon-test-kit/offline-test.py desk/tests/lib/@@NAME@@.hoon test-bump-adds   # one arm
```

The suites run through `vere eval` with the kit's `offline-test.py`:
`desk/tests/lib/@@NAME@@.hoon` covers the pure arms of `lib/@@NAME@@.hoon`,
and `desk/tests/app/@@NAME@@.hoon` drives the agent's door in-process with
`lib/test-agent.hoon` (its `/=  agent  /app/@@NAME@@` is built from the
`FILES` entry in `hoon-test.conf`). The ship run is the verdict.

## Ship tests

```sh
$F up @@NAME@@
scripts/hoon-test-kit/hoon-test.sh ~/fleet/piers/@@SHIP@@          # every suite on the ship
python3 scripts/hoon-test-kit/hoon-mutate.py ~/fleet/piers/@@SHIP@@ --since HEAD   # mutants no test kills
$F reset @@NAME@@ compiled
```

`hoon-test.sh` syncs the lib, the suites, the agent and the libs it
imports into `%@@NAME@@-test` (never `%@@NAME@@`), commits it and runs every
`test-` arm over the pier's conn.sock. The agent suite lands on the test
desk as `tests/lib/@@NAME@@-agent.hoon`.

## Deploying a change to the ship

Copy `desk/` into the mount and commit:

```sh
rsync -a --delete desk/ ~/fleet/piers/@@SHIP@@/@@NAME@@/
```

then `|commit %@@NAME@@` in the ship's dojo (`tmux attach -t fleet`).

## Looking inside

```sh
$U @@NAME@@ 'our'                                               # ~@@SHIP@@
$U @@NAME@@ state @@NAME@@                                      # the agent's state through dbug
$U @@NAME@@ '.^(@ud %gx /(scot %p our)/@@NAME@@/(scot %da now)/count/noun)'
```

`state` checks the agent runs before reading. A raw `.^` you write is not
checked, and one that misses crashes spider on the ship: read only paths
`+on-peek` answers (`/x/count`).
