# u

Evaluate Hoon on a fleet ship, or read its state, from bash. Design: `../docs/specs/2026-10-12-dev-desk-and-u-design.md`.

```
u dev 'our'                     # ~pex
u dev '(add 2 2)'               # 4
u dev '.^(@ %cw /(scot %p our)/base/(scot %da now))'
u dev tree /apps                # grubbery tree, as json
u dev kids /apps
u dev file /apps/foo/bar.json
u dev state grubbery            # a Gall agent's state through dbug
u armillary:sev 'now'           # set:ship picks a ship in a set
```

`our`, `now` and `bowl` are bound. Results over 64 KB (jammed) are refused with their size, because rendering a huge state blocks the ship; raise `U_MAX_BYTES` only when you know the result is small enough to render quickly. Checks: `./unit.sh`.
