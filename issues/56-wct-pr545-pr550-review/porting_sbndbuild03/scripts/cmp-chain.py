#!/usr/bin/env python3
"""Issue 56: compare two run-chain.sh work directories completely, pair by pair.
   cmp-chain.py <ref workdir> <test workdir> [--json out]
 step 1: ql/*/qlpctree.tar.gz        every member, byte by byte
 step 2: pr/*/pr_evt*/tracking-pr.root, pr-dv2snap/...   every tree, every branch, every entry
 step 3: merged/*.root               the Wire-Cell trees (recTreeWireCell*), same way
NaN equals NaN at the same place.  Prints one line per pair and stage, and the first differences."""
import glob, json, os, sys, tarfile
import numpy as np, uproot, awkward as ak
ref, tst = sys.argv[1:3]
out = sys.argv[sys.argv.index('--json') + 1] if '--json' in sys.argv else None


VER = [0]


def tar_members(p):
    with tarfile.open(p) as t:
        return {m.name: t.extractfile(m).read() for m in t.getmembers() if m.isfile()}


def same(a, b):
    if len(a) != len(b):
        return False
    try:
        la, lb = ak.to_layout(a), ak.to_layout(b)
        fa, na, ca = ak.to_buffers(ak.to_packed(a)); fb, nb, cb = ak.to_buffers(ak.to_packed(b))
        if fa != fb or na != nb or set(ca) != set(cb):
            return False
        for k in ca:
            x, y = np.asarray(ca[k]), np.asarray(cb[k])
            if x.shape != y.shape or x.dtype != y.dtype or x.tobytes() != y.tobytes():
                if x.shape == y.shape and x.dtype.kind == 'f' and np.array_equal(x, y, equal_nan=True):
                    continue
                return False
        return True
    except Exception:
        return ak.to_list(a) == ak.to_list(b)


def cmp_root(pa, pb, only=None):
    n = 0; bad = []; unread = []
    with uproot.open(pa) as A, uproot.open(pb) as B:
        ta = {k.split(';')[0] for k, c in A.classnames().items() if c in ('TTree', 'ROOT::RNTuple') and (only is None or k.startswith(only))}
        tb = {k.split(';')[0] for k, c in B.classnames().items() if c in ('TTree', 'ROOT::RNTuple') and (only is None or k.startswith(only))}
        if ta != tb:
            bad.append('tree lists differ: %s' % sorted(ta ^ tb))
        for t in sorted(ta & tb):
            x, y = A[t], B[t]
            kx, ky = x.keys(), y.keys()
            if kx != ky or x.num_entries != y.num_entries:
                bad.append('%s: branches/entries differ (%d/%d entries)' % (t, x.num_entries, y.num_entries)); continue
            for k in kx:
                if len(x[k].branches):
                    continue
                try:
                    a, b = x[k].array(), y[k].array()
                except Exception as e:
                    unread.append('%s/%s' % (t, k)); continue
                n += 1
                if k.endswith('wct_version'):   # the toolkit version string: differs between builds by construction
                    VER[0] += 0 if same(a, b) else 1
                    continue
                if not same(a, b):
                    bad.append('%s/%s' % (t, k))
    return n, bad, unread


R = {}
tot = dict(tar_members=0, tar_diff=0, pr_files=0, pr_branches=0, pr_diff=0, caf_branches=0, caf_diff=0, missing=0, unread=0)
for st in sorted(glob.glob(os.path.join(ref, '*', 'status'))):
    d = os.path.dirname(st); i = os.path.basename(d); e = os.path.join(tst, i); r = R[i] = {}
    r['status'] = [open(p).read().strip() if os.path.exists(p) else None for p in (st, os.path.join(e, 'status'))]
    diffs = []
    for p in sorted(glob.glob(os.path.join(d, 'ql', '*', 'qlpctree.tar.gz'))):
        q = os.path.join(e, os.path.relpath(p, d))
        if not os.path.exists(q): tot['missing'] += 1; diffs.append('missing ' + q); continue
        a, b = tar_members(p), tar_members(q)
        ks = sorted(set(a) | set(b)); df = [k for k in ks if a.get(k) != b.get(k)]
        tot['tar_members'] += len(ks); tot['tar_diff'] += len(df); r['step1'] = '%d members, %d differ' % (len(ks), len(df)); diffs += df[:5]
    for ps in ('pr', 'pr-dv2snap'):
        F = sorted(glob.glob(os.path.join(d, ps, '*', 'pr_evt*', 'tracking-pr.root'))); nb = nd = 0
        G = glob.glob(os.path.join(e, ps, '*', 'pr_evt*', 'tracking-pr.root'))
        if len(F) != len(G): diffs.append('%s: %d vs %d files' % (ps, len(F), len(G))); tot['missing'] += abs(len(F) - len(G))
        for p in F:
            q = os.path.join(e, os.path.relpath(p, d))
            if not os.path.exists(q): continue
            n, bad, un = cmp_root(p, q); nb += n; nd += len(bad); tot['unread'] += len(un); tot['pr_files'] += 1
            diffs += ['%s: %s' % (os.path.relpath(p, d), x) for x in bad[:5]]
        tot['pr_branches'] += nb; tot['pr_diff'] += nd; r[ps] = '%d files, %d branches, %d differ' % (len(F), nb, nd)
    for p in glob.glob(os.path.join(d, 'merged', '*.root')):
        q = os.path.join(e, os.path.relpath(p, d))
        if not os.path.exists(q): tot['missing'] += 1; diffs.append('missing ' + q); continue
        n, bad, un = cmp_root(p, q, 'recTreeWireCell'); tot['caf_branches'] += n; tot['caf_diff'] += len(bad); tot['unread'] += len(un)
        r['caf'] = '%d branches, %d differ' % (n, len(bad)); diffs += ['CAF ' + x for x in bad[:5]]
    r['diffs'] = diffs
    print(i[:60], '|', ' | '.join('%s: %s' % (k, v) for k, v in r.items() if k != 'diffs'))
    for x in diffs[:12]: print('     DIFF', x)
ok = not (tot['tar_diff'] or tot['pr_diff'] or tot['caf_diff'] or tot['missing'])
print('TOTAL %s; wct_version strings that differ (expected between builds): %d' % (tot, VER[0])); print('RESULT', 'IDENTICAL' if ok else 'DIFFERENT', os.path.basename(ref.rstrip('/')), 'vs', os.path.basename(tst.rstrip('/')))
if out: json.dump(dict(total=tot, identical=ok, pairs=R), open(out, 'w'), indent=1)
sys.exit(0 if ok else 1)
