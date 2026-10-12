# Rollout report: auspex

Status: **done**. Branch `dev-platform` in the worktree
`~/software/personal/auspex-dev-platform` (nisfeb/auspex), unpushed, no
upstream. The main checkout `~/software/personal/auspex` was not touched
(still `master` at 768d965, release 18); only `git fetch` ran there,
which moved `origin/master` to c8e6b9f (release 19) and added
`origin/tweak/family-icon`. Nothing was pushed, merged, released or
deployed, and ~ricsul-bilwyt was not contacted.

## Standing rules followed

From `/project/auspex/status` and `/feedback/*`: a push to master is the
deploy (forge pull on ricsul), so nothing was pushed; never boot, kill
or restart the shared piers (~wex, ~feb; not touched, only this set's
own ~nep was booted, stopped and reset); grubbery launcher unchanged;
no AI attribution; Doom commit types, lines <= 72; nisfeb identity (the
repo already had nisfeb <business@nisfeb.com> locally).

## Base

`origin/master` c8e6b9f, "release: auspex 19". Lattice's status entry
still describes release 18 as current; origin is one release ahead
(2fd29c3 "auspex prints nothing while it is working").

## Fleet set

| | |
|---|---|
| set | `auspex` (`auspex  stock  8123  nep` appended to `fleet/sets.conf`) |
| ship | `~nep`, pier `~/fleet/piers/nep`, HTTP 8123, loopback 12324 |
| snapshots | `bare`, `golden` (grubbery eed73a6 + `%unix`, 421M), `compiled` (auspex 19 installed, weir approved, `%auspex-test` set up, 427M) |
| reset | `fleet reset auspex compiled`: 6.5 s |
| state | stopped (`fleet down auspex`) at the end |

`nep` was checked against the given list, lattice memory, `~/software`,
`~/fleet/piers` and the tmux windows; port 8123 was free.
Build: `PLATFORM_SET=auspex platform/build.sh`, about 7 minutes, exit 0.

## Installing auspex

New `scripts/dev-deploy.py <url> <jar> [--add] [--approve]`, adapted
from calendar's (mirror `code/` to `/auspex-dev/code`, stamp
`version.json`, `desks/add {name: auspex}`, approve-weir with the
instance's own `weir.json` as `granted`, permits reload). One fix was
auspex-specific: the first deploy made `nex/auspex/ui-app/manifest.json`
a `/json` grub, and the nexus BANGed with "missing import ...
manifest.json", since its `/<` wants `%mime`. Now only the desk-level
json files (bill, tile, version) are `/json`; everything else non-hoon
is `/mime`, and a grub made with another blot is deleted and remade.
Output is flushed so a log shows progress.

After approval: `bang` null, weir 6 poke, 1 read, 0 write roads;
`/apps/auspex` 200; `whoami` `{"ship":"~nep","caps":{"keys":true}}`:
the fake ship signs with its own keys, so no outside key or secret was
needed for anything here.

## Kit change (hoon-development, rollout-tooling)

`offline-test.py` could not build auspex's suites: every lib gets the
PRELUDE faces, and those (tarball, nexus, loader, fiberio, http-utils)
live on the ship's %grubbery, named in SHIP_FILES. It now reads
SHIP_FILES entries from that desk mounted on a fleet pier
(`$OFFLINE_DESK_<desk>` overrides; dev platform first), after the repo's
own lib/ and vendor/ and before %base, and accepts `face=name` PRELUDE
entries (auspex's `io=fiberio`). Configs without SHIP_FILES or `=` in
PRELUDE resolve as before. Regression: dev desk unix 38, unix-prop 24,
quiz 5 pass. README updated, including the kernel limit below.

## Tests

| run | result |
|---|---|
| offline (`scripts/offline-tests.sh`, new) | auspex-web 52 passed, 0 failed, 22 s |
| offline, the other three | not runnable: `auspex-chain`, `auspex-vectors`, `auspex-fibers` all build lib/auspex-chain, which uses `cric:crypto` from kelvin 408's zuse; vere 4.6's eval zuse lacks it (`-find.cric`). Loading the ship's lull and zuse from source fails too (lull needs hoon arms like `h136` that eval's hoon lacks). Ship-only. |
| ship (`hoon-test.sh ~/fleet/piers/nep`) | 202 passed (chain 120, web 52, vectors 15, fibers 15), 27 s |
| ship, `api-matrix.mjs` | every check passed (15), 32 s; then reset to compiled |
| `xship.mjs`, `hoon-mutate.py --live` | not run: need a second ship with auspex |

Both pure libs already have suites (auspex-chain, auspex-web), so no
new suites were written; the new part is that auspex-web runs offline.

## Commits

auspex, branch `dev-platform` (on c8e6b9f):

- 4992dfa bump: update the vendored hoon-test-kit, with offline-test.py
- 3618004 bump: the vendored kit at 31774e6, which reads SHIP_FILES offline
- 4898c71 test: run the auspex-web suite offline through vere eval
- 53f744d feat: dev-deploy.py installs code/ on a fake fleet ship
- 94ae1e8 docs: TESTING.md for the auspex fleet set

hoon-development, branch `rollout-tooling`:

- e3a6029 feat: add fleet set auspex (~nep, port 8123)
- 31774e6 feat: offline-test.py reads SHIP_FILES and face=name preludes
- the state line and this report (docs commit)

## For sneagan

- Review and push/merge `dev-platform` when you want it. `code/` is
  untouched, so it ships no new version.
- The shared checkout sits on `master` at release 18, one behind origin;
  left alone. Lattice's `/project/auspex/status` still says release 18.
- The two-ship gates (`xship.mjs`, `--live` mutation) need a second
  ship. build.sh builds only a set's first ship, so adding one means a
  second word in the sets.conf line plus installing auspex on it by
  hand (or teaching build.sh to do every ship). Your call whether
  foundation should carry them.
- Three of four suites cannot run offline until vere eval carries a
  kelvin 408 zuse (a newer vere), or the kit learns to compile the
  ship's hoon, lull and zuse, which is heavy. Ship runs take 27 s.
