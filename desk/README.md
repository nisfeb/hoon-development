# %unix (`dojo-unix`)

Unix text tools as Hoon gates, for dojo pipelines. A bash pipe reads left to right; here the gates nest with dojo's `_` and read right to left:

```hoon
=unix -build-file %/lib/unix/hoon
&tang _show:unix _(grep:unix "test") _body:unix +https://example.com      ::  curl url | grep test
_freq:unix _(cut:unix " " 1) _body:unix +https://...                      ::  cut -d' ' -f1 | sort | uniq -c | sort -rn
```

Any text source works through an adapter:

```hoon
_(grep:unix "TODO") _lines:unix .^(@t %cx /===/app/dojo/hoon)             ::  grep TODO file
_jq:unix _body:unix +https://api.example.com/x.json                       ::  curl ... | jq .
```

Bind frequently used gates to drop the `:unix` suffix: `=grep grep:unix`.

End a pipeline with `&tang _show:unix` to print one line per line. Without it, dojo prints the list as a single `<|a b c|>`.

| Gate | Bash equivalent | Gate | Bash equivalent |
|---|---|---|---|
| `lines` / `text` | cord / tape to lines | `mime` | `mime` to lines |
| `body` | `curl` output to lines | `jq` | `jq .` (keys sorted) |
| `show` | print one per line, with `&tang` | | |
| `uniqc` | `uniq -c` | | |
| `grep "p"` | `grep p` | `cut "," 2` | `cut -d, -f2` |
| `grepv "p"` | `grep -v p` | `sed "a" "b"` | `sed 's/a/b/g'` (literal) |
| `grepi "p"` | `grep -i p` | `trim` | strip edge whitespace |
| `head 5` / `tail 5` | `head -5` / `tail -5` | `nl` | `cat -n` |
| `wc` | `wc -l` | `freq` | `sort \| uniq -c \| sort -rn` |
| `sort` / `rev` | `sort` / `tac` | `sum` | add up numeric lines |
| `uniq` | `uniq` | `json-get /a/0` | `jq .a[0]` |
| `match (jest 'v')` | `grep -E` with a Hoon rule | `split ","` | `tr , '\n'` |
| `paste ", "` | `paste -sd', '` | `column` | `column -t` |
| `diff [a b]` | `diff` (`-3 x`, `+3 y`) | `comm [a b]` | `comm` (`- x`, `+ y`, `= z`) |
| `join "," [a b]` | `join -t,` | | |

The last three take two inputs as a dojo cell: `_diff:unix [(lines:unix .^(@t %cx /=base=/app/dojo/hoon)) (lines:unix .^(@t %cx /=base=/app/hood/hoon))]`.

Counted lines (`nl`, `uniqc`, `freq`) format as `"<n> <line>"`. `sum` reads plain unsigned digits only (`1.000`, `-1`, and `3.5` count as `0`).

## Install

As a desk from a publishing ship:

```hoon
|install ~<publisher> %unix
=unix -build-file /=unix=/lib/unix/hoon
```

To install or publish `%unix` on your own ship, run `|new-desk %unix` and `|mount %unix` (plus `|mount %base` so `make-desk.sh` can copy your ship's kelvin and marks), then:

```sh
scripts/make-desk.sh <pier>     # copies lib/unix.hoon plus kelvin and marks from %base
```

Then run `|commit %unix` (and `|public %unix` if publishing). To skip the desk altogether, copy `lib/unix.hoon` into `<pier>/base/lib/`, run `|commit %base`, and load it with `=unix -build-file %/lib/unix/hoon`. (`/+  unix` also works, though dojo stores imports under `lib`, making the gates `grep:unix:lib`.)

## Tests

Configured for [hoon-test-kit](scripts/hoon-test-kit/README.md) with test desk `%unix-test` in `hoon-test.conf` (67 tests total):

- `tests/lib/unix.hoon`: 38 example tests covering one rule each, boundaries from both sides, and each `?|` clause alone.
- `tests/lib/unix-prop.hoon`: 24 `%quiz` properties over fuzzed inputs from `lib/unix-fuzz.hoon` (pools of the bytes each gate branches on), checking totality, `grep`/`grepv` partition, `head`/`tail` split, `sort`/`uniq` invariants, `uniqc`/`nl` round-trips, `cut` rejoin, `sed` inversion, `trim`, `freq`, `sum`, `json-get`, adapter newline round-trips, `jq` preservation, `match`/`grep` agreement, `split`/`paste`, `column` alignment, `diff` shortest edit, `comm` three-way split, and `join` pair counts.
- `tests/lib/quiz.hoon`: 5 smoke tests for the vendored `%quiz` library.

```sh
scripts/hoon-test-kit/hoon-test.sh <pier>                       # 67 tests, ~8 s on a ship
python3 scripts/hoon-test-kit/offline-test.py tests/lib/unix.hoon
python3 scripts/hoon-test-kit/offline-test.py tests/lib/unix-prop.hoon
```

`offline-test.py` is the fast inner loop, and `hoon-test.sh` on a ship is the final verdict.

## Verification Notes (2026-10-11)

Bugs caught by the test suites and pinned with regression tests:

- `grep ""` matched nothing because `+find` never matches an empty needle, whereas bash matches every line (caught by example tests).
- `diff` printed multi-line hunks backwards because `+lusk` builds chunks by prepending (caught by example tests).
- `json-get` crashed stepping into `null` (`/n/x`) because JSON `null` is atom `~` and `-.j` bails on an atom (caught by the totality property).

Mutation results:

- Kit (`hoon-mutate.py`, all five operators) on the core gates: 25 mutants, 22 killed, 2 no-build (`+runs` `&(` and `?:` breaking `?=` narrowing), 1 equivalent survivor (`+freq` `gth`->`gte` behind `?. =(n.a n.b)`).
- Offline (`scripts/offline-mutate.py`, list and arithmetic swaps): 26 mutants, 25 killed, 1 OOM crash (`+split` `slag`->`scag` never shrinking input).
- Adapters and `jq`: kit 2 of 2 killed; offline printer swaps 33 killed, 2 no-build, 0 survivors.
- `match`, `split`, `paste`, `column`, `diff`, `comm`, `join`: kit 11 of 12 killed, 1 no-build (`+diff` `?:` after `?=`); offline 54 killed, 3 no-build, 1 survivor (`+found`'s unused column counter, which was deleted).

Desk distribution was verified by publishing `%unix` from one fake ship and installing it on a second fake ship via `|install ~<publisher> %unix`.
