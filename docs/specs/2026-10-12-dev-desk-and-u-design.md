# %dev desk, u bridge and inspector

## Goal

Bring the dojo-unix work into this repo, and let sneagan reach any fleet ship from a bash prompt: evaluate Hoon, read a grubbery app's state, and read a Gall agent's state, with dojo-style output.

## 1. %dev desk

Move `~/software/personal/dojo-unix` into this repo as `desk/`, unchanged inside: `lib/unix.hoon`, `lib/unix-fuzz.hoon`, `tests/`, `hoon-test.conf`, `scripts/` (with its vendored hoon-test-kit), `vendor/` and `README.md`. The old directory is removed, with no symlink left behind.

Paths inside the moved files that point at the old location are updated to the new one. `desk/scripts/make-desk.sh <pier>` keeps building an installable `%unix` desk from any pier, which includes fleet ships.

The lattice entry `/project/dojo-unix/status` is updated to name the new path.

## 2. u bridge

`bridge/u` is a bash script.

```
u <set>[:ship] '<hoon>'      evaluate Hoon on that ship and print the result
u <set>[:ship] tree <path>   grubbery tree under <path>
u <set>[:ship] file <path>   one grubbery file's content
u <set>[:ship] state <agent> a Gall agent's state through stock dbug
```

**Finding the ship.** `<set>` is a set in `fleet/sets.conf`. Without `:ship` the set's first ship is used. The pier, vere binary and conn.sock come from fleet's own functions (`ship_pier`, `kernel_field`, `khan`), by sourcing `fleet/fleet`, so there is one copy of that logic.

**Evaluating.** The Hoon runs as a khan `ted-eval` thread with `our`, `now` and `bowl` bound. Because vere prints thread results as raw nouns, the thread renders the value itself: `(sell !>(value))` to a tank, `win:re` at 120 columns to a wall, joined with newlines into one cord. The thread returns that cord, and bash decodes the atom back into UTF-8 text (an atom is the cord's bytes, little-endian).

**Inspector.** The subcommands are fixed Hoon wrapped around existing scries, rendered the same way:

- `tree <path>`: `.^` of `/gx/grubbery/peek/tree/<path>`, mark `tree`.
- `file <path>`: `.^` of `/gx/grubbery/peek/file/<path>`.
- `state <agent>`: `.^` of `/gx/<agent>/dbug/state`, which works for agents built with `/+ dbug`.

**Errors.** If the ship is not running (no conn.sock), u says so and names `fleet up <set>`. If the thread fails (a compile error or a scry miss), u prints the error text and exits non-zero. It never prints the raw noun.

## Testing

- Unit checks (`bridge/unit.sh`, no ship): set and ship resolution, the `:ship` form, the atom-to-text decoding (empty, ASCII, multi-byte UTF-8, multi-line), and the not-running error.
- End-to-end: `fleet/test.sh` adds steps on its throwaway ships: `u e2e 'our'` prints the ship name, `u e2e '(add 2 2)'` prints `4`, and a missing scry fails cleanly. Grubbery and dbug reads are checked by hand on a fleet ship that has those apps, because the throwaway ships have neither.

## Non-goals

- A new Hoon debugging library. Grubbery's peek paths and stock dbug already serve the state.
- Interactive dojo features (history, completion, pipes); bash provides those.
- Writing to ships. u only evaluates and reads.
