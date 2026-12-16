#!/bin/bash
# Issue 56: DATA noise filter + signal processing + DNN ROI (stock sbndcode v10_14_02_03 wcls-nf-sp-data.jsonnet, roi "both")
# on decoded RawDigits (run 18259, issue 10), first 3 events, one toolkit variant.   run-data-sp.sh <outdir> <variant>
B=/exp/sbnd/data/users/yuhw/pr545-550; KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/kit
IMG=/cvmfs/singularity.opensciencegrid.org/fermilab/fnal-dev-sl7:latest; SELF=$(readlink -f "${BASH_SOURCE[0]}")
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then exec apptainer exec -B /cvmfs,/exp,/pnfs,/tmp,/opt "$IMG" /bin/bash "$SELF" "$@"; fi
OUT=$1 V=$2; IN=/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/10-prolong-dashed-track-w/data/validation-20260812/data/decode/decoded.root
export YZ_WCT_LIB=$B/opt/$V/lib YZ_LWC_DIR=$B/opt/$V/larwirecell/v10_01_28 YZ_MAP_PATH=/exp/sbnd/app/users/yuhw/wire-cell-data
mkdir -p $OUT && cd $OUT || exit 1; source "$KIT/setup-yz-env.sh" >/dev/null || exit 1
cat > job.fcl <<FCL
#include "sp_data_dnnroi.fcl"
physics.producers.sptpc2d.wcls_main.params.roi: "both"
physics.producers.sptpc2d.wcls_main.outputers: [ "wclsFrameSaver:spsaver", "wclsFrameSaver:dnnsaver" ]
outputs.out1.fileName: "sp.root"
FCL
env LD_PRELOAD="$WCT_YZ_PRELOAD" lar -c job.fcl -s $IN -n 3 > sp.log 2>&1; rc=$?; echo "$V rc $rc"; echo $rc > rc; exit $rc
