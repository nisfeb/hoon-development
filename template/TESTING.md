# Testing @@NAME@@

`%@@NAME@@` is tested on its own fleet set from [hoon-development](https://github.com/nisfeb/hoon-development): a fake ship built from the dev platform (`%grubbery` and `%unix`) with `%@@NAME@@` installed.

| | |
|---|---|
| Set | `@@NAME@@` (in `hoon-development`'s `fleet/sets.conf`) |
| Ship | `~@@SHIP@@`, fake, pier `~/fleet/piers/@@SHIP@@` |
| HTTP | `http://localhost:@@PORT@@` |
| Dojo | `tmux attach -t fleet`, window `@@SHIP@@` |
| Snapshots | `golden` (platform only), `compiled` (`%@@NAME@@` installed and running) |
| Test desk | `%@@NAME@@-test` on `~@@SHIP@@`, mounted and set up for `hoon-test-kit` |

Below, `F=@@HD@@/fleet/fleet` and `U=@@HD@@/bridge/u`. Set `FLEET_WHO` to your session name so claims record who owns them, and set `VERE` if your `vere` binary is not auto-detected:

```sh
export VERE=~/software/vere-v4.6-linux-x86_64
```

## Reset

```sh
$F reset @@NAME@@ compiled   # %@@NAME@@ installed and running, test desk set up
$F reset @@NAME@@            # golden: platform only
$F ls                        # check whether the ship is up
$F up @@NAME@@               # restart from the event log (vere 4.6 occasionally segfaults)
$F down @@NAME@@             # stop the set when finished
```

Start every test run from `compiled`. Refresh it after changes that future tests should build on with `$F snap @@NAME@@ compiled`. For a throwaway checkpoint, `$F --fast snap @@NAME@@ before-x` takes seconds.

## Offline Tests (No Ship)

```sh
scripts/offline-tests.sh                                                               # every suite, a few seconds
scripts/offline-tests.sh desk/tests/app/@@NAME@@.hoon                                  # one suite
python3 scripts/hoon-test-kit/offline-test.py desk/tests/lib/@@NAME@@.hoon test-bump-adds  # one arm
```

Suites run through `vere eval` with `scripts/hoon-test-kit/offline-test.py`. `desk/tests/lib/@@NAME@@.hoon` tests the pure arms of `lib/@@NAME@@.hoon`, and `desk/tests/app/@@NAME@@.hoon` drives the agent door in-process with `lib/test-agent.hoon` (its `/=  agent  /app/@@NAME@@` comes from `FILES` in `hoon-test.conf`). Keep the ship run as the final verdict.

## Ship Tests

```sh
$F up @@NAME@@
scripts/hoon-test-kit/hoon-test.sh ~/fleet/piers/@@SHIP@@                      # every suite on the ship
python3 scripts/hoon-test-kit/hoon-mutate.py ~/fleet/piers/@@SHIP@@ --since HEAD  # mutants no test kills
$F reset @@NAME@@ compiled
```

`hoon-test.sh` syncs the lib, suites, agent, and required libs into `%@@NAME@@-test` (never `%@@NAME@@`), commits it, and runs every `test-` arm over `conn.sock`. The agent suite lands on the test desk as `tests/lib/@@NAME@@-agent.hoon`.

## Deploying a Change to the Ship

Copy `desk/` into the mount and commit:

```sh
rsync -a --delete desk/ ~/fleet/piers/@@SHIP@@/@@NAME@@/
```

Then run `|commit %@@NAME@@` in the ship's dojo (`tmux attach -t fleet`).

## Looking Inside

```sh
$U @@NAME@@ 'our'                                                            # ~@@SHIP@@
$U @@NAME@@ state @@NAME@@                                                   # agent state through dbug
$U @@NAME@@ '.^(@ud %gx /(scot %p our)/@@NAME@@/(scot %da now)/count/noun)'
```

`state` checks that the agent is running before reading. Raw `.^` scries are not checked, and a scry miss crashes spider on the ship, so read only paths `+on-peek` answers (`/x/count`).
