::  unix: line-oriented text gates for dojo pipelines
::
::    =unix -build-file %/lib/unix/hoon
::    &tang _show:unix _(grep:unix "test") _body:unix +https://example.com
::
::  Each filter takes lines (a wain) and gives lines or a count, so the gates
::  chain with dojo's `_`, read right to left: the source comes last. Counted
::  lines (+nl, +uniqc, +freq) are `"<n> <line>"`, with no padding.
::
::  Some arms shadow stdlib names (+head, +tail, +sort, +cut, +trim, +rev,
::  +join) inside this core, so no arm here calls those stdlib gates
::  unqualified: it writes ^sort, ^join.
::
|%
::  ── adapters: other things to lines ───────────────────────────────────────
::
::  +lines: cord to lines. A final newline ends the last line rather than
::  starting an empty one, as in unix (+to-wain already does this).
::
++  lines
  |=  txt=@t
  ^-  wain
  (to-wain:format txt)
::
::  +text: tape to lines
::
++  text
  |=  t=tape
  ^-  wain
  (lines (crip t))
::
::  +mime: a mime value (a clay file through &mime, an upload) to lines
::
++  mime
  |=  m=^mime
  ^-  wain
  (lines q.q.m)
::
::  +body: http response (from +https://...) to lines
::
++  body
  |=  h=httr:eyre
  ^-  wain
  ?~  r.h  ~
  (lines q.u.r.h)
::
::  +show: lines for dojo to print one per line, at the end of a pipe:
::  `&tang _show:unix ...`. Dojo prints a bare wain on one line, and prints
::  a tang last item first, hence the flop.
::
++  show
  |=  w=wain
  ^-  tang
  (flop (turn w |=(l=@t leaf+(trip l))))
::
::  +jq: the lines read as one json document, pretty-printed (jq .), keys
::  in alphabetical order, two spaces an indent. Not json: no lines.
::
++  jq
  |=  w=wain
  ^-  wain
  =/  j=(unit json)  (de:json:html (of-wain:format w))
  ?~  j  ~
  (turn (pretty u.j) crip)
::
::  +grep: keep lines containing pat
::
++  grep
  |=  pat=tape
  |=  w=wain
  ^-  wain
  (skim w |=(l=@t (has pat (trip l))))
::
::  +grepv: drop lines containing pat (grep -v)
::
++  grepv
  |=  pat=tape
  |=  w=wain
  ^-  wain
  (skip w |=(l=@t (has pat (trip l))))
::
::  +grepi: keep lines containing pat, ignoring ascii case (grep -i)
::
++  grepi
  |=  pat=tape
  |=  w=wain
  ^-  wain
  =/  p=tape  (cass pat)
  (skim w |=(l=@t (has p (cass (trip l)))))
::
::  +head: first n lines
::
++  head
  |=  n=@ud
  |=  w=wain
  ^-  wain
  (scag n w)
::
::  +tail: last n lines
::
++  tail
  |=  n=@ud
  |=  w=wain
  ^-  wain
  =/  len  (lent w)
  (slag (sub len (min n len)) w)
::
::  +wc: line count (wc -l)
::
++  wc
  |=  w=wain
  ^-  @ud
  (lent w)
::
::  +sort: lines in alphabetical order
::
++  sort
  |=  w=wain
  ^-  wain
  (^sort w aor)
::
::  +rev: lines in reverse order (tac)
::
++  rev
  |=  w=wain
  ^-  wain
  (flop w)
::
::  +uniq: collapse runs of equal adjacent lines
::
++  uniq
  |=  w=wain
  ^-  wain
  (turn (runs w) |=([n=@ud l=@t] l))
::
::  +uniqc: +uniq with each run's length (uniq -c)
::
++  uniqc
  |=  w=wain
  ^-  wain
  (turn (runs w) count-line)
::
::  +cut: field f (from 1) of each line split on del (cut -d -f). A line
::  without del passes whole, and a field past the end is empty, as in cut.
::
++  cut
  |=  [del=tape f=@ud]
  |=  w=wain
  ^-  wain
  %+  turn  w
  |=  l=@t
  ^-  @t
  =/  fs=(list tape)  (fields del (trip l))
  ?:  =(1 (lent fs))  l
  ?:  |(=(0 f) (gth f (lent fs)))  ''
  (crip (snag (dec f) fs))
::
::  +sed: replace every a with b, left to right (sed 's/a/b/g', literal)
::
++  sed
  |=  [a=tape b=tape]
  |=  w=wain
  ^-  wain
  %+  turn  w
  |=  l=@t
  (crip `tape`(zing `(list tape)`(^join b (fields a (trip l)))))
::
::  +trim: strip leading and trailing spaces, tabs and carriage returns
::
++  trim
  |=  w=wain
  ^-  wain
  (turn w |=(l=@t (crip (strip (trip l)))))
::
::  +nl: number lines from 1 (cat -n)
::
++  nl
  |=  w=wain
  ^-  wain
  =/  i=@ud  1
  |-  ^-  wain
  ?~  w  ~
  [(count-line i i.w) $(w t.w, i +(i))]
::
::  +freq: distinct lines by count, most first, ties in alphabetical order
::  (sort | uniq -c | sort -rn)
::
++  freq
  |=  w=wain
  ^-  wain
  =/  m=(map @t @ud)
    %+  roll  w
    |=  [l=@t m=(map @t @ud)]
    (~(put by m) l +((~(gut by m) l 0)))
  =/  ps=(list [n=@ud l=@t])
    (turn ~(tap by m) |=([l=@t n=@ud] [n l]))
  %+  turn
    %+  ^sort  ps
    |=  [a=[n=@ud l=@t] b=[n=@ud l=@t]]
    ?.  =(n.a n.b)  (gth n.a n.b)
    (aor l.a l.b)
  count-line
::
::  +sum: total of the lines that are whole decimal numbers once trimmed;
::  other lines count as 0, as in awk
::
++  sum
  |=  w=wain
  ^-  @ud
  %+  roll  w
  |=  [l=@t acc=@ud]
  (add acc (fall (rush (crip (strip (trip l))) dem) 0))
::
::  +json-get: the value at pax in the lines read as one json document
::  (jq .a.b), encoded as one line. A knot indexes an array from 0. No
::  document, or nothing at pax, gives no lines.
::
++  json-get
  |=  pax=(list @t)
  |=  w=wain
  ^-  wain
  =/  j=(unit json)  (de:json:html (of-wain:format w))
  ?~  j  ~
  =/  v=(unit json)  (dig u.j pax)
  ?~  v  ~
  ~[(en:json:html u.v)]
::
::  +match: keep lines where the rule r parses from some offset (grep -E,
::  with a Hoon rule for the regex): `(jest 'v')`, `;~(plug (jest 'v') dem)`.
::  r need not reach the end of the line, so a rule that can parse nothing
::  matches every line.
::
++  match
  |=  r=$-(nail edge)
  |=  w=wain
  ^-  wain
  (skim w |=(l=@t (found r (trip l))))
::
::  +split: each line cut at del into lines of its own (tr del '\n')
::
++  split
  |=  del=tape
  |=  w=wain
  ^-  wain
  %-  zing
  ^-  (list wain)
  (turn w |=(l=@t `wain`(turn (fields del (trip l)) crip)))
::
::  +paste: all lines as one, joined with del (paste -sd)
::
++  paste
  |=  del=tape
  |=  w=wain
  ^-  wain
  ?~  w  ~
  ~[(crip `tape`(zing `(list tape)`(^join del `(list tape)`(turn `wain`w trip))))]
::
::  +column: fields (split on runs of spaces and tabs) aligned in columns
::  two spaces apart, with no padding after a line's last field (column -t).
::  Width counts utf-8 characters, not bytes.
::
++  column
  |=  w=wain
  ^-  wain
  =/  rows=(list (list tape))  (turn w |=(l=@t (words (trip l))))
  =/  wid=(list @ud)  (roll rows widen)
  %+  turn  rows
  |=  r=(list tape)
  ^-  @t
  =|  out=tape
  =/  ws=(list @ud)  wid
  |-  ^-  @t
  ?~  r  (crip out)
  ?~  t.r  (crip (weld out i.r))
  ?~  ws  (crip out)
  =/  pad=tape  (trip (fil 3 (add 2 (sub i.ws (chars i.r))) ' '))
  $(r t.r, ws t.ws, out :(weld out i.r pad))
::
::  ── two inputs: a dojo tuple, `_diff:unix [a b]` ──────────────────────────
::
::  +diff: what turns a into b, by longest common subsequence: `-<n> <line>`
::  for line n of a taken out, `+<n> <line>` for line n of b put in, each
::  change's removals before its insertions. Equal inputs give no lines.
::
++  diff
  |=  [a=wain b=wain]
  ^-  wain
  =/  u  (lusk:differ a b (loss:differ a b))
  =|  [i=@ud j=@ud out=(list wain)]
  |-  ^-  wain
  ?~  u  (zing (flop out))
  ?:  ?=(%& -.i.u)
    $(u t.u, i (add i p.i.u), j (add j p.i.u))
  %=  $
    u    t.u
    i    (add i (lent p.i.u))
    j    (add j (lent q.i.u))
    ::  +lusk builds a chunk by prepending, so its lines come reversed
    out  [(weld (numbered '-' i (flop p.i.u)) (numbered '+' j (flop q.i.u))) out]
  ==
::
::  +comm: every distinct line of either input, sorted, marked `- ` only in
::  a, `+ ` only in b, `= ` in both (comm, without needing sorted input)
::
++  comm
  |=  [a=wain b=wain]
  ^-  wain
  =/  sa=(set @t)  (silt a)
  =/  sb=(set @t)  (silt b)
  %+  turn  (^sort ~(tap in (~(uni in sa) sb)) aor)
  |=  l=@t
  ^-  @t
  =/  c=@t  ?.((~(has in sa) l) '+' ?.((~(has in sb) l) '-' '='))
  (rap 3 ~[c ' ' l])
::
::  +join: lines of a and b whose first fields (split on del) are equal, as
::  the key, then a's other fields, then b's (join -t). Every pair is
::  joined, in a's order then b's. A line without del is all key.
::
++  join
  |=  del=tape
  |=  [a=wain b=wain]
  ^-  wain
  =/  pb=(list [tape (list tape)])  (turn b (cury keyed del))
  %-  zing
  ^-  (list wain)
  %+  turn  a
  |=  l=@t
  ^-  wain
  =/  [k=tape r=(list tape)]  (keyed del l)
  %+  murn  pb
  |=  [k2=tape r2=(list tape)]
  ^-  (unit @t)
  ?.  =(k k2)  ~
  `(crip `tape`(zing `(list tape)`(^join del `(list tape)`[k (weld r r2)])))
::
::  ── helpers ────────────────────────────────────────────────────────────────
::
::  +has: does pat occur in t? The empty pattern occurs everywhere, as in
::  grep; +find alone never matches it.
::
++  has
  |=  [pat=tape t=tape]
  ^-  ?
  ?~  pat  &
  ?=(^ (find pat t))
::
::  +pretty: json to indented lines
::
++  pretty
  |=  j=json
  ^-  wall
  ?@  j  ~["null"]
  ?+    -.j  ~[(trip (en:json:html j))]
      %a
    ?~  p.j  ~["[]"]
    (box "[" "]" (turn p.j pretty))
  ::
      %o
    ?:  =(~ p.j)  ~["\{}"]
    %^  box  "\{"  "}"
    %+  turn
      (^sort ~(tap by p.j) |=([a=[k=@t *] b=[k=@t *]] (aor k.a k.b)))
    |=  [k=@t v=json]
    ^-  wall
    =/  vs=wall  (pretty v)
    ?~  vs  ~
    [:(weld (trip (en:json:html s+k)) ": " i.vs) t.vs]
  ==
::
::  +box: items between an open and a close line, indented, with a comma
::  after every item but the last
::
++  box
  |=  [o=tape c=tape items=(list wall)]
  ^-  wall
  =|  acc=wall
  |-  ^-  wall
  ?~  items
    :(weld ~[o] (turn (flop acc) |=(t=tape (weld "  " t))) ~[c])
  =/  it=wall  ?~(t.items i.items (comma i.items))
  $(items t.items, acc (weld (flop it) acc))
::
::  +comma: a comma on the last line
::
++  comma
  |=  w=wall
  ^-  wall
  ?~  w  ~
  (snoc (snip `wall`w) (weld (rear w) ","))
::
::  +found: does r parse from some offset of t?
::
++  found
  |=  [r=$-(nail edge) t=tape]
  ^-  ?
  ::  ponytail: every try starts at [1 1]; rules read the position only to
  ::  report errors, and a failed try is not reported
  |-  ^-  ?
  =/  e=edge  (r [[1 1] t])
  ?:  ?=(^ q.e)  &
  ?~  t  |
  $(t t.t)
::
::  +words: t's fields between runs of spaces and tabs
::
++  words
  |=  t=tape
  ^-  (list tape)
  =|  [cur=tape out=(list tape)]
  |-  ^-  (list tape)
  ?~  t  (flop ?~(cur out [(flop cur) out]))
  ?:  |(=(' ' i.t) =('\09' i.t))
    $(t t.t, cur ~, out ?~(cur out [(flop cur) out]))
  $(t t.t, cur [i.t cur])
::
::  +widen: the widest field so far in each column
::
++  widen
  |=  [r=(list tape) acc=(list @ud)]
  ^-  (list @ud)
  ?~  r  acc
  :-  (max (chars i.r) ?~(acc 0 i.acc))
  $(r t.r, acc ?~(acc ~ t.acc))
::
::  +chars: utf-8 characters in t: every byte but continuation bytes
::
++  chars
  |=  t=tape
  ^-  @ud
  (lent (skip t |=(c=@ =(128 (dis c 192)))))
::
::  +numbered: `<c><n> <line>` for each line, n counting on from `from`
::
++  numbered
  |=  [c=@t from=@ud ls=wain]
  ^-  wain
  ?~  ls  ~
  :-  (rap 3 ~[c (crip (a-co:co +(from))) ' ' i.ls])
  $(ls t.ls, from +(from))
::
::  +keyed: a line's first field and the rest
::
++  keyed
  |=  [del=tape l=@t]
  ^-  [tape (list tape)]
  =/  fs=(list tape)  (fields del (trip l))
  ?~  fs  [~ ~]
  [i.fs t.fs]
::
::  +runs: runs of equal adjacent lines, with their lengths
::
++  runs
  |=  w=wain
  ^-  (list [n=@ud l=@t])
  =|  out=(list [n=@ud l=@t])
  |-
  ?~  w  (flop out)
  ?:  &(?=(^ out) =(l.i.out i.w))
    $(w t.w, out [[+(n.i.out) i.w] t.out])
  $(w t.w, out [[1 i.w] out])
::
++  count-line
  |=  [n=@ud l=@t]
  ^-  @t
  (crip "{(a-co:co n)} {(trip l)}")
::
::  +fields: t cut at each del, left to right. An empty del does not split.
::
++  fields
  |=  [del=tape t=tape]
  ^-  (list tape)
  ?~  del  ~[t]
  =/  n=@ud  (lent del)
  =|  cur=tape
  =|  out=(list tape)
  |-  ^-  (list tape)
  ?~  t  (flop [(flop cur) out])
  ?:  =(`tape`del (scag n `tape`t))
    $(t (slag n `tape`t), cur ~, out [(flop cur) out])
  $(t t.t, cur [i.t cur])
::
++  strip
  |=  t=tape
  ^-  tape
  (flop (lstrip (flop (lstrip t))))
::
++  lstrip
  |=  t=tape
  ^-  tape
  ?~  t  ~
  ?.  (white i.t)  t
  $(t t.t)
::
++  white
  |=  c=@t
  ^-  ?
  |(=(' ' c) =('\09' c) =('\0d' c))
::
::  +dig: the json at pax under j
::
++  dig
  |=  [j=json pax=(list @t)]
  ^-  (unit json)
  ?~  pax  `j
  ::  null is the one json that is not a cell
  ?@  j  ~
  ?+    -.j  ~
      %o
    =/  n=(unit json)  (~(get by p.j) i.pax)
    ?~  n  ~
    $(j u.n, pax t.pax)
  ::
      %a
    =/  i=(unit @ud)  (rush i.pax dem)
    ?~  i  ~
    ?.  (lth u.i (lent p.j))  ~
    $(j (snag u.i p.j), pax t.pax)
  ==
--
