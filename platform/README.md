# platform

`build.sh` builds the `dev` fleet set (~pex, port 8100, kernel `stock`): a fresh fake ship with grubbery, pinned in `grubbery.ref`, and the `%unix` desk, saved as the set's `golden` snapshot. `fleet reset dev` returns to it; `../bridge/u dev ...` looks inside.

`PLATFORM_SET=<set> build.sh` builds another set the same way. A set of several ships (`pair stock 8124 aaa bbb` in `fleet/sets.conf`) gets the platform on every ship: `fleet golden` boots and links them all, then build.sh installs grubbery and `%unix` on each in turn (one download for the set), checks each one's compile report (`~/fleet/run/<ship>.build.log`), and saves one golden for the set. Each ship takes the same 7 to 25 minutes, so a two-ship set takes about twice as long. A one-ship set builds exactly as before.

## Grubbery's own development: `GRUBBERY_SRC`

`GRUBBERY_SRC=<checkout> PLATFORM_SET=<set> build.sh` builds the set the same way, but copies `<checkout>/desk/` (a grubbery working tree, the code under test) onto each stock ship instead of downloading the pin, so grubbery is installed once, from that source, not on top of the pinned grubbery. Nothing else changes: `%unix` goes on, the compile report is checked and the result is the set's `golden`. The closing line names the checkout and its `git describe --always --dirty`. The expected count of files under /code that do not compile is still `grubbery.ref`'s third field; set `GRUBBERY_BAD=<n>` when the checkout's count differs (check the files first, as below). build.sh refuses before booting anything if `<checkout>/desk/sys.kelvin` is missing. Without `GRUBBERY_SRC` the build is exactly as before.

`unit.sh` checks build.sh with the fleet, u, tmux and the download stubbed: the one-ship sequence, every ship of a two-ship set getting both desks, the refusals (a leftover pier of any ship, a bad compile report on any ship), and `GRUBBERY_SRC` (no download, the checkout's desk in the pier, the same steps, a missing desk refused before boot) and `GRUBBERY_BAD`. It needs no ship and takes a few seconds; `../bridge/unit.sh` checks build.sh's wait and compile-report helpers.

## Snapshots

`fleet golden` boots the bare ship first and snapshots it; build.sh renames that snapshot to `bare.tar.zst` straight away, so `golden.tar.zst` exists only after a complete build. If a build fails, `fleet reset dev` refuses (there is no golden) instead of returning to a ship without grubbery. To rebuild, archive the pier (`fleet archive ~/fleet/piers/pex`) and delete `~/fleet/snaps/dev`; build.sh refuses while either is there.

## Files under /code that do not compile

At the pinned commit grubbery reports `grubbery: 4 files under /code did not compile` when it installs. They are:

| file | why |
| --- | --- |
| `/code/mar/calendar.hoon` | imports `/lib/calendar.hoon`, which the release does not ship |
| `/code/mar/calendar-cache.hoon` | the same missing `/lib/calendar.hoon` |
| `/code/lib/unv.hoon` | `-find.^fief`: uses the `fief` type, which this kernel's zuse does not have |
| `/code/mar/urb-wallet.hoon` | depends on `/lib/unv.hoon` |

They do not matter for the platform: no file in the namespace has a `calendar`, `calendar-cache` or `urb-wallet` mark, and nothing else imports `unv`. They only matter to someone who adds a calendar or an urb wallet. A file with one of those marks would be a boom (unreadable), and reading it with `u file` would crash spider like any missed scry.

build.sh copies the ship's terminal into `~/fleet/run/pex.build.log` and fails if the last compile report there has any other count than the third field of `grubbery.ref` (no report counts as 0). When a new pin changes the count, check the files in the explorer (`/grubbery/ball/code/<dir>?list=1` lists each `.hoon` file's build status; `?info=1` on the file gives the trace) and update `grubbery.ref` and this table.

## Known risk: vere 4.6 segfaults

On the build of 2026-10-11, vere v4.6 crashed with SIGSEGV (`SEGV_MAPERR`) right after grubbery's first compile of /code, and again at other points while building and stopping ~pex: `coredumpctl list` shows five vere crashes between 21:01 and 22:10 that evening, all `vere-v4.6-linux-x86_64`, at least one of them (22:10:46) the non-booting `vere pex --http-port 8100 --loom 32`. No core was kept ("Resource limits disable core dumping": the tmux server that runs the ships has a core size limit of 0), so there is no backtrace. To catch one, start the fleet tmux server from a shell with `ulimit -c unlimited` and read it with `coredumpctl info <pid>` / `coredumpctl debug <pid>`.

The event log survives the crash. build.sh restarts a crashed ship and keeps waiting, at most three times per wait, and checks grubbery is running before it saves the golden.

On 2026-10-11, after that build, `fleet reset dev` restored the golden in 6 s and the ship came back with no crash: `u dev 'our'` printed `~pex`, grubbery was running and `%unix` had `lib/unix.hoon`.

The crash is in vere, not in grubbery or the platform scripts; a vere newer than 4.6 may not have it. Until then, treat a ~pex that disappears from `fleet ls` as this crash: `fleet up dev` brings it back from its event log, and `fleet reset dev` returns to the golden.
