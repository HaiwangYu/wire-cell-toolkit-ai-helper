# Issue 52: WCLocal2026Nov30, Aurora side (prod_aurora)

Release build and smoke test on Aurora, for the cross-check with the FermiGrid smoke (`../porting_sbndbuild03/`). **No production was started.**

## Release

| item | Aurora |
|---|---|
| WCT | PR #555 head 27475fb8, worktree `$Y/wct-nov30` → `$Y/opt-nov30`; `version.txt` = `0.38.0-pr555-g27475fb8` (the SL7 git cannot describe a worktree) |
| larwirecell | ad5d942 = copies of the Nov16 libs, RPATH repointed to `$Y/opt-nov30/lib` (5 libs) |
| wire-cell-data | abdfb9f, worktree `$Y/wcd-nov30`, + the untracked `uboone/weights/XGB_nue_seed2_0923.xml` as in every Aurora tree; d50 json sha256 `e365823f137b071f` |
| BDT | sbnd-wirecell-bdt 0f13988 at `$Y/sbnd-wirecell-bdt`; 20/20 sha256 OK against `manifest.json` / `chain_weights.json` |
| setup | `sbnd-wirecell-production` branch `wclocal-nov30`: `aurora/env/aurora/setup-aurora-wclocal-nov30.sh` (sources `env/release/wclocal-nov30.env`, `WC_BDT_ROOT=$Y/sbnd-wirecell-bdt/releases`) |
| doctests | aux 40/40, clus 514/514 (1 skipped) |
| config md5 (`config-md5-30.sh`) | sim split `b0ae0418…`, sim snap `dc989081…`, data split `ab324328…`, data snap `4752df75…`: **all 4 = FermiGrid**, each with CompositeFiducial + PolyFiducial |

Logs: `logs/build-nov30.out`, `logs/{aux,clus}.log`. Scripts: `scripts/build-nov30.pbs`.

## Smoke (`scripts/smoke.pbs`, inputs `smoke-inputs.tsv`)

- **Data:** the Nov16 P1 inputs (prod #7 step-1 tars: nuecc c0–c4 and ncsb c0–c1, 67 events), both step-2 passes, with the Nov30 env.
- **MC:** step 1 plus both step-2 passes on:
  - the 4 CV files of the FermiGrid smoke (twester's Flare copies, same `<N>/<M>` paths; 52 events);
  - 4 nueCC units of the Aurora Nov16 production (Avinay's configL v10_14_02_05: `296a`, `1372`, `b42e`, `e4f1`; 40 events). Porting's 4 nueCC files are not on Flare.
- **MC variants:**
  - `nov30`: the release;
  - `nov30off`: Nov30 build with no SP scale, box FV and the shipped BDTs (`scripts/setup-nov30-off.sh`);
  - `nov16`: the Nov16 Aurora release.

**Result: all 86 steps rc 0** (`logs/smoke-units.log`).

### Checks

- **`spscale.txt`:** 1.071 in all 8 `nov30` MC step-1 dirs and 1 in all 8 `nov30off` dirs. Data runs step 2 only, so it has no step-1 dir.
- **`bdt.txt`:** in all 15 units × both passes, 16 files resolve into `nue_round4_ruleA_v2/wirecell/main` and 4 into `numu_round3af/wirecell` (examples in `logs/bdt-*.txt`).
- **Step 1, MC SP scale** (`tables/s1-*.tsv`: per event, CTPC charge sum and point count per plane):
  - `nov30` / `nov30off` charge = **1.07100** on all 6 planes in all 92 events (extreme ratios 1.07095–1.07102);
  - U and V point counts unchanged;
  - W gains +9 points (a0, of 685,158) and +4 (a1, of 660,671), from the absolute imaging thresholds.
- **Knobs off = Nov16:**
  - step 1 `nov30off` vs `nov16`: all 8 tars identical by datapath (`tarcmp.py` of #48);
  - step 2: all 192 table rows identical (scores, flags, energy, vertex).
- **Data, Nov30 vs Nov16 P1** (`tables/s2-nov30.tsv` vs `s2-nov16p1-data.tsv`, 136 rows = 67 events × 2 passes + 2 events with 2 candidates):
  - vertex, `kine_reco_Enu`, `cosmict_flag` and `numu_cc_flag` identical;
  - `numu_score` changes in 136/136 rows and `nue_score` in 94/136 (new BDTs);
  - `match_isFC` flips 1 → 0 in **1 event per pass** (18255/1/389538, curved FV).
- **MC, Nov30 vs knobs off:**
  - candidate counts unchanged (CV 50, nueCC 82);
  - `kine_reco_Enu` ratio: median 1.0024 (CV), 1.068 (nueCC); mean 1.033 / 1.111;
  - DL vertex shift: median 0.06 cm (CV), 0.10 cm (nueCC); > 1 cm in 4/46 and 15/80;
  - `match_isFC` flips in 2 nueCC rows, `cosmict_flag` in 3 CV rows, `numu_cc_flag` in 9 rows.

### Tables

`tables/s2-<variant>.tsv` is one row per (pass, event, nu_index), with columns `nue_score`, `numu_score`, `cosmict_flag`, `numu_cc_flag`, `match_isFC`, `kine_reco_Enu` and the reco ν vertex. The vertex is the `T_dlvtx_call` `final_x/y/z` of the last valid call. Made with `scripts/evtable-aurora.py`.

## Provenance note: Nov16 Aurora larwirecell RPATH

- The Nov16 larwirecell copies in `$Y/opt-0.38.0` carry DT_RPATH `$Y/opt/lib`, the older Oct-19 install. `ldd` under the Nov16 setup resolves all 8 of their `libWireCell*` dependencies there.
- So a Nov16 **step 1** on Aurora loaded `Util`/`Iface`/`Apps`/`Aux`/`Clus`/`SigProc`/`Gen` from `$Y/opt`.
- The Nov16 MC production did not run step 1: it reused the seeded dlspace tars.
- The smoke shows the mixed load made no difference: a clean Nov30 build with the knobs off gives step-1 tars identical to the Nov16 setup on 8/8 MC files. The Nov16 P2 conclusion (0.38.0 step 1 = old tars) therefore holds.
- Nov30 (`opt-nov30`) resolves to its own libs only.
