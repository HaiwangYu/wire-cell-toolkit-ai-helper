#!/usr/bin/env python3
"""Issue 55: dump per-channel gauss charge (sum of ROI samples) for entries 0..2 of several detsim files to npz.
  dump_chq.py <out.npz> name=file.root ..."""
import sys, numpy as np, ROOT
ROOT.gROOT.SetBatch(True)
out = {}
for spec in sys.argv[2:]:
    name, fn = spec.split("=", 1)
    f = ROOT.TFile.Open(fn); t = f.Get("Events")
    for e in range(3):
        t.GetEntry(e); q = np.zeros(2 * 5638)
        for w in t.__getattr__("recob::Wires_simtpc2d_gauss_DetSim.").product():
            q[w.Channel()] = sum(float(np.sum(np.array(r.data(), dtype=np.float64))) for r in w.SignalROI().get_ranges())
        out[f"{name}_e{e}"] = q
    f.Close()
np.savez(sys.argv[1], **out)
