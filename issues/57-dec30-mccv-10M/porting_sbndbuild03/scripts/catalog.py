#!/usr/bin/env python3
"""Dec30: the catalog lists of one batch, from read-caf.sh, which opens every merged CAF.
usage: check-batch.sh, read-caf.sh, then catalog.py <batch>     inputs: lists/<batch>.tsv, lists/<batch>.recovered-8gb.txt
Writes catalog/<batch>/: pairs.tsv, status.tsv, events.tsv.gz, merged-caf.txt, qlpctree-scratch.txt,
tracking-pr-scratch.txt, not-ok-pairs.tsv.  Same columns as Nov30's lists.  Exits 1 on any unreadable CAF, duplicate
event, size different from <id>.done, or OK pair with an event lacking Wire-Cell output."""
import sys, os, gzip, collections
D = '/exp/sbnd/data/users/yuhw/wcl-dec30'; B = sys.argv[1]
P = f'/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/{B}'
def load():
    """scan/<batch>/{ls,done,rse}.txt, made by check-batch.sh and read-caf.sh -> {id: (status, caf, tars, events, size)}, [(id, problem)]"""
    S = f'{D}/scan/{B}'; done = collections.defaultdict(list); ev = collections.defaultdict(list); size = {}; bad = []; out = {}
    for l in open(f'{S}/done.txt'): k, v = l.rstrip('\n').split('.done:', 1); done[k.split('/')[0]].append(v.split('\t'))
    for l in open(f'{S}/ls.txt'): p, n = l.rstrip('\n').split('\t'); size[p] = int(n)
    for l in open(f'{S}/rse.txt'):
        x = l.rstrip('\n').split('\t')
        if x[0] == 'ERR': bad.append((x[1], x[2]))
        else: ev[x[0]].append(tuple(map(int, x[1:])))
    for i, L in done.items():
        files = {v[2]: int(v[1]) for v in L if v[0] == 'file'}; caf = [n for n in files if n.endswith('.wc.flat.caf.root')]
        if len(caf) != 1: bad.append((i, f'{len(caf)} CAFs')); continue
        p = f'{i}/{caf[0]}'; tars = next(v[1] for v in L if v[0] == 'tars')
        if size.get(p) != files[caf[0]]: bad.append((i, 'size')); continue
        if p not in ev: bad.append((i, 'no events')); continue
        out[i] = (L[0][1], f'{P}/{p}', [f'{tars}/{n}' for n in sorted(files) if '.qlpctree' in n or n.endswith('.tracking-pr.tar')], ev[p], files[caf[0]])
    return out, bad
if __name__ == '__main__':
    rows = sorted(l.rstrip('\n').split('\t') for l in open(f'{D}/lists/{B}.tsv') if not l.startswith('#'))
    rec = {l.strip() for l in open(f'{D}/lists/{B}.recovered-8gb.txt')}
    o = f'{D}/catalog/{B}'; os.makedirs(o, exist_ok=True); res, bad = load()
    bad += [(r[0], 'missing') for r in rows if r[0] not in res]
    w = lambda n: open(f'{o}/{n}', 'w')
    pt, st, nk, mc, qp, tp = map(w, ('pairs.tsv', 'status.tsv', 'not-ok-pairs.tsv', 'merged-caf.txt', 'qlpctree-scratch.txt', 'tracking-pr-scratch.txt'))
    ev = gzip.open(f'{o}/events.tsv.gz', 'wt'); hd = '#id\tstatus\tfrom\tcaf_events\twc_split\twc_snap\n'
    pt.write('#id\treality\treco1\tcaf\treco1_events\n'); st.write(hd); nk.write(hd); ev.write('#pair_id\trun\tsubrun\tevent\twc_split\twc_snap\tcaf\n')
    c = collections.Counter(); seen = collections.Counter()
    for r in rows:
        pt.write('\t'.join(r[:5]) + '\n')
        if r[0] not in res: continue
        s, p, tars, e, size = res[r[0]]; a, b = sum(x[3] for x in e), sum(x[4] for x in e)
        l = f"{r[0]}\t{s}\t{'mem8g' if r[0] in rec else 'orig'}\t{len(e)}\t{a}\t{b}\n"; st.write(l)
        if s != 'OK' or r[0] in rec: nk.write(l)
        if s == 'OK' and not a == b == len(e): bad.append((r[0], 'OK but events without Wire-Cell'))
        if len(e) != int(r[4]): c['pairs with CAF events != reco1 events'] += 1
        for x in e: ev.write('\t'.join(map(str, (r[0],) + x + (p,))) + '\n'); seen[x[:3]] += 1
        mc.write(p + '\n'); qp.writelines(t + '\n' for t in tars if '.qlpctree' in t); tp.writelines(t + '\n' for t in tars if t.endswith('.tracking-pr.tar'))
        c[s] += 1; c['events'] += len(e); c['split'] += a; c['snap'] += b; c['bytes'] += size
    for f in (pt, st, nk, mc, qp, tp, ev): f.close()
    print(dict(c)); print('duplicate run/subrun/event:', sum(v > 1 for v in seen.values())); print(len(bad), 'bad', bad[:20])
    sys.exit(bool(bad))
