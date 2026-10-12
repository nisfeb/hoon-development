# hoon-development

Dev and test tooling for Urbit projects on this machine.

| dir | what |
|---|---|
| `fleet/` | sets of fake ships, booted, snapshotted and restored together |
| `platform/` | builds a set's golden: a fresh ship with grubbery and `%unix` |
| `bridge/` | `u`: evaluate Hoon or read agent state on a fleet ship from bash |
| `kit/` | hoon-test-kit: Hoon suites on a ship in seconds, offline runs, mutation |
| `desk/` | the `%unix` desk (dojo text tools) |
| `projects/` | tests run from here for repos that carry no tooling (grubbery) |
| `rollout/` | the loop that put this setup on each existing project |
| `template/` | what `new-project` fills in |

## A new project: `new-project`

```sh
./new-project <name> [--root ~/software/personal] [--dry-run] [--no-commit-set]
```

Makes `<root>/<name>` with the whole setup, asking nothing:

1. a git repo (`master`, identity nisfeb <business@nisfeb.com>) holding a
   small Gall desk under `desk/` that builds standalone: an agent with a
   versioned state, dbug and a `%<name>-action [%bump n]` poke that adds
   to a counter (read with a scry of `/x/count`), its `sur`, a `lib` with
   one pure arm, the mark, and the libs and marks the desk needs;
2. a fleet set `<name>` with a ship name never used on this machine
   (it skips every name in `fleet/sets.conf` and its history,
   `fleet/retired`, `fleet/protected`, and any pier, run file or archive
   under `~/fleet` and `~/software`) and a free port above every set's,
   built from the platform (7 to 25 minutes), the desk installed and
   running, saved as `fleet snap <name> compiled`, then stopped;
3. the kit vendored into `scripts/hoon-test-kit`, `hoon-test.conf`,
   `scripts/offline-tests.sh`, and suites for the lib and for the agent
   (through `test-agent`), run offline and on the ship;
4. `TESTING.md` (reset, offline tests, ship tests, `u <name>`);
5. the project's first commit, and a commit of the set's line in
   `fleet/sets.conf` here (`--no-commit-set` leaves it uncommitted).

It refuses a bad name (`[a-z][a-z0-9-]*`), an existing `<root>/<name>`,
an existing set or snapshot directory of that name, and an uncommitted
`fleet/sets.conf`. Each step prints `[n/9]` with the time so far and how
long it took; a failure exits non-zero and says what it left. `--dry-run`
prints the steps, the ship and the port, and changes nothing.

`./new-project-unit.sh` checks it in a few seconds with the fleet,
build.sh, u, the dojo and the kit stubbed: name validation, the
refusals, the ship and port choice, the generated files and commits, the
step order, failures, and that a dry run changes nothing.

When a ship is deleted for good, add its name to `fleet/retired`.
