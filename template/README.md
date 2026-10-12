# @@NAME@@

A Gall agent on the `%@@NAME@@` desk. It keeps a counter: poke it with
`%@@NAME@@-action [%bump n]` and read it with a scry of `/x/count`.

| path | what |
|---|---|
| `desk/app/@@NAME@@.hoon` | the agent (versioned state, dbug, default-agent) |
| `desk/sur/@@NAME@@.hoon` | its types |
| `desk/lib/@@NAME@@.hoon` | pure helpers the agent uses |
| `desk/mar/@@NAME@@/action.hoon` | the poke's mark |
| `desk/tests/` | Hoon suites (`TESTING.md`) |

The desk builds standalone: the libs and marks it needs are in `desk/`.
Its dev ship is fleet set `@@NAME@@` (~@@SHIP@@, http://localhost:@@PORT@@)
from [hoon-development](https://github.com/nisfeb/hoon-development); see
`TESTING.md`.

From a dojo on the ship:

```
:@@NAME@@ &@@NAME@@-action [%bump 1]
.^(@ud %gx /=@@NAME@@=/count/noun)
```
