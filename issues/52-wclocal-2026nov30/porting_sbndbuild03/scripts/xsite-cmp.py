#!/usr/bin/env python3
"""Issue 52: FermiGrid vs Aurora smoke, per event.  xsite-cmp.py <dir>
<dir>/aur/{s1-nov30,s2-nov30}.tsv = prod_aurora's tables (../prod_aurora/tables); <dir>/s1-fnal.tsv, s2-fnal-mc.tsv,
s2-fnal-data-{split,snap}.tsv = the FermiGrid outputs tabulated with prod_aurora's own scripts/evtable-aurora.py
(wc_blobs path pointed at the local sbnd-h5maker), so both sites use one vertex definition (T_dlvtx_call final_*).
Keys: s1 (run, subrun, event); s2 (pass, run, subrun, event, nu_index); values compared as printed strings."""
import csv, sys
X = sys.argv[1]
def rd(p): return list(csv.DictReader(open(p), delimiter='\t'))
# s1
a = {(r['run'], r['subrun'], r['event']): r for r in rd(f'{X}/aur/s1-nov30.tsv') if r['unit'].startswith('mc-cv')}
f = {(r['run'], r['subrun'], r['event']): r for r in rd(f'{X}/s1-fnal.tsv')}
cols = [c for c in next(iter(f.values())) if c[:2] in ('q_', 'n_')]
nd = [k for k in a.keys() & f.keys() if any(a[k][c] != f[k][c] for c in cols)]
print(f's1: aurora {len(a)} fnal {len(f)} common {len(a.keys() & f.keys())} differ {len(nd)} {nd[:5]}')
# s2
V = ['nue_score', 'numu_score', 'cosmict_flag', 'numu_cc_flag', 'match_isFC', 'kine_reco_Enu', 'vtx_x', 'vtx_y', 'vtx_z']
def key(r, ps): return (ps, r['run'], r['subrun'], r['event'], r['nu_index'])
for tag, aur_filter, fn in (('mc-cv', lambda r: r['unit'].startswith('mc-cv'), None), ('data', lambda r: r['unit'].startswith('data'), None)):
    A = {key(r, r['pass']): r for r in rd(f'{X}/aur/s2-nov30.tsv') if aur_filter(r)}
    if tag == 'mc-cv':
        F = {key(r, r['unit']): r for r in rd(f'{X}/s2-fnal-mc.tsv')}
    else:
        F = {key(r, 'pr'): r for r in rd(f'{X}/s2-fnal-data-split.tsv')}
        F.update({key(r, 'pr-dv2snap'): r for r in rd(f'{X}/s2-fnal-data-snap.tsv')})
    com = A.keys() & F.keys()
    d = {c: [k for k in com if A[k][c] != F[k][c]] for c in V}
    print(f's2 {tag}: aurora {len(A)} fnal {len(F)} common {len(com)} onlyA {sorted(A.keys()-F.keys())[:3]} onlyF {sorted(F.keys()-A.keys())[:3]}')
    for c in V:
        if d[c]: print(f'   {c}: {len(d[c])} differ, e.g. ' + '; '.join(f'{k} {A[k][c]} vs {F[k][c]}' for k in sorted(d[c])[:3]))
    print(f'   identical rows: {sum(1 for k in com if all(A[k][c] == F[k][c] for c in V))}/{len(com)}')
