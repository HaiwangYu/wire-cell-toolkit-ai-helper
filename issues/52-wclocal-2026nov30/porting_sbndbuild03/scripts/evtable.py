#!/usr/bin/env python3
"""Issue 52: per-event table of the step-2 outputs, for cross-site and Nov16-vs-Nov30 comparisons.
   evtable.py <out.tsv> <dir> [<dir> ...]     every <dir>/**/pr_evt*/tracking-pr.root is read
Columns: run subrun event (from T_kine), then T_tagger nue_score numu_score numu_1_score numu_cc_flag cosmict_flag
cosmic_flag match_isFC br_filled, T_kine kine_reco_Enu kine_nu_{x,y,z}_corr has_vertex, n_rec_charge (T_rec_charge
entries).  One row per neutrino candidate (T_tagger entry); a file without T_tagger gives a row of NaN."""
import sys, glob, os, math, uproot, numpy as np
out, dirs = sys.argv[1], sys.argv[2:]
TAG = ['nue_score', 'numu_score', 'numu_1_score', 'numu_cc_flag', 'cosmict_flag', 'cosmic_flag', 'match_isFC', 'br_filled']
KIN = ['kine_reco_Enu', 'kine_nu_x_corr', 'kine_nu_y_corr', 'kine_nu_z_corr', 'has_vertex']
rows = []
for d in dirs:
    for f in sorted(glob.glob(os.path.join(d, '**', 'pr_evt*', 'tracking-pr.root'), recursive=True)):
        r = uproot.open(f)
        k = r['T_kine'].arrays(['run', 'subrun', 'event'] + KIN, library='np') if 'T_kine' in r else None
        t = r['T_tagger'].arrays(TAG, library='np') if 'T_tagger' in r else None
        nrc = r['T_rec_charge'].num_entries if 'T_rec_charge' in r else 0
        n = max(len(t[TAG[0]]) if t else 0, 1)
        for i in range(n):
            def g(a, key):
                try: return float(a[key][i])
                except Exception: return math.nan
            rse = [int(k[x][i]) if k is not None and i < len(k['run']) else -1 for x in ('run', 'subrun', 'event')] if k is not None else [-1, -1, -1]
            if rse[0] < 0:
                b = os.path.basename(os.path.dirname(f))[6:].split('_'); rse = [int(x) for x in b] if len(b) == 3 else [-1, -1, int(b[0])]
            rows.append(rse + [i] + [g(t, x) if t else math.nan for x in TAG] + [g(k, x) if k is not None else math.nan for x in KIN] + [nrc])
with open(out, 'w') as o:
    o.write('\t'.join(['run', 'subrun', 'event', 'cand'] + TAG + KIN + ['n_rec_charge']) + '\n')
    for r in sorted(rows):
        o.write('\t'.join('%g' % x if isinstance(x, float) else str(x) for x in r) + '\n')
print(f'{out}: {len(rows)} rows')
