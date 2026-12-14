#!/usr/bin/env python3
"""Issue 55: where (wire index within the plane) do the PR split-test channels differ from stock?
  splitwhere.py <ref.root> <test.root> [entries]   -> per plane: wires with |dQ| > 1% of the plane max,
  and their distance to the declared split boundary (U/V 992, Y 835)."""
import sys, numpy as np, ROOT
ROOT.gROOT.SetBatch(True)
NCH, NPL, OFF, BND = 5638, [1984, 1984, 1670], [0, 1984, 3968], [992, 992, 835]
br = "recob::Wires_simtpc2d_gauss_DetSim."
def load(fn, e):
    f = ROOT.TFile.Open(fn); t = f.Get("Events"); t.GetEntry(e); q = np.zeros(2 * NCH)
    for w in getattr(t, br).product():
        q[w.Channel()] = sum(float(np.sum(np.array(r.data(), dtype=np.float64))) for r in w.SignalROI().get_ranges())
    f.Close(); return q
ents = [int(x) for x in (sys.argv[3] if len(sys.argv) > 3 else "0,1,2").split(",")]
alld = []
for e in ents:
    a, b = load(sys.argv[1], e), load(sys.argv[2], e)
    for tpc in (0, 1):
        for p in range(3):
            lo = tpc * NCH + OFF[p]; x, y = a[lo:lo + NPL[p]], b[lo:lo + NPL[p]]
            idx = np.where(np.abs(y - x) > 0.01 * max(np.abs(x).max(), 1e-9))[0]
            d = idx - BND[p]; alld += list(d)
            print(f"entry {e} {'EW'[tpc]}{'UVY'[p]}: {len(idx)} wires, offset from boundary: {list(d)}")
alld = np.array(alld)
print(f"ALL: {len(alld)} wires; offsets from the boundary: min {alld.min() if len(alld) else '-'} max {alld.max() if len(alld) else '-'}; within +-12: {int((np.abs(alld) <= 12).sum())}")
