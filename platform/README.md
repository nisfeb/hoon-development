# platform

`build.sh` builds the `dev` fleet set (`~pex`, port 8100, kernel `stock`): a fresh fake ship with `%grubbery` (pinned in `grubbery.ref`) and the `%unix` desk, saved as the set's `golden` snapshot. `fleet reset dev` returns to it, and `../bridge/u dev ...` inspects it.

## Prerequisites

- `fleet/kernels.conf` and `fleet/sets.conf` configured with the target set (copy from `fleet/*.example`).
- GitHub CLI (`gh`) authenticated with GitHub when building from the pinned `grubbery.ref` tarball (not needed when `GRUBBERY_SRC` is set).

## Building Other Sets

`PLATFORM_SET=<set> ./build.sh` builds another set the same way. A multi-ship set (such as `pair stock 8110 bus wes` in `fleet/sets.conf`) gets the platform on every ship: `fleet golden` boots and links all ships, then `build.sh` downloads grubbery once, installs `%grubbery` and `%unix` on each ship in turn, verifies each ship's compile report (`~/fleet/run/<ship>.build.log`), and saves one `golden` snapshot for the set. Each ship takes roughly 7 to 25 minutes, so a two-ship set takes about twice as long.

## Local Grubbery Development: `GRUBBERY_SRC`

`GRUBBERY_SRC=<checkout> PLATFORM_SET=<set> ./build.sh` copies `<checkout>/desk/` onto each stock ship instead of downloading the pin, so grubbery is installed once directly from the checkout under test. Everything else stays the same: `%unix` is installed, the compile report is checked, and the result is saved as `golden`. The closing status line names the checkout and its `git describe --always --dirty`.

The expected count of uncompiled files under `/code` still defaults to `grubbery.ref`'s third field. Override it with `GRUBBERY_BAD=<n>` when the checkout's expected count differs. `build.sh` refuses before booting anything if `<checkout>/desk/sys.kelvin` is missing.

## Snapshots and Rebuilding

`fleet golden` boots the bare ship first and snapshots it. `build.sh` immediately renames that archive to `bare.tar.zst`, so `golden.tar.zst` exists only after a complete build. If a build fails, `fleet reset dev` refuses because no golden exists, rather than restoring a bare ship without grubbery.

`build.sh` refuses to run while a golden snapshot or an existing pier for any ship in the set is present. To rebuild a set:

```sh
../fleet/fleet down dev
rm -rf ~/fleet/piers/pex ~/fleet/snaps/dev
./build.sh
```

(If you want to keep an archive of the old pier with `fleet archive`, remove its line from `fleet/sets.conf` temporarily before archiving, since `fleet archive` refuses piers referenced by an active set.)

## Pinned Grubbery and Compile Report Check

At the pinned commit (`900f7bb07fd2`, `nisfeb/grubbery` `dist/single-release`), every file under `/code` compiles cleanly, so `grubbery.ref`'s third field is `0`. The shell lives at `/apps/shell` (earlier pins from October 2026 kept it at `/apps/shell.shell` and had four uncompiled calendar/wallet mark files).

`build.sh` captures each ship's terminal into `~/fleet/run/<ship>.build.log` and fails if the last compile report there has any count other than `grubbery.ref`'s third field (no report counts as `0`). When bumping `grubbery.ref`, check any failures via `/grubbery/api/peek/code/<dir>/` and the compile report in the build log, then update `grubbery.ref` and this section.

## Known Risk: `vere` 4.6 Segfaults

During initial grubbery compilation on `vere` v4.6, `vere` occasionally exits with `SIGSEGV` (`SEGV_MAPERR`). The event log survives the crash. `build.sh` restarts a crashed ship from its event log and continues waiting (up to three restarts per wait), then confirms grubbery is running before saving `golden`.

If a running platform ship disappears from `fleet ls` later, `fleet up <set>` brings it back from its event log, and `fleet reset <set>` restores `golden`. To capture a core dump for debugging `vere`, start the fleet tmux server from a shell with `ulimit -c unlimited` and inspect crashes with `coredumpctl`.

## Checks

Run `./unit.sh` to verify `build.sh` in seconds with `fleet`, `u`, `tmux`, and the download stubbed (one-ship and two-ship flows, leftover-pier and compile-report refusals, `GRUBBERY_SRC`, and `GRUBBERY_BAD`). `../bridge/unit.sh` also tests `build.sh`'s `wait_for`, `dojo`, and compile-report parsing helpers.
