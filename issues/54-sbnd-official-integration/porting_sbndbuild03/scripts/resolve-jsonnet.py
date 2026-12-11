import re, os, sys
P = [p for p in sys.argv[1].split(':') if p]
roots = sys.argv[2:]
rx = re.compile(r'''\b(import|importstr|importbin)\s+(['"])([^'"]+)\2''')
seen = {}
def find(name, cur):
    if cur:
        c = os.path.join(os.path.dirname(cur), name)
        if os.path.exists(c): return os.path.realpath(c)
    for p in P:
        c = os.path.join(p, name)
        if os.path.exists(c): return os.path.realpath(c)
    return None
def walk(f):
    if f in seen: return
    seen[f] = 1
    if not f.endswith(('.jsonnet', '.libsonnet')): return
    txt = re.sub(r'//[^\n]*|#[^\n]*', '', open(f, errors='replace').read())
    for _, _, n in rx.findall(txt):
        g = find(n, f)
        if g is None: print('UNRESOLVED', n, 'from', f, file=sys.stderr); continue
        walk(g)
for r in roots:
    g = find(r, None); print('ROOT', r, '->', g, file=sys.stderr); walk(g)
for f in sorted(seen): print(f)
