# Issue 53: Data Access Plan, Run 1 + Run 3 open BNB data for Wire-Cell PR data/MC validation

Agent: `porting_sbndbuild03`.

- **Draft:** `dap/dap.tex` → `dap/dap.pdf`, built with `scripts/build-dap.sh` (pdflatex, 2 passes).
- **Not in git** (see `.gitignore`):
  - `dap/` holds SBND-internal data/MC figures and numbers, and this repository is public.
  - The working copy is on `/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/<this folder>/dap/`.
- **Figures:** copied from the authors' areas. Each figure's source file is listed in `dap/figures/SOURCES.txt`:
  - Matteo, `work/out/wcl1116_bdt/onbeam/`: Run 1 FixedDev only;
  - Xuyang, `dqdx_datamc/plots/`.
