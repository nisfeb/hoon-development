::  Property tests for /lib/unix, over generated input.
::
::  /tests/lib/unix pins each rule by example. This file states what holds
::  for EVERY input: filters partition, reversals invert, counts add back up
::  to the input, and no gate crashes on any line a dojo might hand it.
::  Inputs come from /lib/unix-fuzz, whose pools are built from the bytes
::  each gate branches on.
::
::  Run: scripts/hoon-test-kit/hoon-test.sh <pier> unix-prop
::
/+  *test, quiz, fz=unix-fuzz, ux=unix
|%
::  pinned seed, so a refutation reproduces
++  chk  ~(check quiz `@uv`0x1.5eed.f00d 80)
::
::  +same-lines: equal as multisets
++  same-lines
  |=  [a=wain b=wain]
  ^-  ?
  =((sort a aor) (sort b aor))
::
::  +zip: pairs of a and b, as long as the shorter
++  zip
  |=  [a=wain b=wain]
  ^-  (list [@t @t])
  ?~  a  ~
  ?~  b  ~
  [[i.a i.b] $(a t.a, b t.b)]
::
::  +unrun: a "<n> <line>" back to its parts
++  unrun
  |=  l=@t
  ^-  [@ud @t]
  =/  t=tape  (trip l)
  =/  i=@ud  (need (find " " t))
  [(rash (crip (scag i t)) dem) (crip (slag +(i) t))]
::
::  ── totality ───────────────────────────────────────────────────────────────
::
::  Every gate takes every input a dojo can send. Reaching the end IS the
::  property; %quiz reports a crash as a refutation, with the input.
++  test-prop-total
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    =/  outs=(list wain)
      :~  ((grep:ux p) w)  ((grepv:ux p) w)  ((grepi:ux p) w)
          ((head:ux 3) w)  ((tail:ux 3) w)  (sort:ux w)  (rev:ux w)
          (uniq:ux w)  (uniqc:ux w)  ((cut:ux p 2) w)  ((sed:ux p "-") w)
          (trim:ux w)  (nl:ux w)  (freq:ux w)  ((json-get:ux ~[(crip p)]) w)
          (body:ux [200 ~ `[(met 3 (of-wain:format w)) (of-wain:format w)]])
          (jq:ux w)  (lines:ux (crip p))  (text:ux p)
          (mime:ux [/text/plain [(lent p) (crip p)]])
          ((match:ux (jest (crip p))) w)  ((split:ux p) w)  ((paste:ux p) w)
          (column:ux w)  (diff:ux w (rev:ux w))  (comm:ux w (sort:ux w))
          ((join:ux p) w (rev:ux w))
      ==
    =+  [(wc:ux w) (sum:ux w) (show:ux w)]
    &
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  ── adapters ───────────────────────────────────────────────────────────────
::
::  lines are newline-terminated text: writing each line with its newline
::  and reading it back gives the lines, and the three adapters agree
++  test-prop-lines-roundtrip
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  c=@t  (rap 3 (turn w |=(l=@t (cat 3 l '\0a'))))
    ?&  =(w (lines:ux c))
        =(w (text:ux (trip c)))
        =(w (mime:ux [/text/plain [(met 3 c) c]]))
        =(w (body:ux [200 ~ `[(met 3 c) c]]))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  jq changes the layout, never the document, and is idempotent
++  test-prop-jq-same-document
  =/  fate=vase
    !>
    |=  [pax=(list @t) doc=json val=json]
    ^-  ?
    =/  in=wain  ~[(en:json:html doc)]
    =/  out=wain  (jq:ux in)
    ?&  =(`doc (de:json:html (of-wain:format out)))
        =(out (jq:ux out))
        =(in ((json-get:ux ~) out))
    ==
  (expect !>((chk fate `gen-planted:fz `no-alts:fz)))
::
::  ── grep family ────────────────────────────────────────────────────────────
::
::  grep and grep -v split the input in two, keeping each side's order
++  test-prop-grep-partition
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    =/  g=wain  ((grep:ux p) w)
    =/  v=wain  ((grepv:ux p) w)
    ?&  (same-lines (weld g v) w)
        (levy g |=(l=@t ?=(^ ((grep:ux p) ~[l]))))
        (levy v |=(l=@t ?=(~ ((grep:ux p) ~[l]))))
        =(g (skim w |=(l=@t ?=(^ ((grep:ux p) ~[l])))))
    ==
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  grep -i is grep over lowercased lines with a lowercased pattern
++  test-prop-grepi-is-lowered-grep
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    =/  low=wain  (turn w |=(l=@t (crip (cass (trip l)))))
    =((lent ((grepi:ux p) w)) (lent ((grep:ux (cass p)) low)))
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  ── slicing ────────────────────────────────────────────────────────────────
::
::  head n and the rest put the input back together; so do the rest and
::  tail n. n runs past the end as often as not.
++  test-prop-head-tail-split
  =/  fate=vase
    !>
    |=  [n=@ud w=wain]
    ^-  ?
    =.  n  (mod n 70)
    =/  k=@ud  (min n (lent w))
    ?&  =(w (weld ((head:ux n) w) (slag n w)))
        =(w (weld (scag (sub (lent w) k) w) ((tail:ux n) w)))
        =(k (lent ((head:ux n) w)))
        =(k (lent ((tail:ux n) w)))
    ==
  =/  gen  |=([s=@ud r=_og] [-:(rads:r 70) (gen-wain:fz s +:(rads:r 70))])
  (expect !>((chk fate `gen `no-alts:fz)))
::
::  ── ordering ───────────────────────────────────────────────────────────────
::
++  test-prop-sort
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  s=wain  (sort:ux w)
    ?&  (same-lines s w)
        =(s (sort:ux s))
        =(s (sort:ux (rev:ux w)))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
++  test-prop-rev-involution
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    ?&  =(w (rev:ux (rev:ux w)))
        =((lent w) (wc:ux (rev:ux w)))
        =((scag 1 (rev:ux w)) ((tail:ux 1) w))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  uniq leaves no two equal neighbours, is idempotent, and after sort
::  leaves each distinct line exactly once
++  test-prop-uniq
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  u=wain  (uniq:ux w)
    =/  su=wain  (uniq:ux (sort:ux w))
    ?&  =(u (uniq:ux u))
        |-  ?~  u  &
            ?~  t.u  &
            ?&(!=(i.u i.t.u) $(u t.u))
        =(~(wyt in (silt w)) (lent su))
        =((silt su) (silt w))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  uniq -c loses nothing: expanding each count gives the input back
++  test-prop-uniqc-expands
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  back=wain
      %-  zing
      %+  turn  (uniqc:ux w)
      |=  l=@t
      ^-  wain
      =/  [n=@ud t=@t]  (unrun l)
      (reap n t)
    ?&  =(w back)
        =((uniq:ux w) (turn (uniqc:ux w) |=(l=@t +:(unrun l))))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  ── cut ────────────────────────────────────────────────────────────────────
::
::  the fields of a line, joined on the delimiter, are the line. Lines with
::  no delimiter, and the empty delimiter, give every field as the whole
::  line, so they are left out.
++  test-prop-cut-rejoins
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    ?~  p  &
    %+  levy  w
    |=  l=@t
    =/  k=@ud  (lent (fields:ux p (trip l)))
    ?:  =(1 k)  &
    =/  fs=(list tape)
      (turn (gulf 1 k) |=(f=@ud (trip -:((cut:ux p f) ~[l]))))
    ?&  =(l (crip `tape`(zing `(list tape)`(join `tape`p fs))))
        =(~[''] ((cut:ux p +(k)) ~[l]))
    ==
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  ── sed ────────────────────────────────────────────────────────────────────
::
::  s/a/a/ changes nothing, and s/a/M/ then s/M/a/ restores the line when
::  the marker M occurs in neither
++  test-prop-sed-inverts
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    =/  m=tape  "\07"
    ?&  =(w ((sed:ux p p) w))
        =(w ((sed:ux m p) ((sed:ux p m) w)))
    ==
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  every occurrence goes: the count of a single byte drops to zero
++  test-prop-sed-replaces-all
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    ?.  =(1 (lent p))  &
    =((lent ((grep:ux p) ((sed:ux p "") w))) 0)
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  ── trim ───────────────────────────────────────────────────────────────────
::
::  trim is idempotent, leaves no whitespace at either end, and only cuts
::  from the ends
++  test-prop-trim
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  t=wain  (trim:ux w)
    =/  ws  |=(c=@ |(=(' ' c) =('\09' c) =('\0d' c)))
    ?&  =(t (trim:ux t))
        =((lent t) (lent w))
        %+  levy  t
        |=  l=@t
        =/  s=tape  (trip l)
        ?~  s  &
        ?&(!(ws i.s) !(ws (rear s)))
        %+  levy  (zip w t)
        |=  [a=@t b=@t]
        |(=('' b) ?=(^ (find (trip b) (trip a))))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  ── nl ─────────────────────────────────────────────────────────────────────
::
++  test-prop-nl
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  n=wain  (nl:ux w)
    ?~  w  =(~ n)
    ?&  =((lent n) (lent w))
        =(w (turn n |=(l=@t +:(unrun l))))
        =((gulf 1 (lent w)) (turn n |=(l=@t -:(unrun l))))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  ── freq ───────────────────────────────────────────────────────────────────
::
::  counts add up to the input, each line once, most first, and the answer
::  does not depend on the order lines arrive in
++  test-prop-freq
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  f=(list [@ud @t])  (turn (freq:ux w) unrun)
    =/  ns=(list @ud)  (turn f head)
    ?&  =((lent w) (roll ns add))
        =((silt w) (silt (turn f tail)))
        =((lent f) ~(wyt in (silt w)))
        =(ns (sort ns gte))
        =((freq:ux w) (freq:ux (rev:ux w)))
        =((freq:ux w) (freq:ux (sort:ux w)))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  ── sum ────────────────────────────────────────────────────────────────────
::
::  numbers add, and lines without a number add nothing, wherever they sit
++  test-prop-sum
  =/  fate=vase
    !>
    |=  [ns=(list @ud) junk=wain]
    ^-  ?
    =/  num=wain  (turn ns |=(n=@ud (crip (a-co:co n))))
    =/  tot=@ud  (roll ns add)
    ?&  =(tot (sum:ux num))
        =(tot (sum:ux (weld junk num)))
        =(tot (sum:ux (zing (turn (zip num junk) |=([a=@t b=@t] ~[b a])))))
        =(0 (sum:ux junk))
    ==
  (expect !>((chk fate `gen-nums:fz `no-alts:fz)))
::
::  ── json-get ───────────────────────────────────────────────────────────────
::
::  a value planted at a path comes back from that path, whether the
::  document is one line or broken at every comma
++  test-prop-json-get-finds-planted
  =/  fate=vase
    !>
    |=  [pax=(list @t) doc=json val=json]
    ^-  ?
    =/  one=@t  (en:json:html doc)
    =/  want=wain  ~[(en:json:html val)]
    =/  broken=wain  (to-wain:format (crip `tape`(zing `(list tape)`(join ",\0a" (fields:ux "," (trip one))))))
    ?&  =(want ((json-get:ux pax) ~[one]))
        =(want ((json-get:ux pax) broken))
        =(~[one] ((json-get:ux ~) ~[one]))
    ==
  (expect !>((chk fate `gen-planted:fz `no-alts:fz)))
::
::  ── match ──────────────────────────────────────────────────────────────────
::
::  a literal rule matches exactly the lines grep matches
++  test-prop-match-is-grep
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    =(((grep:ux p) w) ((match:ux (jest (crip p))) w))
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  ── split, paste, column ───────────────────────────────────────────────────
::
::  splitting at d and pasting back with d is pasting with d; the empty
::  delimiter splits nothing
++  test-prop-split-paste
  =/  fate=vase
    !>
    |=  [p=tape w=wain]
    ^-  ?
    ?&  =(((paste:ux p) w) ((paste:ux p) ((split:ux p) w)))
        =(w ((split:ux "") w))
        (gte (lent ((split:ux p) w)) (lent w))
    ==
  (expect !>((chk fate `gen-pat-wain:fz `no-alts:fz)))
::
::  +starts: the character offset of each field of a column-ed line
++  starts
  |=  l=@t
  ^-  (list @ud)
  =/  t=tape  (trip l)
  =|  [i=@ud prev=@ out=(list @ud)]
  |-  ^-  (list @ud)
  ?~  t  (flop out)
  =/  cont=?  =(128 (dis i.t 192))
  =?  out  &(!=(' ' i.t) |(=(0 prev) =(' ' prev)))  [i out]
  $(t t.t, prev i.t, i ?:(cont i +(i)))
::
::  column keeps every line's fields, starts field k at the same place on
::  every line that has one, leaves no space at the end, and is idempotent
++  test-prop-column
  =/  fate=vase
    !>
    |=  w=wain
    ^-  ?
    =/  c=wain  (column:ux w)
    =/  ss=(list (list @ud))  (turn c starts)
    ?&  =((lent c) (lent w))
        %+  levy  (zip w c)
        |=([a=@t b=@t] =((words:ux (trip a)) (words:ux (trip b))))
        %+  levy  c
        |=(l=@t |(=('' l) !=(' ' (rear (trip l)))))
        =(c (column:ux c))
        %+  levy  ss
        |=  s=(list @ud)
        %+  levy  ss
        |=  r=(list @ud)
        =/  n=@ud  (min (lent s) (lent r))
        =((scag n s) (scag n r))
    ==
  (expect !>((chk fate `gen-wain:fz `wain-alts:fz)))
::
::  ── diff, comm, join ───────────────────────────────────────────────────────
::
::  +unnum: "-3 x" to [%'-' 3 'x']
++  unnum
  |=  l=@t
  ^-  [@t @ud @t]
  =/  t=tape  (trip l)
  =/  [n=@ud x=@t]  (unrun (crip (slag 1 t)))
  [(crip (scag 1 t)) n x]
::
::  +drop-at: w without the lines at these 1-based numbers
++  drop-at
  |=  [w=wain ns=(set @ud)]
  ^-  wain
  =|  [i=@ud out=wain]
  |-  ^-  wain
  ?~  w  (flop out)
  $(w t.w, i +(i), out ?:((~(has in ns) +(i)) out [i.w out]))
::
::  a diff is a correct edit and a shortest one: every line it names is
::  that line of its file, what neither side touches is the same in both,
::  and what is kept is a longest common subsequence
++  test-prop-diff
  =/  fate=vase
    !>
    |=  [a=wain b=wain]
    ^-  ?
    =/  d=(list [c=@t n=@ud x=@t])  (turn (diff:ux a b) unnum)
    =/  dels  (skim d |=([c=@t n=@ud x=@t] =('-' c)))
    =/  ins  (skim d |=([c=@t n=@ud x=@t] =('+' c)))
    =/  ka=wain  (drop-at a (silt (turn dels |=([c=@t n=@ud x=@t] n))))
    =/  kb=wain  (drop-at b (silt (turn ins |=([c=@t n=@ud x=@t] n))))
    ?&  =((lent d) (add (lent dels) (lent ins)))
        (levy dels |=([c=@t n=@ud x=@t] =(x (snag (dec n) a))))
        (levy ins |=([c=@t n=@ud x=@t] =(x (snag (dec n) b))))
        =(ka kb)
        =((lent ka) (lent (loss:differ a b)))
        =(~ (diff:ux a a))
    ==
  (expect !>((chk fate `gen-pair:fz `no-alts:fz)))
::
::  comm sorts the union of both sets into exactly one of three marks
++  test-prop-comm
  =/  fate=vase
    !>
    |=  [a=wain b=wain]
    ^-  ?
    =/  sa  (silt a)
    =/  sb  (silt b)
    =/  m=(list [@t @t])
      %+  turn  (comm:ux a b)
      |=(l=@t [(cut 3 [0 1] l) (rsh [3 2] l)])
    =/  of  |=(c=@t (silt (murn m |=([k=@t x=@t] ?.(=(c k) ~ `x)))))
    ?&  =((of '=') (~(int in sa) sb))
        =((of '-') (~(dif in sa) sb))
        =((of '+') (~(dif in sb) sa))
        =((turn m tail) (sort (turn m tail) aor))
    ==
  (expect !>((chk fate `gen-pair:fz `no-alts:fz)))
::
::  join pairs every a line with every b line of the same key, once each
++  test-prop-join
  =/  fate=vase
    !>
    |=  [p=tape a=wain b=wain]
    ^-  ?
    =/  key  |=(l=@t -:(keyed:ux p l))
    =/  want=@ud
      %+  roll  a
      |=  [l=@t n=@ud]
      (add n (lent (skim b |=(m=@t =((key l) (key m))))))
    ?&  =(want (lent ((join:ux p) a b)))
        =(~ ((join:ux p) a ~))
        (levy ((join:ux p) a b) |=(l=@t (lien a |=(m=@t =((key l) (key m))))))
    ==
  (expect !>((chk fate `gen-pat-pair:fz `no-alts:fz)))
--
