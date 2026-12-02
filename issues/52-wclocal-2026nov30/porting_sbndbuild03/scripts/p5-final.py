#!/usr/bin/env python3
"""Issue 52: the final state of every WCLocal2026Nov30 P5 pair, and the plan for the copy of the merged CAFs to
persistent (porting_sbndbuild03).  As issue 48's caf-copy-plan.py + p5-not-ok-pairs.tsv, in one pass.
usage: p5-final.py <lists dir> [procs]
Reads lists/full-<s>-<mode>.tsv (the production lists), lists/p5-inputs/retry-ids-<s>.txt (pairs resubmitted by
`submit-p30.sh retry`), and on scratch each pair's <id>.done (first line: status) in <s>/<id>/ and <s>-mem8g/<id>/.
A pair with no .done but all four outputs is OK when its logs tar says so (the job ended before the marker was
copied; job.sh counts such a pair as finished).  Wire-Cell event counts of a non-OK pair (and of a -mem8g pair)
come from cost/collect.out (split pass) and cost/collect-pr-dv2snap.out (snap pass) in its logs tar.
Writes into <lists dir>:
  final-pairs.tsv     sample id mode events first_status first_split first_snap final_status from final_split final_snap cause
  p5-not-ok-pairs.tsv the pairs whose first try was not OK (same columns as issue 48's)
  caf-copy-plan.tsv   sample id src dst from status   (one merged CAF per pair; EMPTY pairs have none)"""
import sys, os, glob, json, tarfile, collections
from multiprocessing import get_context
SCR = '/pnfs/sbnd/scratch/users/yuhw/prod-fermigrid/WCLocal2026Nov30'
PER = '/pnfs/sbnd/persistent/users/yuhw/prod-fermigrid/WCLocal2026Nov30'
SAMPLES = ['mc-cv', 'mc-nuecc', 'beam-off', 'run3bnb', 'opendata', 'mc-ncdr']
L = sys.argv[1]; procs = int(sys.argv[2]) if len(sys.argv) > 2 else 16

def done_status(d, i):
    try: return open(f'{d}/{i}.done').readline().rstrip('\n').split('\t')[1].split()[0]
    except Exception: return None

def logs_info(d, i):
    """status line, split / snap complete counts, and the failure lines of the newest logs tar of the pair"""
    tars = sorted(glob.glob(f'{d}/{i}.logs*.tar.gz'), key=lambda p: (p.count('.try'), p))
    if not tars: return None, None, None, ''
    out = {}
    try:
        with tarfile.open(tars[-1]) as t:
            for m in ('status', 'cost/collect.out', 'cost/collect-pr-dv2snap.out', 'run_pair.log'):
                try: out[m] = t.extractfile(m).read().decode()
                except Exception: out[m] = ''
    except Exception: return None, None, None, ''
    def cnt(s):
        try: return json.loads(s)['complete']
        except Exception: return None
    bad = [l.split(' ', 2)[2] for l in out['run_pair.log'].splitlines()
           if (' rc ' in l and ' rc 0' not in l) or 'skipping event' in l]
    return out['status'].strip(), cnt(out['cost/collect.out']), cnt(out['cost/collect-pr-dv2snap.out']), '; '.join(bad)

def cause_of(fails):
    c = []
    if 'rc 137' in fails: c.append('step %s killed at the slot memory limit (rc 137)' % ('2' if 'step2' in fails else '1'))
    if 'rc 139' in fails: c.append('step 1 lar segfault, event skipped')
    if 'rc 124' in fails: c.append('timeout (rc 124)' + (', event skipped' if 'skipping event' in fails else ''))
    return '; '.join(c)

def one(a):
    s, i, mode, nev = a
    d, m = f'{SCR}/{s}/{i}', f'{SCR}/{s}-mem8g/{i}'
    st1 = done_status(d, i); n1 = n2 = None; fails = ''
    names = os.listdir(d) if os.path.isdir(d) else []
    if st1 is None and len(names) >= 4 and any(n.endswith('.wc.flat.caf.root') for n in names):
        ls, n1, n2, fails = logs_info(d, i)
        st1 = 'OK' if ls == 'OK' else 'NODONE'
    if st1 in ('PARTIAL', 'FAIL'): _, n1, n2, fails = logs_info(d, i)
    if st1 == 'OK': n1 = n2 = nev
    if st1 == 'EMPTY': n1 = n2 = 0
    stm = done_status(m, i); r = None
    if stm is not None:
        _, a1, a2, f2 = logs_info(m, i); r = (stm, a1, a2, f2)
    return s, i, mode, nev, st1, n1, n2, r, fails

rows = []
for s in SAMPLES:
    for mode in ('full', 'step2'):
        f = f'{L}/full-{s}-{mode}.tsv'
        if not os.path.exists(f): continue
        for l in open(f):
            if l.startswith('#'): continue
            x = l.rstrip('\n').split('\t'); rows.append((s, x[0], mode, int(x[4]) if x[4].isdigit() else 0))
retry = {(s, l.strip()) for s in SAMPLES for f in glob.glob(f'{L}/p5-inputs/retry-ids-{s}.txt') for l in open(f) if l.strip()}
with get_context('fork').Pool(procs) as p: res = p.map(one, rows, chunksize=50)

fin = open(f'{L}/final-pairs.tsv', 'w'); nok = open(f'{L}/p5-not-ok-pairs.tsv', 'w'); plan = open(f'{L}/caf-copy-plan.tsv', 'w')
hdr = '#sample\tid\tmode\tevents\tfirst_status\tfirst_split\tfirst_snap\tfinal_status\tfrom\tfinal_split\tfinal_snap\tcause\n'
fin.write(hdr); nok.write(hdr)
tot = collections.Counter()
for s, i, mode, nev, st1, n1, n2, r, fails in res:
    first = st1 or 'NOTRUN'; frm = 'orig'; fst, f1, f2, cause = st1, n1, n2, cause_of(fails)
    if (s, i) in retry:
        # the retry (1 pair per job) wrote into the same folder; the first try either never started the pair
        # (no folder: listing / input-copy failure) or failed in step 1 (logs only, now <id>.logs.tar.gz)
        first = 'FAIL' if os.path.exists(f'{SCR}/{s}/{i}/{i}.logs.try2.tar.gz') else 'NOTRUN'
        if first == 'FAIL':
            with tarfile.open(f'{SCR}/{s}/{i}/{i}.logs.tar.gz') as t: lg = t.extractfile('run_pair.log').read().decode()
            cause = cause_of('; '.join(l for l in lg.splitlines() if ' rc ' in l or 'skipping' in l))
            if 'precheck' in lg and not cause: cause = 'precheck timeout (rc 124)'
            elif 'precheck' in lg: cause += ' (precheck)'
        else: cause = 'never started in its first job (destination listing or input copy failed)'
        cause = (cause + '; ' if cause else '') + 'rerun OK (submit-p30.sh retry)' if fst == 'OK' else cause
    if st1 == 'OK' and not os.path.exists(f'{SCR}/{s}/{i}/{i}.done'):
        first = 'OK'; cause = 'OK, but the job ended before <id>.done was copied (all four outputs there)'
    if r is not None:
        frm, (fst, f1, f2, f2fails) = 'mem8g', r
        cause = (cause + '; ' if cause else '') + ('recovered at 8 GB (<sample>-mem8g)' if fst == 'OK'
                                                    else '8 GB rerun still PARTIAL: ' + cause_of(f2fails))
        if fst == 'OK': f1 = f2 = nev
    line = f'{s}\t{i}\t{mode}\t{nev}\t{first}\t{n1 if (s, i) not in retry else 0}\t{n2 if (s, i) not in retry else 0}\t{fst}\t{frm}\t{f1}\t{f2}\t{cause}\n'
    fin.write(line)
    if first != 'OK' and first != 'EMPTY' or cause.startswith('OK, but'): nok.write(line)
    tot[s, fst] += 1; tot[s, 'events'] += nev; tot[s, 'split'] += f1 or 0; tot[s, 'snap'] += f2 or 0
    if fst == 'EMPTY': continue
    d = f'{SCR}/{s}-mem8g/{i}' if frm == 'mem8g' else f'{SCR}/{s}/{i}'
    cafs = glob.glob(f'{d}/*.wc.flat.caf.root')
    if len(cafs) != 1: print('no/multiple CAF', s, i, cafs, file=sys.stderr); continue
    plan.write(f'{s}\t{i}\t{cafs[0]}\t{PER}/{s}/{i}/{os.path.basename(cafs[0])}\t{frm}\t{fst}\n'); tot[s, 'planned'] += 1
for f in (fin, nok, plan): f.close()
for s in SAMPLES: print(s, {k[1]: v for k, v in tot.items() if k[0] == s})
