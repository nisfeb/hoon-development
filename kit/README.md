# hoon-test-kit

Run a Hoon app's unit suites on a running fake ship **in seconds, with no dojo**, iterate offline through `vere eval`, and check with mutation testing that your suites actually catch breaks.

- `hoon-test.sh`: syncs the libs under test, their tests, and fixtures into a dedicated test desk, commits it, runs every `test-` arm over the pier's `conn.sock`, and prints each test's verdict (with expected and actual on failure) on stdout. On a 156-test suite, a run takes about 7 s compared to roughly two minutes for committing the full app desk.
- `grubbery_clay.py`: for a grubbery app, translates grubbery imports (`/<`, `/&`) into Clay imports on the way to the test desk so libs written for grubbery's builder test unchanged.
- `offline-test.py`: runs a test suite's `test-` arms directly through `vere eval` with no ship, in seconds. Use it as the fast inner loop and keep `hoon-test.sh` on a ship as the final verdict.
- `hoon-mutate.py`: breaks one thing at a time in the libs under test (a boundary, a guard condition, a branch, an equality, or a flag), reruns the suites, and reports every break that no test caught.
- `ship-cookie.sh`: logs into a running ship's HTTP server over `conn.sock` without touching the dojo or printing `+code`.
- `hoon/fiber-test.hoon`: unit-test harness for driving grubbery nexus fibers through `+on-file` without a live ship.

Read [PLAYBOOK.md](PLAYBOOK.md) before the first run on a new app. It documents the rollout order, survivor triage rules, crash-loop checks, and known traps.

## Requirements

A running fake ship (for on-ship runs and mutation), and on the host: `bash`, `python3`, `socat`, `rsync`, `perl`, and a `vere` binary. The kit uses `vere` for `eval --jam/--cue` framing (and for `offline-test.py`). Set `VERE=<path>`; otherwise `hoon-test.sh` and `ship-cookie.sh` pick the newest `vere-*-linux-x86_64` next to the pier or in `~/software`, and `offline-test.py` checks `~/software/vere-*-linux-x86_64`.

## Installing It in an App

Vendor the kit into the app repo, write `hoon-test.conf`, and create the test desk once per ship:

```sh
# from the app repo root (set HD to your hoon-development checkout)
rsync -a --delete --exclude .git "$HD/kit/" scripts/hoon-test-kit/
git -C "$HD" rev-parse --short HEAD > scripts/hoon-test-kit/.kit-version
cp scripts/hoon-test-kit/hoon-test.conf.example hoon-test.conf   # then edit it
```

Rerun the first two commands to update, then commit the vendored copy. Vendoring keeps an app's test runner pinned to a known revision.

Then, once per test ship, create and mount the test desk in its dojo:

```hoon
|new-desk %<app>-test
|mount %<app>-test
```

And run setup from the app repo:

```sh
scripts/hoon-test-kit/hoon-test.sh <pier> setup
```

`setup` copies `lib/test.hoon` and the configured `MARKS` from the ship's own `%base` so they always match its kelvin. It skips existing files and is safe to rerun.

## `hoon-test.conf`

Place `hoon-test.conf` at the app repo root. Both `bash` and `python3` parse it, so keep it to plain `KEY="value"` lines. Paths are relative to the config file.

| Key | Meaning |
|---|---|
| `DESK` | Dedicated test desk name (for example `myapp-test`). Never use the app's own desk. |
| `LIBS` | Space-separated libs under test, each `src` or `src=dest`. Without `=dest`, a lib lands at `lib/<name>.hoon` (or at its path under `CODE` when `DIALECT=grubbery`). `hoon-mutate.py` mutates these files. Include any local libs they import. |
| `DIALECT` | `clay` (default), or `grubbery` for a desk built by grubbery (libs are translated automatically). |
| `CODE` | Grubbery only: root of the code tree in the repo (for example `code`), which `/lib/...` imports are relative to. |
| `PRELUDE` | Grubbery only: faces grubbery places in every lib's subject (for example `tarball`). Each becomes a `/+` import at the top of translated libs; provide each via `FILES` or `SHIP_FILES`. |
| `SHIP_FILES` | Optional `desk:path` entries (for example `grubbery:lib/nexus.hoon`) copied from that desk on the ship at setup and refreshed whenever the ship's copy changes. |
| `TESTS` | Directory whose `*.hoon` files land in `tests/lib/` on the test desk. |
| `FILES` | Optional fixtures or extra files, landing at the same path or moved with `src=dest` (for example `desk/sur/x.hoon=sur/x.hoon`). An entry placed under `tests/lib/` runs alongside `TESTS` suites (useful for agent suites kept outside `TESTS`). |
| `MARKS` | Marks copied from `%base` at setup. Defaults to `json mime` (a `/*` import of a JSON file requires both). |

The kit searches the current directory and parent directories for `hoon-test.conf`. Set `HOON_TEST_CONF=<path>` to select a different config file.

## Running On-Ship Suites and Mutation Checks

```sh
scripts/hoon-test-kit/hoon-test.sh <pier>                             # every suite
scripts/hoon-test-kit/hoon-test.sh <pier> <suite> ...                 # by test file name, no .hoon
NOSYNC=1 scripts/hoon-test-kit/hoon-test.sh <pier>                    # commit the mount as it stands

scripts/hoon-test-kit/hoon-mutate.py <pier> --list                    # size a run first
scripts/hoon-test-kit/hoon-mutate.py <pier>                           # default ops: boundary,conjunct
scripts/hoon-test-kit/hoon-mutate.py <pier> --ops wide                # only wide &( |( conditions
scripts/hoon-test-kit/hoon-mutate.py <pier> --ops branch,equal,flag
scripts/hoon-test-kit/hoon-mutate.py <pier> --only arm-a,arm-b        # recheck fixed arms
scripts/hoon-test-kit/hoon-mutate.py <pier> --since main              # only arms touched by git diff main
scripts/hoon-test-kit/hoon-mutate.py <pier> --live --only <arms>      # judge via live deploy/check
```

`--since <rev>` restricts mutants to arms touched by `git diff <rev>` in the configured `LIBS`, keeping mutation passes fast on large libraries.

`hoon-test.sh` exit codes:

| Code | Meaning |
|---|---|
| `0` | Every test passed |
| `1` | One or more tests failed or crashed (`FAILED`/`CRASHED` lines show expected and actual) |
| `2` | Nothing ran, a config error occurred, or a suite on disk was missing from the report |
| `3` | A lib failed to build (named in output; the compiler error itself is only on the ship's terminal because Clay slogs it and returns `~`) |
| `4` | The ship did not answer (never treat this as a test verdict) |

Useful environment variables:

| Variable | Default | Purpose |
|---|---|---|
| `VERE` | auto-detected | Path to the `vere` binary |
| `HOON_TEST_CONF` | nearest `hoon-test.conf` | Override config file path |
| `T` | `600` | `socat` idle timeout in seconds for `conn.sock` calls |
| `TEST_T` | `$T` | `socat` timeout for the test execution call |
| `NOSYNC` | unset | Set to `1` to skip rsync and commit the test desk mount as-is |
| `MUTANT_T` | `120` | Seconds a mutant may run before counting as a spin timeout |
| `DOJO_PANE` | unset | tmux pane target where `hoon-mutate.py` sends `^C` to interrupt a spinning mutant |

`hoon-mutate.py` takes roughly 10 s and one commit per mutant (longer for large libs or busy hosts), and every commit consumes loom. Always size a run with `--list` first and run long passes on a dedicated ship (see [PLAYBOOK.md](PLAYBOOK.md), "Look after the ship").

## Offline Testing (`offline-test.py`)

```sh
python3 scripts/hoon-test-kit/offline-test.py tests/lib/<suite>.hoon [arm ...]
```

`offline-test.py` splices imports and runs a suite's `test-` arms (or named arms) through `vere eval` without a running ship. It covers pure libs and in-process `test-agent` suites (no Clay, scries, or live agents), so use it as your fast inner loop and keep `hoon-test.sh` on a ship as the final verdict.

Run it from the app repo root (or pass `HOON_TEST_CONF=<path>`). It resolves each `/+` and `/-` import in order:

1. `OFFLINE_LIB_<name>=<path>` override (dashes replaced with underscores, for `/+` imports).
2. `hoon-test.conf`'s `FILES` (`src=lib/<name>.hoon` for `/+`, `src=sur/<name>.hoon` for `/-`; `/+` ignores entries placed under `sur/`, `app/`, `mar/`, `ted/`, or `gen/`) and `LIBS`.
3. Local `./lib/<name>.hoon`, `./lib/a/b.hoon` (for `a-b`), the same paths under `CODE`, and `./vendor/<name>.hoon` (or `sur/` for `/-`).
4. `SHIP_FILES` entries from a mounted fleet desk (`$OFFLINE_DESK_<desk>`, otherwise `~/fleet/piers/*/<desk>`, preferring the `dev` platform pier `pex`).
5. A mounted `%base` desk (`$BASE_DIR`, otherwise `~/fleet/piers/*/base`, preferring `pex`) for `lib/test.hoon` and stock libraries.

It follows transitive imports inside libs (building each lib once) and parses files as Ford does (a sequence of expressions composed with `=~`). A `/=  face  /app/x` builds that file from a `FILES` entry at `app/x.hoon`, `./app/x.hoon`, or the same path under `CODE`, which supports in-process `test-agent` suites and grubbery nexus suites. With `DIALECT=grubbery`, it reads `/<` imports under `CODE` (binding non-`.hoon` assets such as `.svg` as `mime`), binds `/&` directories as `(axal (map @ta mime))`, and adds each `PRELUDE` face to every lib's subject.

Limitations: `vere eval` uses its own bundled `hoon`, `lull`, and `zuse`, so libs depending on newer kernel arms fail offline with `-find.<arm>` and must run on a ship. Very large nexuses or hundreds of `/&` asset files can also be slow to compile in `vere eval` and are better run on a ship.

## A Grubbery App

Grubbery builds a desk's code itself with imports that differ from Clay's. When `DIALECT=grubbery` is set, `grubbery_clay.py` translates them on the way to the test desk:

| Grubbery import | Translated on test desk |
|---|---|
| `/<  face  /lib/a/b.hoon` | `/+  face=a-b` (Ford resolves `lib/a/b.hoon`) |
| `/<  *  /lib/a.hoon` | `/+  *a` |
| `/&  face  /lib/dir/` | One `/*  face-N  %mime  /lib/dir/<file>/<ext>` per file, binding `face` to `(axal (map @ta mime))`, with files copied along |
| `/&  face  /lib/x/f.txt` | `/*  face  %mime  /lib/x/f/txt` |
| `/<  face  ui/app.js` (relative) | Resolved against the importing file's directory (`./`, `../`): `.hoon` as above, non-`.hoon` as `/*  face  %mime  /<path>` with its extension's mark in `MARKS` |

Unsupported runes (`/$`, `/%`), relative `/&`, and paths climbing outside `CODE` are refused explicitly rather than guessed. Set `DIALECT=grubbery`, `CODE`, `PRELUDE`, and any needed `SHIP_FILES` in `hoon-test.conf`. A `/&` directory of text files needs their marks listed in `MARKS` (for example `MARKS="json mime txt txt-diff"`). The first build of a lib with hundreds of `/*` imports can take a minute or more; subsequent runs reuse Clay's build cache.

## Driving a Nexus's Fibers

`hoon/fiber-test.hoon` runs a grubbery fiber inside a unit test. Add it to `FILES` (`scripts/hoon-test-kit/hoon/fiber-test.hoon=lib/fiber-test.hoon`), put the nexus file in `LIBS`, and add grubbery's runtime libs to `SHIP_FILES` and `PRELUDE`. Start a grub's fiber through the nexus's `+on-file` and inspect the recorded darts:

```hoon
/+  *test, ft=fiber-test, tarball
/=  app  /nex/myapp/app
=/  t  %^  run:ft  a-world:ft
         ((on-file:app [/ui/requests %r1] *blot:tarball) ~)
       (request:ft ~zod & %'POST' '/apps/myapp/api/x' '{"a":1}')
(expect-eq !>([200 '{"ok":true}']) !>((status:ft t)))
```

`+run` steps the fiber like the runtime, answers `bowl.sig` reads (`now`, `our`, entropy), pokes, and makes, and records every dart. It stops with `%done`, `%fail`, or `%wait` on effects only the test can supply (peeks, keens, timers). `+feed` delivers a follow-up input, and `+answer-peek` answers the last peek with a view (`[%none ~]` for a missing grub). `+run-behind` delivers a real input before the start kick (reproducing grubbery reload behavior, see crash-loop rule 9 in `PLAYBOOK.md`), and every step executes under `mule` so crashes become `%fail`.

The `world` record configures the clock, ship, `refuse` (road prefixes a weir vetoes with `%veto`), and `nack` (poke marks refused on consumption), letting unit tests verify crash-parking without a ship. `+pokes` extracts pokes by mark, `+responses` extracts HTTP responses, and `+status` returns a request's single response. Always enter through `+on-file`, since the nexus product is cast to `nexus:nexus` and hides internal arms.

## Mutating Live Flows (`--live`)

For fiber control flow that only a running app exercises, `hoon-mutate.py --live` deploys each mutant to a dev ship and judges it with your live checks, configured in `hoon-test.conf`:

| Key | Meaning |
|---|---|
| `LIVE_DEPLOY` | Command that deploys `$LIVE_FILE` (raw source) as `$LIVE_SRC` (repo path). Exit `0` built, `3` failed to build, anything else stops the run. |
| `LIVE_CHECK` | Command that exercises the app. Exit `0` all passed (mutant `SURVIVED`), `1` check failed (`killed`), anything else stops the run. |

Both commands run from the repo root. Clean files are redeployed when the run finishes or on `^C`. Because each live mutant takes roughly a minute or more, combine `--live` with `--only <arms>`.

## Logging In Without a Dojo

```sh
scripts/hoon-test-kit/ship-cookie.sh <pier> <base-url> <cookie-jar>
```

Reads `+code` over `conn.sock`, posts it via stdin to `<base-url>/~/login`, and writes a mode-600 curl cookie jar. `+code` is never printed or passed in argv. The script refuses if `<base-url>` answers as a different ship.

## Agent Skill

`skill/hoon-test-kit/SKILL.md` teaches coding agents how to use the kit. Install it globally (for example for Claude Code) by symlinking from your `hoon-development` checkout:

```sh
ln -s <path-to-hoon-development>/kit/skill/hoon-test-kit ~/.claude/skills/hoon-test-kit
```
