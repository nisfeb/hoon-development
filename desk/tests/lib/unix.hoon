::  Example tests for /lib/unix: one rule per test, each boundary from both
::  sides, each clause of a ?| alone. The laws over generated input are in
::  /tests/lib/unix-prop.
::
::  Run: scripts/hoon-test-kit/hoon-test.sh <pier> unix
::
/+  *test, ux=unix
|%
++  lines  to-wain:format
++  wn  |=(w=wain w)
::
::  ── adapters ───────────────────────────────────────────────────────────────
::
++  test-lines
  ;:  weld
    (expect-eq !>((wn ~)) !>((lines:ux '')))
    (expect-eq !>((wn ~['a' 'b'])) !>((lines:ux 'a\0ab')))
  ::  a final newline ends the last line; a second one makes an empty line
    (expect-eq !>((wn ~['a'])) !>((lines:ux 'a\0a')))
    (expect-eq !>((wn ~['a' ''])) !>((lines:ux 'a\0a\0a')))
    (expect-eq !>((wn ~[''])) !>((lines:ux '\0a')))
  ==
::
++  test-text
  ;:  weld
    (expect-eq !>((wn ~['a' 'b'])) !>((text:ux "a\0ab\0a")))
    (expect-eq !>((wn ~)) !>((text:ux "")))
  ==
::
++  test-mime
  %+  expect-eq  !>((wn ~['a' 'b']))
  !>((mime:ux [/text/plain [4 'a\0ab\0a']]))
::
++  test-show
  ;:  weld
    %+  expect-eq  !>(`tang`~[leaf+"b" leaf+"" leaf+"a"])
    !>((show:ux ~['a' '' 'b']))
    (expect-eq !>(`tang`~) !>((show:ux ~)))
  ==
::
++  test-jq-format
  %+  expect-eq
    !>  %-  wn
        :~  '{'
            '  "a": {},'
            '  "b": ['
            '    1,'
            '    {'
            '      "x": null'
            '    }'
            '  ],'
            '  "c": [],'
            '  "d": "q\\"q"'
            '}'
        ==
  ::  keys come out sorted whatever order they arrive in, and the input may
  ::  span lines
  !>((jq:ux ~['{"d":"q\\"q", "c":[],' '"b":[1,{"x":null}],"a":{}}']))
::
++  test-jq-scalars
  ;:  weld
    (expect-eq !>((wn ~['3'])) !>((jq:ux ~['3'])))
    (expect-eq !>((wn ~['null'])) !>((jq:ux ~[' null '])))
    (expect-eq !>((wn ~['"s"'])) !>((jq:ux ~['"s"'])))
    (expect-eq !>((wn ~['true'])) !>((jq:ux ~['true'])))
  ::  one item: no comma
    (expect-eq !>((wn ~['[' '  1' ']'])) !>((jq:ux ~['[1]'])))
  ==
::
++  test-jq-not-json
  ;:  weld
    (expect-eq !>((wn ~)) !>((jq:ux ~['{'])))
    (expect-eq !>((wn ~)) !>((jq:ux ~)))
  ==
::
::  ── body ───────────────────────────────────────────────────────────────────
::
++  test-body-lines
  ;:  weld
    %+  expect-eq  !>((wn ~['a' 'b']))
    !>((body:ux [200 ~ `[4 'a\0ab\0a']]))
  ::  a final newline ends the last line, it does not start an empty one
    %+  expect-eq  !>((wn ~['a' '']))
    !>((body:ux [200 ~ `[3 'a\0a\0a']]))
  ==
::
++  test-body-none
  (expect-eq !>((wn ~)) !>((body:ux [204 ~ ~])))
::
::  ── grep family ────────────────────────────────────────────────────────────
::
++  test-grep
  ;:  weld
    %+  expect-eq  !>((wn ~['a test' 'test']))
    !>(((grep:ux "test") (lines 'a test\0aTEST\0atest\0ates')))
  ::  a miss gives nothing
    %+  expect-eq  !>((wn ~))
    !>(((grep:ux "zz") (lines 'a\0ab')))
  ::  the empty pattern matches every line, empty ones too
    %+  expect-eq  !>((wn ~['a' '']))
    !>(((grep:ux "") (wn ~['a' ''])))
  ==
::
++  test-grepv
  ;:  weld
    %+  expect-eq  !>((wn ~['TEST' 'tes']))
    !>(((grepv:ux "test") (lines 'a test\0aTEST\0atest\0ates')))
    %+  expect-eq  !>((wn ~))
    !>(((grepv:ux "") (lines 'a\0ab')))
  ==
::
++  test-grepi
  ;:  weld
  ::  the case of the pattern does not matter, nor the line's
    %+  expect-eq  !>((wn ~['a test' 'TEST' 'teSt']))
    !>(((grepi:ux "TeSt") (lines 'a test\0aTEST\0ateSt\0ates')))
    %+  expect-eq  !>((wn ~))
    !>(((grepi:ux "TEST") (lines 'tes\0aest')))
  ==
::
::  ── slicing ────────────────────────────────────────────────────────────────
::
++  test-head
  =/  w=wain  ~['a' 'b' 'c']
  ;:  weld
    (expect-eq !>((wn ~)) !>(((head:ux 0) w)))
    (expect-eq !>((wn ~['a'])) !>(((head:ux 1) w)))
    (expect-eq !>(w) !>(((head:ux 3) w)))
    (expect-eq !>(w) !>(((head:ux 4) w)))
  ==
::
++  test-tail
  =/  w=wain  ~['a' 'b' 'c']
  ;:  weld
    (expect-eq !>((wn ~)) !>(((tail:ux 0) w)))
    (expect-eq !>((wn ~['c'])) !>(((tail:ux 1) w)))
    (expect-eq !>((wn ~['b' 'c'])) !>(((tail:ux 2) w)))
    (expect-eq !>(w) !>(((tail:ux 3) w)))
    (expect-eq !>(w) !>(((tail:ux 4) w)))
    (expect-eq !>((wn ~)) !>(((tail:ux 2) ~)))
  ==
::
++  test-wc
  ;:  weld
    (expect-eq !>(0) !>((wc:ux ~)))
    (expect-eq !>(3) !>((wc:ux ~['a' '' 'a'])))
  ==
::
::  ── ordering ───────────────────────────────────────────────────────────────
::
++  test-sort
  %+  expect-eq  !>((wn ~['' 'A' 'a' 'b' 'b']))
  !>((sort:ux ~['b' 'a' '' 'b' 'A']))
::
++  test-rev
  ;:  weld
    (expect-eq !>((wn ~['c' 'b' 'a'])) !>((rev:ux ~['a' 'b' 'c'])))
    (expect-eq !>((wn ~)) !>((rev:ux ~)))
  ==
::
++  test-uniq
  ;:  weld
  ::  runs collapse; equal lines that are not adjacent stay
    %+  expect-eq  !>((wn ~['a' 'b' 'a']))
    !>((uniq:ux ~['a' 'a' 'b' 'a' 'a' 'a']))
    (expect-eq !>((wn ~)) !>((uniq:ux ~)))
    (expect-eq !>((wn ~['' 'a'])) !>((uniq:ux ~['' '' 'a'])))
  ==
::
++  test-uniqc
  ;:  weld
    %+  expect-eq  !>((wn ~['2 a' '1 b' '3 a']))
    !>((uniqc:ux ~['a' 'a' 'b' 'a' 'a' 'a']))
  ::  counts print as plain digits, never 1.001
    %+  expect-eq  !>((wn ~['1001 x']))
    !>((uniqc:ux (reap 1.001 'x')))
  ==
::
::  ── cut ────────────────────────────────────────────────────────────────────
::
++  test-cut-fields
  =/  w=wain  ~['a,b,c']
  ;:  weld
    (expect-eq !>((wn ~['a'])) !>(((cut:ux "," 1) w)))
    (expect-eq !>((wn ~['b'])) !>(((cut:ux "," 2) w)))
    (expect-eq !>((wn ~['c'])) !>(((cut:ux "," 3) w)))
  ::  one past the last field is empty, and so is field 0
    (expect-eq !>((wn ~[''])) !>(((cut:ux "," 4) w)))
    (expect-eq !>((wn ~[''])) !>(((cut:ux "," 0) w)))
  ::  an empty field between two delimiters
    (expect-eq !>((wn ~[''])) !>(((cut:ux "," 2) ~['a,,b'])))
  ==
::
++  test-cut-no-delimiter
  ;:  weld
  ::  a line without the delimiter passes whole, whatever the field
    (expect-eq !>((wn ~['abc'])) !>(((cut:ux "," 2) ~['abc'])))
    (expect-eq !>((wn ~['abc'])) !>(((cut:ux "," 1) ~['abc'])))
  ::  the empty delimiter never splits
    (expect-eq !>((wn ~['a,b'])) !>(((cut:ux "" 2) ~['a,b'])))
  ==
::
++  test-cut-long-delimiter
  ;:  weld
    (expect-eq !>((wn ~['b'])) !>(((cut:ux "::" 2) ~['a::b::c'])))
  ::  a delimiter at the very end leaves an empty last field
    (expect-eq !>((wn ~[''])) !>(((cut:ux "::" 2) ~['a::'])))
  ::  a partial delimiter is not one
    (expect-eq !>((wn ~['a:b'])) !>(((cut:ux "::" 2) ~['a:b'])))
  ==
::
::  ── sed ────────────────────────────────────────────────────────────────────
::
++  test-sed
  ;:  weld
    (expect-eq !>((wn ~['xbxb'])) !>(((sed:ux "a" "x") ~['abab'])))
  ::  left to right, never overlapping
    (expect-eq !>((wn ~['ba'])) !>(((sed:ux "aa" "b") ~['aaa'])))
  ::  at both ends, and with an empty replacement
    (expect-eq !>((wn ~['-'])) !>(((sed:ux "ab" "") ~['ab-ab'])))
  ::  a replacement is not searched again
    (expect-eq !>((wn ~['aa'])) !>(((sed:ux "a" "aa") ~['a'])))
  ::  the empty pattern changes nothing
    (expect-eq !>((wn ~['abc'])) !>(((sed:ux "" "x") ~['abc'])))
  ==
::
::  ── trim ───────────────────────────────────────────────────────────────────
::
++  test-trim-each-kind
  ;:  weld
  ::  each whitespace byte alone, on each side alone
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~[' a'])))
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~['a '])))
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~['\09a'])))
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~['a\09'])))
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~['\0da'])))
    (expect-eq !>((wn ~['a'])) !>((trim:ux ~['a\0d'])))
  ==
::
++  test-trim-keeps
  ;:  weld
  ::  whitespace inside a line stays, and other bytes are not whitespace
    (expect-eq !>((wn ~['a \09b'])) !>((trim:ux ~[' a \09b\0d'])))
    (expect-eq !>((wn ~['_a_'])) !>((trim:ux ~['_a_'])))
    (expect-eq !>((wn ~[''])) !>((trim:ux ~[' \09\0d '])))
  ==
::
::  ── nl ─────────────────────────────────────────────────────────────────────
::
++  test-nl
  ;:  weld
    (expect-eq !>((wn ~['1 a' '2 ' '3 b'])) !>((nl:ux ~['a' '' 'b'])))
    (expect-eq !>((wn ~)) !>((nl:ux ~)))
  ==
::
::  ── freq ───────────────────────────────────────────────────────────────────
::
++  test-freq
  ;:  weld
  ::  most first
    %+  expect-eq  !>((wn ~['3 b' '1 a']))
    !>((freq:ux ~['b' 'a' 'b' 'b']))
  ::  ties in alphabetical order, whatever order they arrive in
    %+  expect-eq  !>((wn ~['2 c' '1 a' '1 b']))
    !>((freq:ux ~['b' 'c' 'a' 'c']))
    %+  expect-eq  !>((wn ~['2 c' '1 a' '1 b']))
    !>((freq:ux ~['c' 'a' 'c' 'b']))
    (expect-eq !>((wn ~)) !>((freq:ux ~)))
  ==
::
::  ── sum ────────────────────────────────────────────────────────────────────
::
++  test-sum
  ;:  weld
    (expect-eq !>(15) !>((sum:ux ~['12' '3'])))
  ::  numbers are read after trimming
    (expect-eq !>(15) !>((sum:ux ~[' 12\09' '\0d3 '])))
  ::  anything else counts as 0: words, signs, dotted and decimal numbers
    (expect-eq !>(4) !>((sum:ux ~['x' '4' '' '-1' '1.000' '3.5' '2x'])))
    (expect-eq !>(0) !>((sum:ux ~)))
  ==
::
::  ── json-get ───────────────────────────────────────────────────────────────
::
++  doc  `wain`~['{"a": {"b": [10, {"c": "hi"}, true]},' ' "n": null}']
::
++  test-json-get-objects
  ;:  weld
    (expect-eq !>((wn ~['"hi"'])) !>(((json-get:ux /a/b/1/c) doc)))
    (expect-eq !>((wn ~['null'])) !>(((json-get:ux /n) doc)))
  ::  the empty path is the whole document, re-encoded
    %+  expect-eq  !>((wn ~['{"a":{"b":[10,{"c":"hi"},true]},"n":null}']))
    !>(((json-get:ux ~) doc))
  ::  a missing key
    (expect-eq !>((wn ~)) !>(((json-get:ux /z) doc)))
  ==
::
++  test-json-get-arrays
  ;:  weld
  ::  first and last index, and one past the last
    (expect-eq !>((wn ~['10'])) !>(((json-get:ux /a/b/0) doc)))
    (expect-eq !>((wn ~['true'])) !>(((json-get:ux /a/b/2) doc)))
    (expect-eq !>((wn ~)) !>(((json-get:ux /a/b/3) doc)))
  ::  a key on an array, an index on an object, a step into a scalar
    (expect-eq !>((wn ~)) !>(((json-get:ux /a/b/x) doc)))
    (expect-eq !>((wn ~)) !>(((json-get:ux /a/0) doc)))
    (expect-eq !>((wn ~)) !>(((json-get:ux /a/b/0/c) doc)))
  ::  a step into null, the one json that is not a cell
    (expect-eq !>((wn ~)) !>(((json-get:ux /n/x) doc)))
  ==
::
++  test-json-get-not-json
  ;:  weld
    (expect-eq !>((wn ~)) !>(((json-get:ux /a) ~['{"a":'])))
    (expect-eq !>((wn ~)) !>(((json-get:ux ~) ~)))
  ==
::
::  ── match ──────────────────────────────────────────────────────────────────
::
++  test-match
  =/  w=wain  ~['xab' 'a b' 'ab' '' 'abx']
  ;:  weld
  ::  at the start, the middle and the end of a line; never across a gap
    (expect-eq !>((wn ~['xab' 'ab' 'abx'])) !>(((match:ux (jest 'ab')) w)))
  ::  a rule that fails partway does not match: "v" then no digit
    %+  expect-eq  !>((wn ~['v1' 'xv22']))
    !>(((match:ux ;~(plug (jest 'v') dem)) ~['v1' 'vx' 'xv22' 'v']))
  ::  a rule that can parse nothing matches every line, empty ones too
    (expect-eq !>(w) !>(((match:ux (star (just 'q'))) w)))
    (expect-eq !>((wn ~)) !>(((match:ux (jest 'zz')) w)))
  ==
::
::  ── split, paste, column ───────────────────────────────────────────────────
::
++  test-split
  ;:  weld
    (expect-eq !>((wn ~['a' 'b' 'c'])) !>(((split:ux ",") ~['a,b' 'c'])))
  ::  a delimiter at the end leaves an empty line; an empty line stays one
    (expect-eq !>((wn ~['a' '' ''])) !>(((split:ux ",") ~['a,' ''])))
    (expect-eq !>((wn ~['a,b'])) !>(((split:ux "") ~['a,b'])))
    (expect-eq !>((wn ~['a' 'b'])) !>(((split:ux "::") ~['a::b'])))
  ==
::
++  test-paste
  ;:  weld
    (expect-eq !>((wn ~['a, b, c'])) !>(((paste:ux ", ") ~['a' 'b' 'c'])))
    (expect-eq !>((wn ~['a'])) !>(((paste:ux ",") ~['a'])))
    (expect-eq !>((wn ~['ab'])) !>(((paste:ux "") ~['a' 'b'])))
    (expect-eq !>((wn ~)) !>(((paste:ux ",") ~)))
  ==
::
++  test-column
  ;:  weld
  ::  each column as wide as its widest field, two spaces apart, no padding
  ::  after a line's last field, however short the line
    %+  expect-eq  !>((wn ~['a     bb  c' 'dddd  e' '']))
    !>((column:ux ~['a bb c' 'dddd e' '']))
  ::  runs of spaces and tabs are one separator, and edges are dropped
    (expect-eq !>((wn ~['a  b'])) !>((column:ux ~[' a \09  b\09'])))
  ::  width counts characters: é is two bytes, one column
    (expect-eq !>((wn ~['é    x' 'abc  y'])) !>((column:ux ~['é x' 'abc y'])))
    (expect-eq !>((wn ~)) !>((column:ux ~)))
  ==
::
::  ── diff, comm, join ───────────────────────────────────────────────────────
::
++  test-diff
  ;:  weld
  ::  a change's removals come before its insertions, numbered in their file
    %+  expect-eq  !>((wn ~['-2 b' '+2 x' '+5 e']))
    !>((diff:ux ~['a' 'b' 'c' 'd'] ~['a' 'x' 'c' 'd' 'e']))
    (expect-eq !>((wn ~)) !>((diff:ux ~['a' 'b'] ~['a' 'b'])))
    (expect-eq !>((wn ~['+1 a' '+2 b'])) !>((diff:ux ~ ~['a' 'b'])))
    (expect-eq !>((wn ~['-1 a' '-2 b'])) !>((diff:ux ~['a' 'b'] ~)))
  ::  a change of several lines keeps their order
    %+  expect-eq  !>((wn ~['-2 b' '-3 c' '+2 x' '+3 y']))
    !>((diff:ux ~['a' 'b' 'c' 'd'] ~['a' 'x' 'y' 'd']))
  ::  numbers count on past earlier changes on both sides
    %+  expect-eq  !>((wn ~['-1 x' '-3 y' '+2 z']))
    !>((diff:ux ~['x' 'a' 'y' 'b'] ~['a' 'z' 'b']))
  ==
::
++  test-comm
  ;:  weld
    %+  expect-eq  !>((wn ~['- a' '= b' '+ c']))
    !>((comm:ux ~['b' 'a' 'b'] ~['c' 'b']))
    (expect-eq !>((wn ~['- a'])) !>((comm:ux ~['a'] ~)))
    (expect-eq !>((wn ~['+ a'])) !>((comm:ux ~ ~['a'])))
  ==
::
++  test-join
  ;:  weld
  ::  every pair, in a's order then b's, with the extra fields of both
    %+  expect-eq  !>((wn ~['1,a,X' '1,a,Z,z' '1,c,X' '1,c,Z,z']))
    !>(((join:ux ",") ~['1,a' '2,b' '1,c'] ~['1,X' '3,Y' '1,Z,z']))
  ::  a line without the delimiter is all key
    (expect-eq !>((wn ~['k' 'k,v'])) !>(((join:ux ",") ~['k'] ~['k' 'k,v'])))
    (expect-eq !>((wn ~)) !>(((join:ux ",") ~['1,a'] ~['2,a'])))
  ==
--
