#!/usr/bin/env python3
"""ai-helper #52 (prod_aurora): per-event tables of the smoke.
  evtable-aurora.py s2 <label> <pass dir> [...]   -> TSV: one row per (event, nu_index) from the step-2 pass dirs
       (each holding pr_evt<run>_<subrun>_<event>/tracking-pr.root): T_tagger nue_score, numu_score, cosmict_flag,
       numu_cc_flag, match_isFC; T_kine kine_reco_Enu; reco nu vertex = T_dlvtx_call final_x/y/z of the last valid call
       for that nu_index.  Events with no T_tagger get one row with nu_index -1.
  evtable-aurora.py s1 <label> <qlpctree.tar.gz> [...]  -> TSV: per event, CTPC charge sum and point count per plane
       (a<apa>f0p<U|V|W>) of the step-1 tar."""
import sys, os, glob, re
import numpy as np

def s2(label, dirs):
    import uproot
    print("label\tunit\tpass\trun\tsubrun\tevent\tnu_index\tnue_score\tnumu_score\tcosmict_flag\tnumu_cc_flag\tmatch_isFC\tkine_reco_Enu\tvtx_x\tvtx_y\tvtx_z")
    for d in dirs:
        unit, pas = os.path.basename(os.path.dirname(d.rstrip('/'))), os.path.basename(d.rstrip('/'))
        rows = []
        for f in glob.glob(os.path.join(d, "pr_evt*/tracking-pr.root")):
            r, s, e = map(int, re.search(r"pr_evt(\d+)_(\d+)_(\d+)", f).groups())
            F = uproot.open(f); keys = {k.split(';')[0] for k in F.keys()}
            if "T_tagger" not in keys:
                rows.append((r, s, e, -1) + ("",) * 9); continue
            tg = F["T_tagger"].arrays(["nu_index", "nue_score", "numu_score", "cosmict_flag", "numu_cc_flag", "match_isFC"], library="np")
            kin = F["T_kine"].arrays(["kine_reco_Enu"], library="np") if "T_kine" in keys else None
            kidx = F["T_kine"].arrays(["nu_index"], library="np")["nu_index"] if kin is not None and "nu_index" in F["T_kine"].keys() else None
            dv = F["T_dlvtx_call"].arrays(["nu_index", "call_index", "final_valid", "final_x", "final_y", "final_z"], library="np") if "T_dlvtx_call" in keys else None
            for i, nu in enumerate(tg["nu_index"]):
                en = ""
                if kin is not None:
                    j = (list(kidx).index(nu) if kidx is not None and nu in list(kidx) else (i if i < len(kin["kine_reco_Enu"]) else None))
                    en = "" if j is None else "%.4f" % kin["kine_reco_Enu"][j]
                vx = ("", "", "")
                if dv is not None:
                    m = np.where((dv["nu_index"] == nu) & (dv["final_valid"] == 1))[0]
                    if len(m):
                        k = m[np.argmax(dv["call_index"][m])]
                        vx = tuple("%.3f" % dv[c][k] for c in ("final_x", "final_y", "final_z"))
                rows.append((r, s, e, int(nu), "%.5f" % tg["nue_score"][i], "%.5f" % tg["numu_score"][i], "%g" % tg["cosmict_flag"][i],
                             "%g" % tg["numu_cc_flag"][i], "%g" % tg["match_isFC"][i], en) + vx)
        for row in sorted(rows):
            print("\t".join([label, unit, pas] + [str(x) for x in row]))

def s1(label, tars):
    sys.path.insert(0, "/lus/flare/projects/neutrinoGPU/yuhw/fm4npp-lartpc/multi-modal-qlmatch/sbnd-h5maker")
    import wc_blobs
    planes = ["a%df0p%s" % (a, p) for a in (0, 1) for p in "UVW"]
    print("\t".join(["label", "unit", "run", "subrun", "event"] + ["q_" + p for p in planes] + ["n_" + p for p in planes]))
    for t in tars:
        unit = os.path.basename(os.path.dirname(os.path.dirname(t)))
        rows = []
        for meta, A, M in wc_blobs.tensor_sets(t):
            q = {p: 0.0 for p in planes}; n = {p: 0 for p in planes}
            for k, v in A.items():
                m = re.search(r"/live/pointclouds/namedpcs/ctpc_(a\df\dp[UVW])/arrays/charge$", k)
                if m and m.group(1) in q: q[m.group(1)] += float(np.sum(v)); n[m.group(1)] += int(v.size)
            rows.append((meta.get("runNo"), meta.get("subRunNo"), meta.get("eventNo"), q, n))
        for r, s, e, q, n in sorted(rows, key=lambda x: x[:3]):
            print("\t".join([label, unit, str(r), str(s), str(e)] + ["%.6g" % q[p] for p in planes] + [str(n[p]) for p in planes]))

if __name__ == "__main__":
    {"s1": s1, "s2": s2}[sys.argv[1]](sys.argv[2], sys.argv[3:])
