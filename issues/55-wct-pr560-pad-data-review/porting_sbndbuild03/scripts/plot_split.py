#!/usr/bin/env python3
"""Issue 55: figure of the split-plane test (gauss charge per wire, sum over ticks).
  plot_split.py <chq.npz> <out.pdf>"""
import sys, numpy as np, matplotlib
matplotlib.use("Agg"); import matplotlib.pyplot as plt
d = np.load(sys.argv[1])
NCH, OFF, NPL = 5638, [0, 1984, 3968], [1984, 1984, 1670]
C_STOCK, C_M, C_PR = "#257de0", "#f47230", "#00b894"
def plane(key, tpc, p):
    lo = tpc * NCH + OFF[p]; return d[key][lo:lo + NPL[p]]
plt.rcParams.update({"font.size": 9, "axes.spines.top": False, "axes.spines.right": False,
                     "axes.edgecolor": "#888888", "axes.labelcolor": "#222222",
                     "xtick.color": "#555555", "ytick.color": "#555555"})
fig, ax = plt.subplots(1, 3, figsize=(11, 3.4))
# (a) shift: East U, event 2 (entry 0), around the largest-charge wire
s, m, pr = plane("stock_e0", 0, 0), plane("mA1_e0", 0, 0), plane("pr_e0", 0, 0)
w0 = int(np.argmax(s)); r = np.arange(max(w0 - 40, 0), min(w0 + 40, 1984))
ax[0].plot(r, s[r], color=C_STOCK, lw=2, label="stock (no split)")
ax[0].plot(r, m[r], color=C_M, lw=2, label="split, master")
ax[0].plot(r, pr[r], color=C_PR, lw=2, ls="--", label="split, PR 560")
ax[0].set_title("(a) East U, event 2: master is shifted +10", fontsize=9, loc="left")
ax[0].set_xlabel("wire"); ax[0].set_ylabel("charge per wire (gauss, summed)")
ax[0].legend(frameon=False, fontsize=8)
# (b) boundary: East U, event 2, wires 992 +- 30
b = np.arange(962, 1023)
ax[1].plot(b, s[b], color=C_STOCK, lw=2, label="stock (no split)")
ax[1].plot(b, pr[b], color=C_PR, lw=2, ls="--", label="split, PR 560")
ax[1].axvline(991.5, color="#999999", lw=1, ls=":")
ax[1].text(993.5, ax[1].get_ylim()[1] * 0.80, "declared split", fontsize=8, color="#555555")
ax[1].set_title("(b) East U, event 2, at the split", fontsize=9, loc="left")
ax[1].set_xlabel("wire"); ax[1].legend(frameon=False, fontsize=8, loc="upper left")
# (c) blow-up: West V, event 4 (entry 1), |charge| per wire, log
s, m1, m2, pr = (np.abs(plane(k, 1, 1)) + 1 for k in ("stock_e1", "mA1_e1", "mA2_e1", "pr_e1"))
w = np.arange(1984)
ax[2].semilogy(w, m1, color=C_M, lw=1, label="split, master run 1")
ax[2].semilogy(w, m2, color=C_M, lw=1, ls=":", label="split, master run 2")
ax[2].semilogy(w, s, color=C_STOCK, lw=1.5, label="stock (no split)")
ax[2].semilogy(w, pr, color=C_PR, lw=1.5, ls="--", label="split, PR 560")
ax[2].set_title("(c) West V, event 4: master blows up", fontsize=9, loc="left")
ax[2].set_xlabel("wire"); ax[2].set_ylabel("|charge| per wire + 1")
ax[2].legend(frameon=False, fontsize=7, loc="upper left", ncol=2)
fig.tight_layout(); fig.savefig(sys.argv[2]); fig.savefig(sys.argv[2].replace(".pdf", ".png"), dpi=130)
