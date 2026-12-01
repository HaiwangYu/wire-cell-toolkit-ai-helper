# Issue 52 (WCLocal2026Nov30): the production run environment on sbndbuild03 with the Nov30 release
# swapped in (as issue 48's setup-wcl.sh, with WCL_R=wclocal-nov30).  Source INSIDE SL7.
#   WCT PR #555 head 27475fb8 (master f604f815 + PR) -> $R/opt (wcb install of the worktree $R/wct)
#   larwirecell ad5d942   -> $R/opt/larwirecell (the Nov16 copies, RPATH -> $R/opt/lib; no util/iface/aux
#                            header changed between 0.38.0 and 27475fb8)
#   cfg                   -> $R/wct/cfg
#   wire-cell-data        -> /exp/sbnd/app/users/yuhw/wire-cell-data (master abdfb9f, has the d50 surfaces)
#   BDT                   -> $R/bdt/releases (sbnd-wirecell-bdt 0f13988), sets from the release env
#   physics settings      -> sbnd-wirecell-production aurora/env/release/wclocal-nov30.env
#   pydv2                 -> symlink to the Nov16 pydv2 (lightgbm 4.6.0, threadpoolctl, scipy 1.13.1)
export WCL_R=${WCL_R:-/exp/sbnd/data/users/yuhw/wclocal-nov30}
source /exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/48-wclocal-2026nov16-productions/porting_sbndbuild03/scripts/setup-wcl.sh
if [ "${WCL_NO_RELEASE_ENV:-0}" != 1 ]; then
  source /exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora/env/release/wclocal-nov30.env
  export WC_BDT_ROOT=${WC_BDT_ROOT:-$WCL_R/bdt/releases}
fi
