#!/bin/bash
# Issue 56: the Nov30 production chain (step 0/1 = imaging + clustering + Q/L matching, step 2 = PR, two passes,
# step 3 = CAF merge, validation) with one toolkit variant, on pairs5.tsv (2 MC + 3 data files, 43 events).
#   run-chain.sh <master|pr545|pr550|both> <rundir name> [pairs.tsv]
B=/exp/sbnd/data/users/yuhw/pr545-550; H=$(dirname "$(readlink -f "$0")")
export V56=$1 WCL_SETUP=$H/setup-variant.sh
P=/exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora
source $H/site56.sh
export WC_KEEP=all WC_STAMP_INPUT_FILE=1
export WC_STEP2_PASSES="pr:dv2_split_move:space:$P/schema/recTreeWireCell-dlvtx-space.schema.json pr-dv2snap:dv2_snap:nospace:$P/schema/recTreeWireCell.schema.json"
mkdir -p $B/chain
exec $P/bin/run-pairs.sh $H/site56.sh ${3:-$B/pairs5.tsv} $B/chain/$2 $P/schema/recTreeWireCell-dlvtx-space.schema.json
