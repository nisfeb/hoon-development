# grubbery's tests, kept outside grubbery

grubbery's own Hoon suites (`desk/tests`) run from here against any grubbery checkout, so the grubbery repo carries no test tooling and no fork branch to rebase. `GRUBBERY` names the checkout; it defaults to `~/software/groundwire/grubbery`. Nothing is written into the checkout.

```sh
P=~/software/personal/hoon-development
F=$P/fleet/fleet
U=$P/bridge/u
G=$P/projects/grubbery
```

## Offline (no ship)

```sh
$G/test.sh offline              # 8 suites, 426 tests, ~25 s
$G/test.sh offline tarball      # one suite (file name, no .hoon)
GRUBBERY=~/src/grubbery-branch $G/test.sh offline
```

The suites run through `vere eval` (`kit/offline-test.py`), with `/+` imports resolved under the checkout's `desk/lib` (`CODE=desk` in `hoon-test.conf`). `desk/tests/lib/quiz.hoon` is not run: it imports `lattice-quiz`, which grubbery's desk does not ship.

## On a ship

Set `grubbery` (`~mun`, HTTP 8135) runs grubbery built from a checkout's `desk/` on a stock fake ship, not the platform's pinned grubbery. Its `compiled` snapshot has `%grubbery-test` set up.

```sh
$F reset grubbery compiled                   # ~6 s
$G/test.sh ship ~/fleet/piers/mun            # 426 tests, ~11 s
$G/test.sh ship ~/fleet/piers/mun build      # one suite
$F down grubbery                             # when done
```

The kit copies the libs the suites import and `desk/tests/*.hoon` onto `%grubbery-test` and runs every `test-` arm. These test the libs as they are in the checkout, so they need no sync.

To run the ship's installed `%grubbery` from a checkout (for HTTP checks), sync it:

```sh
$G/ship-sync.sh ~/fleet/piers/mun            # rsync desk/, commit over conn.sock
```

A one-file lib change took about 100 s; a change under `gub/` rebuilds the ball and HTTP does not answer until it is done. Names clay cannot hold (upper case) are left out. `$F reset grubbery compiled` undoes a sync.

To rebuild the set from another checkout:

```sh
$F archive ~/fleet/piers/mun && rm -r ~/fleet/snaps/grubbery
GRUBBERY_SRC=<checkout> PLATFORM_SET=grubbery $P/platform/build.sh
```

## Known failures

At nisfeb/grubbery dist/single-release eed73a6 (the same test files as gwbtc/grubbery develop), offline and on the ship:

- `build/test-build-all-no-key-for-failed-build` and `build/test-build-all-key-appears-after-fix`: `build-all` now gives a file that fails to compile a key; the tests expect none.
- `tarball/test-dap-exists-after-delete`: the expected lump literal predates the `gain` and `bang` fields.

`tools/imports-resolve.py desk` (in the checkout) reports 6 unresolved imports: the two calendar marks' `/lib/calendar.hoon` and four `gub/lib/docs-bundle/tools/*` importing a missing `/lib/docs-mirror.hoon`.

## Looking inside

```sh
$U grubbery 'our'
$U grubbery kids /code/mar
$U grubbery tree /code/man
$U grubbery file /code/man/explorer/readme.md
```

A raw `.^` that misses crashes spider on the ship; check a path with `%cu`, `%gu` or `kids` first (`../../bridge/README.md`).
