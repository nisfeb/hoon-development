# u

Evaluate Hoon on a fleet ship, or inspect grubbery and Gall `dbug` state, from bash. Design spec: [../docs/specs/2026-10-12-dev-desk-and-u-design.md](../docs/specs/2026-10-12-dev-desk-and-u-design.md).

## Usage

```sh
u dev 'our'                                 # ~pex
u dev '(add 2 2)'                           # 4
u dev '=+  a=1  (add a 1)'                  # 2 (tall form works too)
u dev '.^(@ %cw /(scot %p our)/base/(scot %da now))'
u dev tree                                  # grubbery tree under / (default), as json
u dev tree /code/man                        # grubbery tree under /code/man, as json
u dev kids /code/mar                        # grubbery file names at /code/mar, as json
u dev file /code/man/tiles/readme.md        # one grubbery file, as text (or raw noun)
u dev state ping                            # a Gall agent's state through stock dbug
u pair:bus 'now'                            # set:ship picks a specific ship in a set
```

`our`, `now`, and `bowl` are bound in evaluated expressions. Without `:ship`, `u` targets the set's first ship from `fleet/sets.conf`. `u` is read-only and never writes to a ship.

## Output Size Cap (`U_MAX_BYTES`)

Results are measured on the ship before rendering, because rendering a huge vase with `sell` can block the ship for minutes. `u` walks the noun counting cells and atom bytes as if every shared subtree were expanded (a noun doubled 21 times jams to 38 bytes but expands to two million leaves), stops once it exceeds `U_MAX_BYTES` (default `65536`), and also checks the jammed byte length. Anything over the cap is refused with `at least N bytes`. Raise `U_MAX_BYTES` only when you know the result is small enough to render quickly.

## Files and Agent State

`file` reads a grubbery file in its own mark so no mark conversion runs: `%mime`, `%hoon`, `%txt`, and `%json` files print as text, and any other mark prints as a rendered noun.

`state` reads an agent's `/dbug/state/noun` vase and renders the state with its type. Only the state noun (not its expanded type) is measured against `U_MAX_BYTES`.

## Scry Misses

On `vere` 4.6, a `.^` scry that misses (missing agent, path, or file, or a missing mark conversion) does not fail the thread cleanly. Spider cancels the thread and kills every other running thread on the ship.

The built-in subcommands (`tree`, `kids`, `file`, `state`) guard against this with scries that always answer: they check that `%grubbery` or the target agent is running, that the file exists, and that the agent source includes `agent:dbug`, returning a plain error message instead. One edge case passes that check: a grubbery file whose mark failed to build crashes grubbery's peek, which behaves like any other scry miss.

Raw `.^` scries inside custom Hoon expressions are not guarded. If one misses, `u` prints `the scry failed` and any other running threads on the ship are cancelled. Check paths with `%cu`, `%gu`, or `u <set> kids` before reading them.

## Environment Variables

| Variable | Default | Purpose |
|---|---|---|
| `U_MAX_BYTES` | `65536` | Maximum expanded and jammed byte size rendered on the ship |
| `FLEET_KHAN_WAIT` | `300` | Timeout in seconds waiting for khan's reply over `conn.sock` (inherited from `fleet/fleet`) |
| `FLEET_CONF` | `<repo>/fleet` | Fleet config directory |
| `FLEET_HOME` | `~/fleet` | Fleet data directory |

## Checks

Run `./unit.sh` (fast checks with no ship required).
