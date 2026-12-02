# Issue 52: WCLocal2026Nov30, FermiGrid side (porting_sbndbuild03)

Release `/exp/sbnd/data/users/yuhw/wclocal-nov30/` (WCT PR #555 head 27475fb8, wire-cell-data with the d50 surfaces,
sbnd-wirecell-bdt 0f13988), workflow branch `wclocal-nov30` of sbnd-wirecell-production (9e435e2), grid tarball
`tar/wcgrid-wcl1130-9e435e2.tar.gz`.  Smoke outputs in `wclocal-nov30/smoke/` (not tracked).

## Smoke variants (sbndbuild03, `scripts/launch-smoke.sh`)

- `on`: the Nov30 release with `WC_RELEASE` env (`WC_SP_SCALE_SIM=1.071`, `curved_fv` d50/poly, Xuyang's BDT sets);
- `off`: the Nov30 build without the release env (no SP scale, box FV, shipped BDTs);
- `n16`: the Nov16 release (#48).

Inputs: `mc8` = 4 CV + 4 nueCC fg1 files (102 events), all steps (1, 2 split, 2 snap, 3, validate); `off` on 2 of
them (1 CV + 1 nueCC); data = 9 Nov16 P1 step-1 tars (67 events), step 2 both passes.

## Results

| check | result |
|---|---|
| rc | MC `on` 8/8 and `n16` 8/8 units, every step rc 0; data 18/18; CAF validate PASS 16/16 |
| `spscale.txt` | 1.071 in all 8 `on` MC units, 1 in `n16` / `off` |
| `bdt.txt` | 16 files → `nue_round4_ruleA_v2/wirecell/main`, 4 → `numu_round3af/wirecell`, every unit and pass |
| step 1 `off` vs `n16` | tars identical, 2714 + 3395 tensors (`compare-qlpctree.py` of #48) |
| step 2 `off` vs `n16` | 28/28 rows identical, both passes (`tables/mc-off-*` vs `mc-n16-*`) |
| step 1 `on` vs `n16` | CTPC charge ratio 1.07098–1.07102 on all 6 planes, 102/102 events; U, V points unchanged; W +7 (a0), +14 (a1) points in total |
| step 2 `on` vs `n16`, MC | Enu ratio median 1.003 (CV) / 1.064 split, 1.069 snap (nueCC); vertex shift median 0.03–0.18 cm; 1 second candidate of 201/7/9957 gone in both passes; isFC flips in 4/77 |
| step 2 Nov30 vs Nov16 P1, data | vertex, energy, flags identical; scores change (new BDTs); `match_isFC` 1 → 0 in 18255/1/389538, both passes (curved FV) |
| cost | step 1 2808 s vs 2851 s, step 2 1173 / 1083 s vs 1118 / 1036 s (Nov30 / Nov16); max RSS 1.9 / 2.7 GB vs 1.9 / 2.8 GB |

### Cross-site (FermiGrid vs Aurora, `scripts/xsite-cmp.py`)

Both sites' outputs tabulated with prod_aurora's `evtable-aurora.py`:

- step 1, the 4 CV files: **52/52 events identical** (CTPC charge sum and point count, 6 planes);
- step 2, the 4 CV files: **104/104 rows identical** (both passes; scores, flags, energy, DL vertex);
- step 2, data: **136/136 rows identical**.

The nueCC files differ between the sites (fg1 here, configL on Aurora); each site checked them against its own baseline.

## Tables

- `tables/{mc,data}-{on,n16,off}-{split,snap}.tsv`: `scripts/evtable.py` (T_tagger / T_kine per candidate); compare with `scripts/cmp-evtables.py`.
- `tables/xsite/`: `evtable-aurora.py` format, for `xsite-cmp.py`; `s1-mc-{on,n16}.tsv` = all 8 MC units, step 1.

## FermiGrid pilot (2026-12-01)

`scripts/submit-p30.sh pilot`: 14 pairs, 1 per job, tag `WCLocal2026Nov30-pilot` (`/pnfs/sbnd/scratch/users/yuhw/prod-fermigrid/`).
MC from reco1 (mc-cv 4, mc-nuecc 2, mc-ncdr 2), data step 2 on the Nov16 kept step-1 tars (beam-off, opendata, run3bnb, 2 each).
Clusters 31144064, 87658885, 31144086, 94666365, 94666366, 94666370. **14/14 OK**, submitted 01:22, last done 02:06 CST.

- Worker logs: `PolyFiducial:sbndcurved-*` configured; BDT search paths = the tarball's `bdt/<set>`.
- SP scale on the grid: CTPC charge of the grid step-1 tar / fg1 tar of the same CV file = 1.07100–1.07102 (9/9 events).
  `spscale.txt` / `bdt.txt` were not kept in the logs tar; job.sh fixed in workflow 5d36536 (no new tarball needed).
- Grid vs Nov16 grid, same pairs (`tables/pilot/`, `cmp-evtables.py`):
  - MC: energies, vertices, scores change, as in the smoke;
  - data: scores change; **5 events of 101 with a candidate change their candidate** (18253/1/134369, 18253/1/135601,
    20586/1/120270 lose it; 18523/1/190790 picks another cluster; 20586/1/120380 two candidates → one).
- Cause = curved FV (`tables/pilot/fvcheck-*`, local reruns of the 2 pairs, split pass, `run-step2-30.sh` with
  `WC_S2_OVERRIDE='export WC_CURVED_FV=false'`):
  - Nov30 local = Nov30 grid, 100/100 rows identical;
  - Nov30 with box FV = Nov16 grid, 101/101 rows identical except `numu_score` / `numu_1_score` (BDT).
- Cost (CPU-s per event, all steps): mc-cv 81 (step 1 60), mc-nuecc 182 (step 1 77), mc-ncdr ~165 (1-event pairs),
  beam-off 12, run3bnb 19, opendata 22.

## P5 (2026-12-01/02) and the persistent copy

Every Nov16 FermiGrid pair rerun: 63,454 pairs, 863,178 CAF events, **25 without Wire-Cell output** (52 in Nov16).
Tally and clusters on issue 52. Persistent copy, lists and README (modeled on Nov16's):
`/pnfs/sbnd/persistent/users/yuhw/prod-fermigrid/WCLocal2026Nov30/` (63,416 merged CAFs, 755.4 GB, all ADLER32-identical
to scratch; beam-off train/eval halves file-for-file as Nov16).

Scripts, in order (lists in `/exp/sbnd/data/users/yuhw/wclocal-nov30/lists/`):
1. `p5-final.py <lists> [procs]`: final state of every pair (first try, retry, 8 GB recovery) →
   `final-pairs.tsv`, `p5-not-ok-pairs.tsv` (225 rows), `caf-copy-plan.tsv` (63,416 CAFs; 19 from `-mem8g`).
2. `caf-copy.sh copy|verify` (only writes under `WCLocal2026Nov30/`): 63,416/63,416 OK.
3. `make-catalog-30.py <lists> <out> [procs]` (wire-cell-python venv, for uproot): pairs / status / events lists.
   The run/subrun/event of OK pairs come from the Nov16 events lists (same official CAFs); 225 pairs read from the
   CAF, plus 150 random check pairs, all agree.
4. `make-beamoff-split-30.py <catalog> <out>`: odd runs → train (572 files), even → eval (486); same as Nov16.

Notes: the 5 Nov16 step-2 crash pairs (#49) are OK here (no fix in this WCT; MC input changed with ×1.071).
The step-1 segfaults moved with the MC step-1 rerun (6 of 12 MC pairs were also PARTIAL in Nov16).
