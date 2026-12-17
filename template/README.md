# @@NAME@@

A Gall agent on the `%@@NAME@@` desk. It keeps a counter: poke it with `%@@NAME@@-action [%bump n]` and read it with a scry of `/x/count`.

| Path | What |
|---|---|
| `desk/app/@@NAME@@.hoon` | The agent (versioned state, `dbug`, `default-agent`) |
| `desk/sur/@@NAME@@.hoon` | Shared types |
| `desk/lib/@@NAME@@.hoon` | Pure helpers used by the agent |
| `desk/mar/@@NAME@@/action.hoon` | The poke mark |
| `desk/tests/` | Hoon unit suites (see `TESTING.md`) |

The desk builds standalone: the standard libs and marks it needs are included in `desk/`. Its dev ship is fleet set `@@NAME@@` (`~@@SHIP@@`, `http://localhost:@@PORT@@`) from [hoon-development](https://github.com/nisfeb/hoon-development); see `TESTING.md`.

From a dojo on the ship:

```hoon
:@@NAME@@ &@@NAME@@-action [%bump 1]
.^(@ud %gx /=@@NAME@@=/count/noun)
```
