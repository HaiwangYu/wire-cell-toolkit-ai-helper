#!/usr/bin/env python3
"""Issue 55: compare the SP charge of split-plane test runs with the stock (unsplit) run.

  splitcmp.py <ref.root> <test.root>... [--entries 0,1,2] [--product gauss]

For every entry, TPC and plane: per-channel charge (sum of the recob::Wire ROI samples of
simtpc2d:<product>), then for each test file
  - total charge ratio test/ref,
  - the wire shift s in [-15, 15] that maximizes the correlation of the per-channel charge
    profiles (test[ch] vs ref[ch - s]) and that correlation,
  - number of channels with |dQ| > 1% of the plane's max channel charge (at shift 0),
  - max |sample| and non-finite samples (blow-up check).
Run in the sbndcode environment (PyROOT).
"""
import argparse
import numpy as np
ap = argparse.ArgumentParser()
ap.add_argument("ref"); ap.add_argument("tests", nargs="+")
ap.add_argument("--entries", default="0")
ap.add_argument("--product", default="gauss")
ap.add_argument("--process", default="DetSim")
a = ap.parse_args()
import ROOT  # noqa: E402
ROOT.gROOT.SetBatch(True)
NCH_TPC, NPL = 5638, [1984, 1984, 1670]
OFF = [0, 1984, 3968]
br = f"recob::Wires_simtpc2d_{a.product}_{a.process}."

def load(fn, ent):
    f = ROOT.TFile.Open(fn); t = f.Get("Events"); t.GetEntry(ent)
    q = np.zeros(2 * NCH_TPC); mx = 0.0; bad = 0
    for w in getattr(t, br).product():
        s = 0.0
        for r in w.SignalROI().get_ranges():
            d = np.array(r.data(), dtype=np.float64)
            bad += int((~np.isfinite(d)).sum())
            if d.size:
                mx = max(mx, float(np.nanmax(np.abs(d))))
            s += float(np.nansum(d))
        q[w.Channel()] = s
    aux = t.EventAuxiliary; eid = (aux.run(), aux.subRun(), aux.event())
    f.Close()
    return eid, q, mx, bad

def best_shift(x, y):  # y[ch] ~ x[ch - s]
    best = (0, -2.0)
    for s in range(-15, 16):
        if s >= 0: xa, ya = x[:len(x) - s], y[s:]
        else: xa, ya = x[-s:], y[:len(y) + s]
        if xa.std() == 0 or ya.std() == 0: continue
        c = float(np.corrcoef(xa, ya)[0, 1])
        if c > best[1]: best = (s, c)
    return best

for ent in [int(e) for e in a.entries.split(",")]:
    eid, qr, mxr, badr = load(a.ref, ent)
    print(f"== entry {ent} event {eid}  ref {a.ref}  max|q| {mxr:.3g}  nonfinite {badr}")
    for tf in a.tests:
        eidt, qt, mxt, badt = load(tf, ent)
        assert eidt == eid, (eidt, eid)
        print(f"  test {tf}  max|sample| {mxt:.3g}  nonfinite {badt}")
        for tpc in (0, 1):
            for p in range(3):
                lo = tpc * NCH_TPC + OFF[p]; hi = lo + NPL[p]
                x, y = qr[lo:hi], qt[lo:hi]
                ratio = y.sum() / x.sum() if x.sum() else float("nan")
                s, c = best_shift(x, y)
                thr = 0.01 * max(np.abs(x).max(), 1e-9)
                ndiff = int((np.abs(y - x) > thr).sum())
                print(f"    {'EW'[tpc]}{'UVY'[p]}: Qtest/Qref {ratio:8.4f}  best shift {s:+3d} (corr {c:.4f}; corr@0 {np.corrcoef(x, y)[0, 1]:.4f})  channels |dQ|>1%max: {ndiff}")
