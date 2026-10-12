# u

Evaluate Hoon on a fleet ship, or read its state, from bash. Design: `../docs/specs/2026-10-12-dev-desk-and-u-design.md`.

```
u dev 'our'                     # ~pex
u dev '(add 2 2)'               # 4
u dev '=+  a=1  (add a 1)'      # 2: tall form works too
u dev '.^(@ %cw /(scot %p our)/base/(scot %da now))'
u dev tree /code/man            # grubbery tree, as json
u dev kids /code/mar
u dev file /code/man/tiles/readme.md   # a file, as text
u dev state ping                # a Gall agent's state through dbug
u armillary:sev 'now'           # set:ship picks a ship in a set
```

`our`, `now` and `bowl` are bound.

**The cap.** A result is measured on the ship before it is rendered, because rendering a huge noun blocks the ship. u counts the noun's cells and atom bytes as if every shared subtree were written out (a noun doubled 21 times jams to 38 bytes but has two million leaves), stops counting once it passes `U_MAX_BYTES` (default 65536), and also checks the jammed size. A result over the cap is refused with "at least N bytes". Raise `U_MAX_BYTES` only when you know the result is small enough to render quickly.

**Files.** `file` reads a grubbery file in its own mark, so nothing is converted: `%mime`, `%hoon`, `%txt` and `%json` files print as text, and any other mark prints as a raw noun. `state` renders the agent's state with its type.

**Scry misses.** On vere 4.6 a `.^` that misses (no such agent, path or file, or a mark with no conversion) does not fail the thread cleanly: spider cancels it and kills every running thread on the ship. The subcommands (`tree`, `kids`, `file`, `state`) check first, with scries that always answer, that grubbery or the agent runs, that the file exists, and that the agent uses dbug, so they fail with a plain message instead. One case gets past the check: a file whose mark did not build (the explorer at /grubbery/ball shows it as boom) crashes grubbery's peek, which misses like any other scry. A `.^` in an expression you write is not checked: if it misses, u prints "the scry failed", and the ship's other threads are gone. Check a path with `%cu`, `%gu` or grubbery's `kids` before reading it.

Checks: `./unit.sh`.
