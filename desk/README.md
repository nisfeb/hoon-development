# dojo-unix

Unix text tools as Hoon gates, for dojo pipelines. A bash pipe reads left
to right; here the gates nest with dojo's `_` and read right to left:

```
=unix -build-file %/lib/unix/hoon
&tang _show:unix _(grep:unix "test") _body:unix +https://example.com      ::  curl url | grep test
_freq:unix _(cut:unix " " 1) _body:unix +https://...       ::  cut -d' ' -f1 | sort | uniq -c | sort -rn
```

Any text source works through an adapter:

```
_(grep:unix "TODO") _lines:unix .^(@t %cx /===/app/dojo/hoon)   ::  grep TODO file
_jq:unix _body:unix +https://api.example.com/x.json             ::  curl ... | jq .
```

Bind the ones you use to drop the `:unix`: `=grep grep:unix`.

End a pipe with `&tang _show:unix` to print one line per line; without
it, dojo prints the lines as one `<|a b c|>`.

| gate | bash | gate | bash |
|---|---|---|---|
| `lines` / `text` | cord / tape to lines | `mime` | a `mime` to lines |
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

The last three take two inputs as a dojo tuple:
`_diff:unix [(lines:unix .^(@t %cx /=base=/app/dojo/hoon)) (lines:unix .^(@t %cx /=base=/app/hood/hoon))]`.

Counted lines (`nl`, `uniqc`, `freq`) are `"<n> <line>"`. `sum` reads
plain digits only (`1.000`, `-1`, `3.5` count as 0).

## Install

As a desk, from a ship that publishes it:

```
|install ~<publisher> %unix
=unix -build-file /=unix=/lib/unix/hoon
```

To publish it from your own ship: `|new-desk %unix`, `|mount %unix`, then

```sh
scripts/make-desk.sh <pier>     # lib, plus kelvin and marks from that ship's %base
```

and `|commit %unix`, `|public %unix`. Or skip the desk: copy
`lib/unix.hoon` into `<pier>/base/lib/`, `|commit %base`, and load it
with `=unix -build-file %/lib/unix/hoon`. (`/+  unix` works too, but
dojo keeps imports in a variable named `lib`, so the gates are then
`grep:unix:lib`.)

## Tests

On the [hoon-test-kit](scripts/hoon-test-kit/README.md) layout: test desk
`%unix-test`, config in `hoon-test.conf`.

- `tests/lib/unix.hoon`: 38 example tests, one rule each, boundaries from
  both sides, each `?|` clause alone.
- `tests/lib/unix-prop.hoon`: 24 `%quiz` properties over fuzzed input
  from `lib/unix-fuzz.hoon` (pools of the bytes each gate branches on):
  totality of every gate, grep/grep -v partition, head/tail split, sort
  and uniq invariants, uniq -c and nl round-trips, cut rejoin, sed
  inversion, trim, freq, sum, json-get over planted values, the adapters'
  newline round-trip, jq preserving the document, match agreeing with
  grep, split/paste, column alignment, diff being a correct shortest
  edit, comm's three sets, and join's pair count.
- `tests/lib/quiz.hoon`: the vendored `%quiz` smoke test.

```sh
scripts/hoon-test-kit/hoon-test.sh <pier>          # 67 tests, about 8 s
scripts/hoon-test-kit/offline-test.py tests/lib/unix-prop.hoon   # no ship, via vere eval
```

`offline-test.py` is the fast inner loop; the kit's run on a ship is the
verdict.

## What the runs found (2026-10-11, fake ship ~fen)

Bugs, all fixed with a test that pins them:

- `grep ""` matched nothing: `+find` never matches an empty needle. bash
  matches every line. Found by the first example run.
- `diff` printed every change of more than one line backwards: `+lusk`
  builds its chunks by prepending. Found by the example tests.
- `json-get` crashed stepping into `null` (`/n/x`): json null is the atom
  `~`, and `-.j` on it bails. Found by the totality property.

Mutation, kit (`hoon-mutate.py`, all five ops): 25 mutants, 22 killed,
2 no-build, 1 survived.

- Survivor `+freq` `gth`->`gte`: **equivalent**. It sits behind
  `?.  =(n.a n.b)`, so equal counts never reach it.
- No-builds: `+runs` `&(` and `?:` mutants, which break the `?=` narrowing
  the next line relies on. Expected.

Mutation, offline (`scripts/offline-mutate.py`: list and arithmetic swaps
the kit has no operator for): 26 mutants, 25 killed. The one "no-build",
`+split` `slag`->`scag`, never shrinks its input and runs vere eval out of
memory: the tests crash on it, so it is caught.

Adapters and `jq` (same day): kit 2 of 2 killed; offline, with swaps aimed
at the printer (indent width, comma placement, key quoting, key order),
33 killed and 2 no-build across the whole lib, no survivors.

match, split, paste, column, diff, comm, join (same day): kit 11 of 12
killed, 1 no-build (+diff's `?:` after a `?=`). Offline, 54 killed, 3
no-build, 1 survived: +found's column counter, which no rule reads. It was
deleted rather than tested.

The desk was published from ~fen and installed on a second fake ship,
~lyd, with `|install ~fen %unix`; the pipelines above ran there.
