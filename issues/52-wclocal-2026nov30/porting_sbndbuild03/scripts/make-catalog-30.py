#!/usr/bin/env python3
"""Issue 52: the WCLocal2026Nov30 catalog lists, from the persistent CAF copies (porting_sbndbuild03).
As issue 48's make-catalog.py, with the Nov16 catalog as the earlier events list.
usage: make-catalog-30.py <lists dir> <outdir> [procs]
Inputs in <lists dir>: full-<s>-<mode>.tsv (production lists), final-pairs.tsv and caf-copy-plan.tsv (p5-final.py),
caf-copy-verify.tsv (caf-copy.sh verify; every planned copy must be OK).
Per sample <s> it writes, into <outdir>:
  pairs-<s>.tsv            id reality reco1 caf reco1_events
  status-<s>.tsv           id status from caf_events wc_split wc_snap cause
  events-<s>.tsv.gz        pair_id run subrun event wc_split wc_snap caf
  <s>.merged-caf.txt       persistent CAF paths
  <s>.tracking-pr-scratch.txt, <s>.qlpctree-scratch.txt   scratch paths (from each pair's <id>.done file list; the
                           step-1 tar of a step-2-only data pair is the kept Nov16-era one, column 6 of its list)
Speed: the recTree of a merged CAF is the official CAF, unchanged, and Nov30 ran the same pairs as Nov16, so for an
OK pair whose Nov16 events list has as many events as Nov16's CAF the run/subrun/event come from that list with
wc_split = wc_snap = 1.  Read from the CAF (uproot): every pair that is not OK, every -mem8g pair, every pair whose
first try had no <id>.done, and a random check sample of the others (WC_CHECK_N, default 150), which must agree."""
import sys, os, gzip, glob, random, collections
import multiprocessing
Pool = multiprocessing.get_context("fork").Pool
import uproot
L, out = sys.argv[1:3]; procs = int(sys.argv[3]) if len(sys.argv) > 3 else 8
SCR = '/pnfs/sbnd/scratch/users/yuhw/prod-fermigrid/WCLocal2026Nov30'
N16 = '/pnfs/sbnd/persistent/users/yuhw/prod-fermigrid/WCLocal2026Nov16/lists'
SAMPLES = ['mc-cv', 'mc-nuecc', 'beam-off', 'run3bnb', 'opendata', 'mc-ncdr']

def read(row):
    s, i, src, dst = row[:4]
    try:
        with uproot.open(dst) as f:
            h = f['recTree'].arrays(['rec.hdr.run', 'rec.hdr.subrun', 'rec.hdr.evt'], library='np')
            v1 = f['recTreeWireCell']['wc.valid'].array(library='np')
            v2 = f['recTreeWireCell_dv2snap']['wc.valid'].array(library='np')
        return s, i, [(int(a), int(b), int(c), int(x), int(y)) for a, b, c, x, y in
                      zip(h['rec.hdr.run'], h['rec.hdr.subrun'], h['rec.hdr.evt'], v1, v2)], None
    except Exception as e:
        return s, i, None, repr(e)

def done_files(d, i):
    try: return [l.rstrip('\n').split('\t')[2] for l in open(f'{d}/{i}.done') if l.startswith('file\t')]
    except Exception: return None

rows = [l.rstrip('\n').split('\t') for l in open(f'{L}/caf-copy-plan.tsv')]
ver = {(r[0], r[1]): r[5] for r in (l.rstrip('\n').split('\t') for l in open(f'{L}/caf-copy-verify.tsv'))}
bad = [(r[0], r[1]) for r in rows if ver.get((r[0], r[1])) != 'OK']
if bad: sys.exit(f'{len(bad)} copies not verified OK, e.g. {bad[:3]}')
fin = {(r[0], r[1]): r for r in (l.rstrip('\n').split('\t') for l in open(f'{L}/final-pairs.tsv') if not l.startswith('#'))}

known, n16caf = collections.defaultdict(list), {}
for s in SAMPLES:
    for l in gzip.open(f'{N16}/events-{s}.tsv.gz', 'rt'):
        if l.startswith('#'): continue
        x = l.split('\t'); known[s, x[0]].append((int(x[1]), int(x[2]), int(x[3]), 1, 1))
    for l in open(f'{N16}/status-{s}.tsv'):
        if l.startswith('#'): continue
        x = l.split('\t'); n16caf[s, x[0]] = int(x[3])
must = set()
for r in rows:
    k = (r[0], r[1]); f = fin[k]
    if r[5] != 'OK' or r[4] == 'mem8g' or f[4] != 'OK' or f[11].startswith('OK, but') or len(known[k]) != n16caf.get(k, -1):
        must.add(k)
fromlist = {(r[0], r[1]): known[r[0], r[1]] for r in rows if (r[0], r[1]) not in must}
check = set(random.Random(52).sample(sorted(fromlist), min(int(os.environ.get('WC_CHECK_N', 150)), len(fromlist))))
os.makedirs(out, exist_ok=True)
CACHE = f'{out}/.events-cache.tsv.gz'
cache = collections.defaultdict(list)
if os.path.exists(CACHE):
    seen = set()
    for l in gzip.open(CACHE, 'rt'):
        if l in seen: continue
        seen.add(l); d, *x = l.rstrip('\n').split('\t'); cache[d].append(tuple(int(v) for v in x)) if x else cache[d]
todo = [r for r in rows if r[3] not in cache and ((r[0], r[1]) in must or (r[0], r[1]) in check)]
print(len(fromlist), 'pairs from the Nov16 lists,', len(check), 'also read as a check;', len(must), 'must be read;',
      len(todo), 'to read now', file=sys.stderr)
with Pool(procs) as p: res = p.map(read, todo, chunksize=4)
with gzip.open(CACHE, 'at') as c:
    for (s, i, e, err), r in zip(res, todo):
        if err: continue
        c.write(r[3] + '\n' if not e else ''.join(r[3] + '\t' + '\t'.join(map(str, x)) + '\n' for x in e))
        cache[r[3]] = e
errs = [(s, i, err) for s, i, e, err in res if err]
if errs: sys.exit(f'{len(errs)} CAFs unreadable, e.g. {errs[:3]}')
ev = {(r[0], r[1]): cache[r[3]] for r in rows if r[3] in cache}
badc = [k for k in check if k in ev and sorted(ev[k]) != sorted(fromlist[k])]
if badc: sys.exit(f'{len(badc)} check pairs disagree with the Nov16 list, e.g. {badc[:3]}')
print('check pairs read:', sum(k in ev for k in check), 'all agree', file=sys.stderr)
for k, e in fromlist.items(): ev.setdefault(k, e)
byp = {(r[0], r[1]): r for r in rows}
tot = collections.Counter()
for s in SAMPLES:
    lst = []
    for kind in ('step2', 'full'):
        f = f'{L}/full-{s}-{kind}.tsv'
        if os.path.exists(f): lst += [l.rstrip('\n').split('\t') for l in open(f) if not l.startswith('#')]
    with open(f'{out}/pairs-{s}.tsv', 'w') as o:
        o.write('#id\treality\treco1\tcaf\treco1_events\n')
        for r in sorted(lst): o.write('\t'.join(r[:5]) + '\n')
    st = open(f'{out}/status-{s}.tsv', 'w'); st.write('#id\tstatus\tfrom\tcaf_events\twc_split\twc_snap\tcause\n')
    eo = gzip.open(f'{out}/events-{s}.tsv.gz', 'wt'); eo.write('#pair_id\trun\tsubrun\tevent\twc_split\twc_snap\tcaf\n')
    mc, tp, qp = (open(f'{out}/{s}.{x}.txt', 'w') for x in ('merged-caf', 'tracking-pr-scratch', 'qlpctree-scratch'))
    for r in sorted(lst):
        i = r[0]; k = (s, i); f = fin[k]
        if k not in byp:
            st.write(f'{i}\t{f[7]}\t-\t0\t0\t0\t{f[11] or "no events in reco1 or CAF"}\n'); tot[s, f[7]] += 1; continue
        _, _, src, dst, frm, status = byp[k]; e = ev[k]
        n1 = sum(x[3] for x in e); n2 = sum(x[4] for x in e)
        if status == 'OK' and (n1 != len(e) or n2 != len(e)): status = 'OK?'
        st.write(f'{i}\t{status}\t{frm}\t{len(e)}\t{n1}\t{n2}\t{f[11]}\n')
        for a, b, c, x, y in e: eo.write(f'{i}\t{a}\t{b}\t{c}\t{x}\t{y}\t{dst}\n')
        mc.write(dst + '\n'); d = os.path.dirname(src)
        names = done_files(d, i) or [os.path.basename(p) for p in glob.glob(f'{d}/{i}.*')]
        tp.write(''.join(f'{d}/{n}\n' for n in names if n.endswith('.tracking-pr.tar')))
        if len(r) > 5 and r[5]: qp.write(r[5] + '\n')   # step-2-only pair: the kept step-1 tar
        else: qp.write(''.join(f'{d}/{n}\n' for n in sorted(names) if '.qlpctree' in n))
        tot[s, 'caf'] += len(e); tot[s, 'split'] += n1; tot[s, 'snap'] += n2; tot[s, status] += 1
    for x in (st, eo, mc, tp, qp): x.close()
    print(s, {k[1]: v for k, v in tot.items() if k[0] == s})
