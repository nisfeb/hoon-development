#!/usr/bin/env python3
"""Run a test file's test- arms through `vere eval`, with no ship.

A fast inner loop only: vere eval has hoon and zuse but no clay, so this
splices the /+ imports in by hand. The verdict that counts is
scripts/hoon-test-kit/hoon-test.sh on a fake ship.

usage: offline-test.py tests/lib/unix.hoon [arm ...]
"""
import glob, os, re, subprocess, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIBS = {
    'test': os.path.expanduser('~/software/zod/base/lib/test.hoon'),
    'quiz': os.path.join(HERE, 'vendor/quiz.hoon'),
    'unix': os.environ.get('UNIX_LIB') or os.path.join(HERE, 'lib/unix.hoon'),
    'unix-fuzz': os.path.join(HERE, 'lib/unix-fuzz.hoon'),
}
VERE = os.environ.get('VERE') or sorted(
    glob.glob(os.path.expanduser('~/software/vere-*-linux-x86_64')),
    key=lambda p: [int(x) for x in re.findall(r'\d+', os.path.basename(p))])[-1]


def main():
    path, only = sys.argv[1], sys.argv[2:]
    src = open(path).read()
    imports = re.search(r'^/\+\s+(.*)$', src, re.M).group(1)
    body = re.sub(r'^/\+.*$', '', src, flags=re.M)
    arms = re.findall(r'^\+\+  (test-[\w-]+)', body, re.M)
    if only:
        arms = [a for a in arms if a in only]
    pre = []
    for item in (s.strip() for s in imports.split(',')):
        if item.startswith('*'):
            pre.append('=+\n' + open(LIBS[item[1:]]).read())
        else:
            face, _, lib = item.partition('=')
            pre.append(f'=/  {face}\n' + open(LIBS[lib or face]).read())
    calls = '\n'.join(f'    [%{a} (mule |.({a}:t))]' for a in arms)
    hoon = '\n'.join(pre) + '\n=/  t\n' + body + f'''
%+  turn
  ^-  (list [term (each tang tang)])
  :~
{calls}
  ==
|=  [n=term r=(each tang tang)]
^-  [term ? wall]
?:  ?=(%| -.r)
  [n | (zing (turn (flop p.r) (cury wash [0 100])))]
[n =(~ p.r) (zing (turn p.r (cury wash [0 100])))]
'''
    if os.environ.get('DUMP'): open(os.environ['DUMP'], 'w').write(hoon)
    out = subprocess.run([VERE, 'eval'], input=hoon.encode(), capture_output=True)
    clean = lambda b: re.sub(r'\x1b\[[0-9;]*m', '', b.decode())
    noise = re.compile(r'^(loom:|lite:|eval \(run\):)')
    log = [l for l in clean(out.stderr).splitlines() if not noise.match(l)]
    res = clean(out.stdout)
    print('\n'.join(log))
    print('\n'.join(l for l in res.splitlines() if '%.y <<>>' not in l))
    ok, bad = res.count('%.y <<>>'), res.count('%.n <<')
    print(f'{ok} passed, {bad} failed, of {len(arms)}')
    sys.exit(0 if ok == len(arms) else 1)


main()
