# Rollout report: lattice

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/lattice-dev-platform` (nisfeb/lattice), unpushed. The
main checkout `~/software/personal/lattice` was not touched (still `main`,
870d1a4). Nothing was pushed or merged, and ~ricsul-bilwyt was not contacted.

## Fleet set

| | |
|---|---|
| set | `lattice-dev` (`lattice-dev  stock  8120  mec` appended to `fleet/sets.conf`) |
| ship | `~mec`, pier `~/fleet/piers/mec`, HTTP 8120, loopback ames 12324 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`), `compiled` (lattice installed and approved, `%lattice-test` set up) |
| reset | `fleet reset lattice-dev compiled`: 6.5 s |

The name `lattice` was already taken by the ~tyr harness set, hence
`lattice-dev`. `mec` was checked against the used list, `~/software`,
`~/fleet/piers` and lattice memory (beast uses hec and nym; also avoided pax,
which has a directory in `~/software`). Port 8120 was free.

Build: `PLATFORM_SET=lattice-dev platform/build.sh`, about 10 minutes. Vere
segfaulted once after grubbery's first compile, as expected; the script
restarted it and finished with exit 0 and the expected 4 uncompiled files.

## Installing lattice

There was no install script in the repo. Lattice memory described the method
(the pyl, dem and ryc ships on beast, with scripts that lived in scratchpads
and are not on this machine): mirror `code/` into a ball directory and make
a desk follow it. The platform's shell has no stock desks (sync-defaults never
ran), so the desk was made with `POST /apps/grubbery/desks/add {name: lattice,
code: /lattice-dev/code}`. That puts lattice at
`/apps/shell.shell/desks/lattice.desk`, the same path as on ricsul.

New `scripts/dev-deploy.py <url> <jar> [--add]` does this: explorer
create-folder / create-file (blot `/hoon`, `/json`, else `/mime` so `/<`
imports of js, html and svg build) / write-text, only for files that differ,
then stamps `version.json` as `"<version>-dev-<unix time>"` so the desk pulls.
It refuses any non-localhost URL. First deploy: 79 files in 2 min 55 s; a
no-change redeploy 32 s, and the desk picked up the new version.

Approval: at grubbery eed73a6, `approve-weir` without `granted` grants an
empty weir (granted defaults to `{}`, which replaces the whole weir). Posting
the instance's own `weir.json` as `granted`, then `/apps/grubbery/permits/reload`,
gave the full weir; the instance shows `bang: null`.

On first start lattice tried `|install ~dister-nomryg-nilref %obelisk`; a
fake ship cannot reach it, it stays pending, and nothing needs it.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, vere eval) | 258 passed, 0 failed, 12 suites, 39 s |
| offline, lattice-sign | does not build: `-find.cric`; vere eval's zuse has no `cric:crypto`. Ship-only, excluded by the wrapper |
| ship (`hoon-test.sh ~/fleet/piers/mec`) | 268 passed (all 13 suites), 16 s first run, 5 s after `reset compiled` |
| ship, `scripts/api-matrix.sh` | PASSED, 182 checks, 3 min 50 s (then reset to compiled) |
| routes after deploy | `/apps/lattice`, `/page-tree`, `/icon.svg` 200 |

Every pure lib in `hoon-test.conf` already had a suite, so no new suites were
written; the new part is that they now run offline.

## Commits

lattice, branch `dev-platform`:

- fa1c8f5 bump: update the vendored hoon-test-kit, with offline-test.py
- 8cef3bd test: run the Hoon suites offline through vere eval
- 6a91618 feat: dev-deploy.py installs code/ on a fake fleet ship
- 096ccc7 docs: TESTING.md for the lattice-dev fleet set

(The first was committed as `chore:` and reworded to `bump:` before anything
else was built on it.)

hoon-development, branch `rollout-tooling`:

- 8e83343 feat: add fleet set lattice-dev (~mec, port 8120)
- the state line and this report (docs commit)

## For sneagan

- Review and push/merge `dev-platform` when you want it. Its changes are
  scripts, the vendored kit and docs; `code/` is untouched, so merging it
  ships no new desk version, but pushing to main still triggers ricsul's
  forge poll.
- The kit's `hoon-test.sh` finds vere beside the pier; fleet piers have none,
  so `VERE=` must be set. A fleet-aware default in the kit would remove that
  step for every project.
- Repo-local identity was set with `git config` in the worktree, which writes
  the shared `.git/config`, so the main checkout now has the same identity
  (nisfeb <business@nisfeb.com>).
