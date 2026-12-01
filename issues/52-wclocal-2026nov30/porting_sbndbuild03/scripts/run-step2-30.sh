#!/bin/bash
# Issue 52: step 2 of one step-1 tar through the PRODUCTION aurora/bin/step2.sh (Nov30 release env: curved FV,
# BDT sets), one pass, as run_pair.py sets it up.  For the data smoke on the kept step-1 tars.
#   run-step2-30.sh <qlpctree.tar.gz> <outdir> <sim|data> <split|snap> [cpu]
# WC_S2_OVERRIDE (optional): shell text run after the release setup, e.g. 'export WC_CURVED_FV=false' (box FV).
set -u
TAR=${1:?tar}; OUT=${2:?outdir}; REAL=${3:?sim|data}; ARM=${4:?arm}; CPU=${5:-}
case $ARM in
  split) VM=dv2_split_move; SP=true ;;
  snap)  VM=dv2_snap;       SP=false ;;
  *) echo "arm?" >&2; exit 2 ;;
esac
PIN=; [ -n "$CPU" ] && PIN="taskset -c $CPU"
rm -rf "$OUT"; mkdir -p "$OUT"
$PIN /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash -c "
  source $(dirname "$(readlink -f "$0")")/setup-wcl30.sh > /dev/null 2>&1
  ${WC_S2_OVERRIDE:-}
  export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 DV2_THREADS=1 GOMAXPROCS=1 GODEBUG=asyncpreemptoff=1
  export WC_VERTEX_METHOD=$VM DLVTX_SPACE=$SP WC_DV2_BUNDLE=dv2max/sbnd/aurora_space/bundle.json WC_EVT_SUBDIR='pr_evt{run}_{subrun}_{event}'
  /usr/bin/time -v -o $OUT/time.txt /exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora/bin/step2.sh $TAR $OUT $REAL
  echo \$? > $OUT/rc" > "$OUT/run.out" 2>&1
echo "$ARM $(basename "$OUT") rc=$(cat "$OUT/rc") wall=$(grep 'Elapsed (wall' "$OUT/time.txt" | awk '{print $NF}') maxrss_MB=$(grep 'Maximum resident' "$OUT/time.txt" | awk '{printf "%d", $NF/1024}')"
