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
./new-project --cleanup <name> [--root ~/software/personal]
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
5. the project's first commit, then a commit of the set's line in
   `fleet/sets.conf` here, on whatever branch is checked out (main
   included; the closing line names it). `--no-commit-set` leaves it
   uncommitted.

The set's line goes into `fleet/sets.conf` before the build, since fleet
reads it there, but is committed only after the build, the install, the
suites and the `compiled` snapshot have all worked. That commit is built
from a temporary index holding HEAD's sets.conf plus this run's line
only, so another run's uncommitted line or a hand edit is never swept
in. The line ends with `# new-project root=<the project's absolute
path>`, and the project dir holds a git-ignored `.new-project` marker
(`set=`, `ship=`, `port=`, `proj=`, the tree as made, and `first=`, the
first commit): that is how `--cleanup` knows the tool made them.

It refuses a bad name (`[a-z][a-z0-9-]*`), an existing `<root>/<name>`,
an existing set or snapshot directory of that name, and (unless
`--no-commit-set`) a `fleet/` that is not in a git repo. Each step prints `[n/9]` with the time so far and how
long it took. `--dry-run` prints the steps, the ship, the port and the
branch the commit would land on, and changes nothing.

### When a run fails

It exits non-zero, leaves `fleet/sets.conf` uncommitted, and prints the
commands that clean up what it made so far: `new-project --cleanup
<name> --root <root>`, and the same by hand (`fleet down`, removing the
pier, snapshots and run files, the sets.conf line and the project dir,
and adding the ship to `fleet/retired`). Nothing is cleaned up on its
own, so the pier and the logs are there to read first.

`--cleanup <name>` undoes a project this tool made: it stops the set,
checks every ship has stopped, retires the ship names in
`fleet/retired`, deletes the piers, snapshots, run files and lock (and
the claim, if this tool holds it), removes the set's sets.conf line (if
that line was committed, the removal is left for you to commit) and
deletes the project dir. It finds the project by the path on the set's
line, never by `--root` alone. It refuses, touching nothing:

- a set whose line has no `# new-project root=` or has a `path=` pier;
- a set whose recorded project dir is missing, or a `--root` that is
  not the recorded one;
- a project dir whose `.new-project` names another set or path;
- a project holding work the tool did not make: uncommitted, untracked
  or ignored files (other than the marker and python caches), a second
  branch, a stash, a remote, another worktree, a HEAD other than the
  recorded first commit, or, for a failed run with no commit, a tree
  that differs from the one it made;
- a ship that is in another set or protected, a set claimed by someone
  else, a ship still running after `fleet down`, and a name with
  nothing to clean up.

It is non-interactive, prints `[n/5]` progress lines, and exits non-zero
on any refusal or failure.

`./new-project-unit.sh` checks it in a few seconds with the fleet,
build.sh, u, the dojo and the kit stubbed: name validation, the
refusals, the ship and port choice, the generated files and commits, the
step order, the sets.conf commit coming last and holding only its own
line (with another marked line and a hand edit present), failures and
the cleanup they print, `--cleanup` and each of its refusals, and that
a dry run changes nothing.

When a ship is deleted for good, add its name to `fleet/retired`.
