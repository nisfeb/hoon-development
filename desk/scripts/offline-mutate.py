#!/usr/bin/env python3
"""Mutants hoon-mutate.py has no operator for (PLAYBOOK "Not built yet":
arithmetic and list operations), run offline through vere eval.

A dropped call becomes `same` (identity), so it still builds. Each mutant
is one textual swap at one site in lib/unix.hoon. lib/unix.hoon itself is
never written. Verdicts: killed (a suite failed), SURVIVED,
no-build (every arm "failed" because nothing compiled).

usage: offline-mutate.py
"""
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(HERE, 'lib/unix.hoon')
# mutants go to a copy, so a kit run reading lib/unix.hoon meanwhile is safe
LIB = os.path.join(os.environ.get('TMPDIR', '/tmp'), 'unix-mutant.hoon')
SUITES = ['tests/lib/unix.hoon', 'tests/lib/unix-prop.hoon']
SWAPS = [
    ('(scag ', '(slag '), ('(slag ', '(scag '),
    ('(skim ', '(skip '), ('(skip ', '(skim '),
    ('(min ', '(max '), ('(dec ', '(same '), ('+(', '(same '),
    ('aor', 'gor'), ('(flop ', '(same '), ('(cass ', '(same '),
    ('=/  i=@ud  1', '=/  i=@ud  0'), ('[1 i.w]', '[0 i.w]'),
    ('?~  pat  &', '?~  pat  |'), ('?@  j  ~', '?@  j  `j'),
    ('(gte ', '(gth '), ('(add ', '(sub '),
    ('"  " t', '" " t'), ('(snip ', '(same '), ('(rear w) ","', '(rear w) ""'),
    ('?~(t.items i.items (comma i.items))', '?~(t.items (comma i.items) i.items)'),
    ('(trip (en:json:html s+k))', '(trip k)'), ('(crip (scag ', '(crip (slag '),
    ('(add 2 ', '(add 1 '), ('(dis c 192)', '(dis c 128)'), ("'-' '='", "'=' '-'"),
    ('(weld r r2)', '(weld r2 r)'), ('(max ', '(min '), ('?:  ?=(^ q.e)  &', '?:  ?=(^ q.e)  |'),
    ('?~  t  |', '?~  t  &'), ('?~  w  ~\n', '?~  w  ~[\'\']\n'),
]


def run(path):
    out = subprocess.run([sys.executable, os.path.join(HERE, 'scripts/hoon-test-kit/offline-test.py'), path],
                         capture_output=True, text=True, cwd=HERE,
                         env={**os.environ, 'OFFLINE_LIB_unix': LIB})
    m = re.search(r'(\d+) passed, (\d+) failed, of (\d+)', out.stdout)
    return (int(m.group(1)), int(m.group(3))) if m else (0, -1)


def main():
    clean = open(SRC).read()
    lines = clean.split('\n')
    sites = [(n, old, new) for n, l in enumerate(lines)
             if not l.lstrip().startswith('::')
             for old, new in SWAPS for _ in range(l.count(old))]
    sites = sorted(set(sites))
    tally = {}
    try:
        for n, old, new in sites:
            mut = lines[:]
            mut[n] = mut[n].replace(old, new, 1)
            open(LIB, 'w').write('\n'.join(mut))
            res = [run(s) for s in SUITES]
            if all(p == 0 for p, _ in res):
                v = 'no-build'
            elif all(p == t for p, t in res):
                v = 'SURVIVED'
            else:
                v = 'killed'
            tally[v] = tally.get(v, 0) + 1
            print(f'{v:9} unix:{n + 1}  {old.strip()} -> {new.strip()}   {lines[n].strip()}', flush=True)
    finally:
        os.remove(LIB)
    print(tally)


main()
