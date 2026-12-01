#!/usr/bin/env python3
"""Issue 52: compare two evtable.py tables keyed by (run, subrun, event, cand).
   cmp-evtables.py <A.tsv> <B.tsv> [--tol 1e-6]   prints, per column, how many rows differ and the largest |A-B|,
   and for the selection columns the events that cross the cuts (nue_score > 3.06, numu_score > 0.985: Xuyang's
   operating points) in A vs B."""
import sys, csv, math
a_, b_ = sys.argv[1], sys.argv[2]
tol = float(sys.argv[sys.argv.index('--tol') + 1]) if '--tol' in sys.argv else 1e-6
def load(p):
    with open(p) as f:
        r = csv.DictReader(f, delimiter='\t')
        return {(x['run'], x['subrun'], x['event'], x['cand']): {k: float(v) for k, v in x.items() if k not in ('run', 'subrun', 'event', 'cand')} for x in r}
A, B = load(a_), load(b_)
ka, kb = set(A), set(B)
print(f'rows A {len(A)}  B {len(B)}  common {len(ka & kb)}  only A {len(ka - kb)}  only B {len(kb - ka)}')
cols = list(next(iter(A.values())).keys())
for c in cols:
    d = [abs(A[k][c] - B[k][c]) for k in ka & kb if not (math.isnan(A[k][c]) and math.isnan(B[k][c]))]
    nd = sum(1 for x in d if not x <= tol)
    print(f'  {c:16s} differ {nd:4d}/{len(d)}  max|d| {max([x for x in d if not math.isnan(x)] or [0]):.4g}')
for c, cut in (('nue_score', 3.06), ('numu_score', 0.985)):
    sa = {k for k in ka & kb if A[k][c] > cut}; sb = {k for k in ka & kb if B[k][c] > cut}
    print(f'  {c} > {cut}: A {len(sa)}  B {len(sb)}  only A {sorted(sa - sb)}  only B {sorted(sb - sa)}')
