# `%unix` Desk and `u` Bridge Design

## Goal

Keep the `%unix` dojo text tools library in this repository under `desk/`, and provide `bridge/u` so developers and scripts can reach any running fleet ship from bash to evaluate Hoon, inspect grubbery trees and files, and read Gall agent state with dojo-style output.

## 1. `%unix` Desk (`desk/`)

`desk/` holds the self-contained `%unix` desk (`lib/unix.hoon`, `lib/unix-fuzz.hoon`, `tests/`, `vendor/quiz.hoon`, `hoon-test.conf`, `scripts/make-desk.sh`, `scripts/offline-mutate.py`, `scripts/ev.sh`, a vendored copy of `kit/` in `scripts/hoon-test-kit/`, and `README.md`).

`desk/scripts/make-desk.sh <pier>` builds an installable `%unix` desk on any pier whose `%base` and `%unix` desks are mounted, copying `sys.kelvin` and required marks from that ship's `%base`.

## 2. `u` Bridge (`bridge/u`)

`bridge/u` is a sourceable bash script:

```sh
u <set>[:ship] '<hoon>'      # evaluate Hoon (our, now, bowl bound) and print result
u <set>[:ship] tree [path]   # grubbery tree under path (default /), as json
u <set>[:ship] kids [path]   # grubbery file names at path (default /), as json
u <set>[:ship] file <path>   # one grubbery file's content in its own mark
u <set>[:ship] state <agent> # a Gall agent's state through stock dbug
```

**Finding the ship.** `<set>` is resolved from `fleet/sets.conf` by sourcing `fleet/fleet` (`ship_pier`, `set_ships`, `ship_port`, `kernel_field`, `khan`), so there is a single source of truth for ship lookup and `conn.sock` framing. Without `:ship`, `u` targets the set's first ship.

**Evaluating and capping output size.** Hoon runs inside a khan `ted-eval` thread with `our`, `now`, and `bowl` bound. Before rendering with `(sell v)` and `win:re` at 120 columns, the thread measures the noun's expanded size (walking cells and atom bytes, stopping once past `U_MAX_BYTES`, default `65536`) and its jammed byte length `(met 3 (jam q.v))`. Results over the cap return `[%big n]` and are refused so rendering a large noun cannot stall the ship. Otherwise the thread returns `[%ok cord]` and a stdlib-only `python3 -I` helper decodes `vere`'s printed atom (`'quoted'`, `%term`, decimal, or `0xhex`) back into UTF-8 text.

**Guarded inspector reads.** On `vere` 4.6, a `.^` scry miss does not return a clean error: spider cancels the thread and kills every other running thread on the ship. To avoid that, each built-in subcommand guards its scries first and returns `(each [mark vase] @t)`:

- `tree [path]` and `kids [path]`: verify `%grubbery` is running with `%gu`, then scry `/gx/grubbery/peek/{tree|kids}/<path>/json` using runtime `stab` (supporting dotted filenames).
- `file <path>`: verify `%grubbery` is running, inspect `/peek/tree` to confirm the file exists and look up its mark, then scry `/peek/file` in that mark so no mark conversion runs. `%mime`, `%hoon`, `%txt`, and `%json` print as text; other marks render as nouns.
- `state <agent>`: verify the agent is running with `%gu`, check `/app/<agent>/hoon` exists and contains `agent:dbug`, then scry `/gx/<agent>/dbug/state/noun`. Only the state noun (not its expanded type) is checked against `U_MAX_BYTES`.

Paths and agent names are validated before interpolation so arbitrary Hoon cannot be injected through subcommand arguments.

**Errors.** If `conn.sock` is absent, `u` reports that the ship is not running and names `fleet up <set>`. If a thread crashes, `u` extracts only the leading `%leaf` texts before wrapper trace frames and adjusts `{1 col}` syntax positions relative to the user's expression. A cancelled thread prints `the scry failed (missing path, or no conversion)`. Empty output prints a timeout message naming `FLEET_KHAN_WAIT` (`$KHAN_WAIT`). `u` never dumps raw nouns on normal failures.

## Testing

- `bridge/unit.sh` (fast, no ship): target resolution, `set:ship`, atom-to-text decoding (quoted, `%term`, decimal, empty, hex, UTF-8), result and error formatting, `U_MAX_BYTES` cap checks, path and agent validation, guarded Hoon generation, and `platform/build.sh` helper checks.
- `fleet/test.sh`: runs `u` end-to-end against real throwaway fake ships (evaluating `our`, `(add 2 2)`, quote/backslash round-trips, `U_MAX_BYTES` refusal, and scry-miss handling).

## Non-Goals

- A custom Hoon debugging library; grubbery's peek paths and stock `dbug` already expose agent and ball state.
- Interactive dojo features (history, completion, pipes); bash provides those.
- Writing to ships; `u` only evaluates and reads.
