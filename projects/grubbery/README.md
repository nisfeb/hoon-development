# Grubbery External Test Harness

Run grubbery's own Hoon suites (`desk/tests`), shell library suites, on-ship sync checks, and browser smoke tests from outside the grubbery repository so the grubbery checkout carries no extra test tooling. Set `GRUBBERY=<path-to-grubbery-checkout>` on every command (otherwise `test.sh` and `ship-sync.sh` default to `~/software/groundwire/grubbery`, and `release-gate.sh` defaults to `~/software/personal/grubbery`). Nothing is written into the grubbery checkout.

```sh
P=<path-to-hoon-development>
F=$P/fleet/fleet
U=$P/bridge/u
G=$P/projects/grubbery
```

## Offline Hoon Suites (No Ship)

```sh
GRUBBERY=<checkout> $G/test.sh offline              # all suites in desk/tests/*.hoon, ~25 s
GRUBBERY=<checkout> $G/test.sh offline tarball      # one suite (file name without .hoon)
```

Suites run in parallel through `vere eval` (`kit/offline-test.py`), resolving `/+` imports under the checkout's `desk/lib` (`CODE=desk` in `hoon-test.conf`). `desk/tests/lib/quiz.hoon` is not included because it imports `lattice-quiz`, which grubbery's desk does not ship.

## On a Fleet Ship

Configure a `grubbery` set in `fleet/sets.conf` (for example `grubbery stock 8135 mun`) built directly from a grubbery checkout with `GRUBBERY_SRC`, with `%grubbery-test` set up and saved as the `compiled` snapshot:

```sh
$F reset grubbery compiled                               # ~6 s
GRUBBERY=<checkout> $G/test.sh ship ~/fleet/piers/mun    # run desk/tests on %grubbery-test
GRUBBERY=<checkout> $G/test.sh ship ~/fleet/piers/mun build   # one suite
$F down grubbery                                         # stop when done
```

`test.sh ship` syncs the libs and `desk/tests/*.hoon` from your checkout onto `%grubbery-test` and runs every `test-` arm over `conn.sock`.

To test HTTP routes and live ball behavior against your checkout, sync `desk/` onto the ship's installed `%grubbery` desk:

```sh
GRUBBERY=<checkout> $G/ship-sync.sh ~/fleet/piers/mun    # rsync desk/, commit over conn.sock
```

A single-file lib change takes roughly 100 s; a change under `gub/` rebuilds the ball and HTTP does not answer until compilation finishes. Filenames with uppercase letters (which Clay rejects) are excluded automatically. `$F reset grubbery compiled` undoes a sync.

To rebuild the `grubbery` fleet set from a different checkout:

```sh
$F down grubbery
rm -rf ~/fleet/piers/mun ~/fleet/snaps/grubbery
GRUBBERY_SRC=<checkout> PLATFORM_SET=grubbery $P/platform/build.sh
```

## Pre-Release Gate (Full Automated Check)

```sh
$G/release-gate.sh --install-browser                              # once per machine (~/.cache/grubbery-playwright)
GRUBBERY=<checkout> $G/release-gate.sh ~/fleet/piers/mun http://localhost:8135
```

Runs all 7 automated gates and exits non-zero on any failure or missing prerequisite:

1. Offline grubbery Hoon suites (`desk/tests/*.hoon`).
2. Shell library Hoon suites (`desk/gub/lib/tests/*.hoon`).
3. JavaScript syntax checks (`node --check`) across shell UI scripts.
4. Exact-commit ship sync, HTTP readiness, authenticated 200 checks across shell routes, and unauthenticated 403/307 checks on helper endpoints.
5. Zero shell/helper compile failures in bins and zero non-legacy shell bangs.
6. On-ship `%grubbery-test` Hoon suites (requires `%grubbery-test` to be mounted).
7. Headless Chromium smoke test (`browser-smoke.mjs`) via Playwright covering login, launcher chrome, theme toggle, modals, command bar, and mobile/desktop layouts.

Note: older October 2026 commits (such as `eed73a6`) had three pre-existing stale test failures (`build/test-build-all-no-key-for-failed-build`, `build/test-build-all-key-appears-after-fix`, and `tarball/test-dap-exists-after-delete`). Current `dist/single-release` checkouts are expected to pass all 7 gates cleanly.

## Looking Inside

```sh
$U grubbery 'our'
$U grubbery kids /code/mar
$U grubbery tree /code/man
$U grubbery file /code/man/explorer/readme.md
```

A raw `.^` scry that misses crashes spider on the ship. Check paths with `%cu`, `%gu`, or `kids` first (see [../../bridge/README.md](../../bridge/README.md)).
