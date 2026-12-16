# Issue 56: production run environment (as Nov30) with one toolkit variant.  Source INSIDE SL7.  V56 = master | pr545 | pr550 | both
export WCL_R=/exp/sbnd/data/users/yuhw/pr545-550/rel/${V56:?V56}
export WC_BDT_ROOT=/exp/sbnd/data/users/yuhw/wclocal-nov30/bdt/releases
source /exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/52-wclocal-2026nov30/porting_sbndbuild03/scripts/setup-wcl30.sh
