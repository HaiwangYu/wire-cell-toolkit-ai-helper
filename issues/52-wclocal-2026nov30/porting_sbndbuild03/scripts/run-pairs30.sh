#!/bin/bash
# Issue 52: step 1 + both production step-2 passes + the two-tree merge + validation (as issue 48 run-p2.sh)
# on a pairs list.  WC_KEEP=all (tars and trees are compared afterwards).
#   run-pairs30.sh <pairs.tsv> <workdir>       env: WCL_SETUP, WCL_NO_RELEASE_ENV (site-wcl30-sbndbuild03.sh)
export KRB5CCNAME=${KRB5CCNAME_P2:-$KRB5CCNAME}
S=/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/52-wclocal-2026nov30/porting_sbndbuild03/scripts/site-wcl30-sbndbuild03.sh
source $S
export WC_KEEP=all WC_STAMP_INPUT_FILE=1
SC=/exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora/schema
export WC_STEP2_PASSES="pr:dv2_split_move:space:$SC/recTreeWireCell-dlvtx-space.schema.json pr-dv2snap:dv2_snap:nospace:$SC/recTreeWireCell.schema.json"
exec /exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora/bin/run-pairs.sh $S "$1" "$2" $SC/recTreeWireCell-dlvtx-space.schema.json
