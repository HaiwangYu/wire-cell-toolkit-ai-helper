#!/exp/sbnd/app/users/yuhw/wire-cell-python/venv/bin/python
"""Compare Dec30-pilot outputs with WCLocal2026Nov30 for the same pairs, value by value.
   cmp-pilot.py <pair id>     (one pair per process: run several in parallel)
Every branch of every tree in the merged CAF; names holding a path, time or version string are listed, not failed."""
import sys, glob, uproot, numpy as np, awkward as ak
i = sys.argv[1]
new = glob.glob('/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30-pilot/mc-cv/%s/*.caf.root' % i)
old = glob.glob('/pnfs/sbnd/persistent/users/yuhw/prod-fermigrid/WCLocal2026Nov30/mc-cv/%s/*.caf.root' % i)
if len(new) != 1 or len(old) != 1: print(i, 'MISSING new', len(new), 'old', len(old)); sys.exit(1)
a, b = uproot.open(new[0]), uproot.open(old[0])
ka = {k for k, c in a.classnames().items() if c == 'TTree'}; kb = {k for k, c in b.classnames().items() if c == 'TTree'}
nb = nd = nu = 0; diff = []; unread = []
if ka != kb: diff.append('tree lists differ: %s' % (ka ^ kb))
for k in sorted(ka & kb):
    ta, tb = a[k], b[k]
    if ta.num_entries != tb.num_entries or set(ta.keys()) != set(tb.keys()): diff.append(k + ' entries/branches'); continue
    for br in ta.keys():
        if ta[br].branches: continue
        try: x, y = ta[br].array(), tb[br].array()
        except Exception: nu += 1; unread.append(k + '/' + br); continue
        nb += 1
        same = ak.to_list(ak.num(x, axis=0)) == ak.to_list(ak.num(y, axis=0))
        if same:
            fx, fy = ak.flatten(x, axis=None), ak.flatten(y, axis=None)
            same = len(fx) == len(fy)
            if same and ak.to_list(x) != ak.to_list(y):
                u, v = np.asarray(fx), np.asarray(fy)      # NaN equals NaN at the same place
                same = u.dtype.kind == 'f' and v.dtype.kind == 'f' and np.array_equal(u, v, equal_nan=True)
        if not same: nd += 1; diff.append(k + '/' + br)
print(i, 'branches', nb, 'different', nd, 'unread', nu, 'NO DIFFERENCE' if not diff else 'DIFFERENT', diff[:8], 'unread:', unread)
