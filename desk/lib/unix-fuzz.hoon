::  /lib/unix-fuzz: input generators for the %quiz property tests of
::  /lib/unix.
::
::  %quiz's default generator fills a sample from its TYPE, so a wain comes
::  out as a few short random atoms: no repeated lines, no delimiters, no
::  whitespace at the edges, nothing a filter has a branch for. These pools
::  are fragments the gates do branch on (case variants of one word, the
::  delimiters +cut splits on, the whitespace +trim strips, digits +sum
::  reads, json syntax), and lines are a few fragments each, so equal lines
::  and near-misses come up often.
::
::  Import-free, like /lib/unix, so clay can build it on the test desk.
::
|%
::  +line-max: hard cap on lines per sample, so a long check stays fast
++  line-max  ^-(@ud 60)
::
++  frag-pool
  ^-  (list tape)
  :~  "a"  "b"  "x"  "test"  "TEST"  "TeSt"  "tes"  "est"  "foo"  "ab"
      "aab"  "abab"  " "  "  "  "\09"  "\0d"  ","  ",,"  ":"  "="
      "0"  "1"  "7"  "42"  "100"  "-1"  "1.000"  "3.5"
      "\{"  "}"  "["  "]"  "\""  "null"  "é"
  ==
::
::  +pat-pool: patterns and delimiters. The empty tape is in here on
::  purpose: it matches every line, and must never split one.
++  pat-pool
  ^-  (list tape)
  :~  ""  "a"  "ab"  "test"  "TEST"  "Test"  ","  " "  "\09"  "x"  "zz"
      "é"  "aa"
  ==
::
::  +key-pool: json keys and string values. No commas, so a test may break
::  a document's lines at its commas without touching a string.
++  key-pool
  ^-  (list tape)
  :~  "a"  "b"  "test"  "TEST"  "x y"  "é"  "0"  "1"  "q\"q"  "back\\"
      ""
  ==
::
::  +pick: one item of a pool, and the advanced rng. An empty pool gives
::  the bunt rather than crashing.
++  pick
  |=  [pool=(list tape) rng=_og]
  ^-  [tape _og]
  ?~  pool  [~ rng]
  =^  n  rng  (rads:rng (lent pool))
  [(snag n `(list tape)`pool) rng]
::
::  +soup: `many` fragments of `pool`, concatenated in draw order
++  soup
  |=  [pool=(list tape) many=@ud rng=_og]
  ^-  [tape _og]
  =|  acc=(list tape)
  |-  ^-  [tape _og]
  ?:  =(0 many)  [(zing (flop acc)) rng]
  =^  frag  rng  (pick pool rng)
  $(many (dec many), acc [frag acc])
::
::  +gen-line: zero to three fragments; zero is the empty line
++  gen-line
  |=  rng=_og
  ^-  [@t _og]
  =^  k  rng  (rads:rng 4)
  =^  t  rng  (soup frag-pool k rng)
  [(crip t) rng]
::
::  +gen-wain: up to `size` lines (capped), the norn for a wain sample
++  gen-wain
  |=  [size=@ud rng=_og]
  ^-  wain
  =^  n  rng  (rads:rng +((min size line-max)))
  =|  acc=wain
  |-  ^-  wain
  ?:  =(0 n)  acc
  =^  l  rng  (gen-line rng)
  $(n (dec n), acc [l acc])
::
::  +gen-pat-wain: a pattern and lines, the norn for a [tape wain] sample
++  gen-pat-wain
  |=  [size=@ud rng=_og]
  ^-  [tape wain]
  =^  p  rng  (pick pat-pool rng)
  [p (gen-wain size rng)]
::
::  +gen-pair: lines, and an edit of them (a line kept two times in three,
::  a fresh line put in one time in four), so the two share most lines the
::  way two versions of a file do. The norn for diff, comm and join.
++  gen-pair
  |=  [size=@ud rng=_og]
  ^-  [wain wain]
  =/  a=wain  (gen-wain size rng)
  =^  seed  rng  (raws:rng 64)
  =/  rng  ~(. og seed)
  =|  b=wain
  =/  rest=wain  a
  |-  ^-  [wain wain]
  =^  ins  rng  (rads:rng 4)
  =^  new  rng  (gen-line rng)
  =?  b  =(0 ins)  [new b]
  ?~  rest  [a (flop b)]
  =^  keep  rng  (rads:rng 3)
  $(rest t.rest, b ?:(=(0 keep) b [i.rest b]))
::
::  +gen-pat-pair: a pattern and a pair, for join
++  gen-pat-pair
  |=  [size=@ud rng=_og]
  ^-  [tape wain wain]
  =^  p  rng  (pick pat-pool rng)
  [p (gen-pair size rng)]
::
::  +gen-nums: up to `size` numbers below 10.000, and lines with no digits
::  in them, for +sum
++  gen-nums
  |=  [size=@ud rng=_og]
  ^-  [(list @ud) wain]
  =^  n  rng  (rads:rng +((min size line-max)))
  =|  [ns=(list @ud) junk=wain]
  |-  ^-  [(list @ud) wain]
  ?:  =(0 n)  [ns junk]
  =^  v  rng  (rads:rng 10.000)
  =^  j  rng  (pick `(list tape)`~["" "a" "x y" "-" "." "TEST"] rng)
  $(n (dec n), ns [v ns], junk [(crip j) junk])
::
::  ── json ───────────────────────────────────────────────────────────────────
::
::  +gen-json: a value at most `d` containers deep
++  gen-json
  |=  [d=@ud rng=_og]
  ^-  [json _og]
  =^  k  rng  (rads:rng ?:(=(0 d) 4 6))
  ?:  =(0 k)  [~ rng]
  ?:  =(1 k)
    =^  b  rng  (rads:rng 2)
    [[%b =(0 b)] rng]
  ?:  =(2 k)
    =^  n  rng  (rads:rng 100.000)
    [[%n (crip (a-co:co n))] rng]
  ?:  =(3 k)
    =^  s  rng  (pick key-pool rng)
    [[%s (crip s)] rng]
  =^  many  rng  (rads:rng 4)
  =^  js  rng  (gen-jsons many (dec d) rng)
  ?:  =(4 k)  [[%a js] rng]
  =|  m=(map @t json)
  |-  ^-  [json _og]
  ?~  js  [[%o m] rng]
  =^  key  rng  (pick key-pool rng)
  $(js t.js, m (~(put by m) (crip key) i.js))
::
++  gen-jsons
  |=  [many=@ud d=@ud rng=_og]
  ^-  [(list json) _og]
  =|  acc=(list json)
  |-  ^-  [(list json) _og]
  ?:  =(0 many)  [acc rng]
  =^  j  rng  (gen-json d rng)
  $(many (dec many), acc [j acc])
::
::  +gen-planted: a document with a value planted at a path of keys, among
::  random siblings at every level. The norn for the json-get law.
++  gen-planted
  |=  [size=@ud rng=_og]
  ^-  [pax=(list @t) doc=json val=json]
  =^  val  rng  (gen-json 2 rng)
  =^  depth  rng  (rads:rng 4)
  =|  pax=(list @t)
  =/  doc=json  val
  |-  ^-  [pax=(list @t) doc=json val=json]
  ?:  =(0 depth)  [pax doc val]
  =^  key  rng  (pick key-pool rng)
  =^  sib  rng  (gen-json 1 rng)
  =^  sky  rng  (pick key-pool rng)
  =/  m=(map @t json)  (~(put by (my [(crip sky) sib] ~)) (crip key) doc)
  $(depth (dec depth), pax [(crip key) pax], doc [%o m])
::
::  ── shrinking ──────────────────────────────────────────────────────────────
::
::  +no-alts: refuse to shrink. %quiz's default shrinker treats each cord as
::  a number, so the counterexample it reports is shorter but unreadable.
++  no-alts  |=(sam=vase `(list vase)`~)
::
::  +wain-alts: shrink a wain by halves and by its ends. Every alternative
::  is strictly shorter, so the search ends.
++  wain-alts
  |=  sam=vase
  ^-  (list vase)
  =/  w=wain  !<(wain sam)
  =/  n=@ud  (lent w)
  ?:  =(0 n)  ~
  ?:  =(1 n)  ~[!>(`wain`~)]
  =/  h=@ud  (div n 2)
  :~  !>(`wain`(scag h w))
      !>(`wain`(slag h w))
      !>(`wain`(snip w))
      !>(`wain`(slag 1 w))
  ==
--
