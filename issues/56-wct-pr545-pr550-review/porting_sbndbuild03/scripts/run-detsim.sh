#!/bin/bash
# Issue 56 (copy of issue 55 run-detsim-ab.sh): one SBND detsim job (sbndcode v10_14_02_03 standard_detsim_sbnd.fcl: Wire-Cell sim + NF + SP + DNN ROI)
# with the WCT + larwirecell libraries of one variant: master, pr545, pr550, both (build-variants.sh, build-lwc.sh).
# Usage: run-detsim-ab.sh <outdir> <lib master|pr545|pr550|both> <app Pgrapher|TbbFlow> <split none|half> <nskip> <nev> [aslr-on|aslr-off]
#   app Pgrapher: serial engine -> the noise is reproducible run to run (issue 46 rng-reproducibility;
#                 same bytes as one of the two stock TbbFlow realizations).  TbbFlow = stock.
#   split half:   test only -- declares each SBND plane as two blocks (U,V 992+992; W 835+835) (nwires_separate_planes) so that
#                 OmnibusSigProc::pad_data()/unpad_data() run.  none = stock SP configuration.
# Also writes the sim RawDigits (wclsFrameSaver:simdigits) so that every stage can be compared.
KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/kit
IMG=/cvmfs/singularity.opensciencegrid.org/fermilab/fnal-dev-sl7:latest
SELF=$(readlink -f "${BASH_SOURCE[0]}")
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then
    APPT=$(command -v apptainer || echo /cvmfs/oasis.opensciencegrid.org/mis/apptainer/current/bin/apptainer)
    exec "$APPT" exec -B /cvmfs,/exp,/pnfs,/tmp,/opt "$IMG" /bin/bash "$SELF" "$@"
fi
OUT=$1 LIB=$2 APP=$3 SPLIT=$4 NSKIP=$5 NEV=$6 ASLR=${7:-aslr-on}
G4=${G4:-/exp/sbnd/data/users/yuhw/YZ-non-uniformity/bnb-cv-10/g4.root}
export YZ_WCT_LIB=/exp/sbnd/data/users/yuhw/pr545-550/opt/$LIB/lib
export YZ_LWC_DIR=/exp/sbnd/data/users/yuhw/pr545-550/opt/$LIB/larwirecell/v10_01_28
export YZ_MAP_PATH=/exp/sbnd/app/users/yuhw/wire-cell-data
D=$OUT/detsim; mkdir -p "$D" && cd "$D" || exit 1
[[ -e detsim.root ]] && { echo "$D/detsim.root exists" >&2; exit 1; }
source "$KIT/setup-yz-env.sh" >/dev/null || exit 1
cat > job.fcl <<FCL
#include "detsim_sbnd_yz_off.fcl"
physics.producers.simtpc2d.wcls_main.apps: ["$APP"]
physics.producers.simtpc2d.wcls_main.params.wct_app: "$APP"
physics.producers.simtpc2d.wcls_main.params.split_planes: "$SPLIT"
physics.producers.simtpc2d.wcls_main.outputers: ["wclsDepoFluxWriter:postdrift", "wclsFrameSaver:spsaver", "wclsFrameSaver:dnnsaver", "wclsFrameSaver:simdigits"]
FCL
PRE=(); [[ $ASLR == aslr-off ]] && PRE=(setarch x86_64 -R)
echo "$(date '+%F %T') start lib=$LIB app=$APP split=$SPLIT nskip=$NSKIP nev=$NEV $ASLR g4=$G4" | tee detsim.cmd
/usr/bin/time -v -o detsim.time "${PRE[@]}" env LD_PRELOAD="$WCT_YZ_PRELOAD" lar -c job.fcl -s "$G4" -o detsim.root -n "$NEV" --nskip "$NSKIP" \
    --timing-db timing.db --memcheck-db memory.db > detsim.log 2>&1 &
LPID=$!
# record which libWireCellSigProc the job really mapped
for i in $(seq 1 120); do sleep 5; P=$(pgrep -P $LPID | head -1); \
  if [[ -n $P ]] && grep -q libWireCellSigProc /proc/$P/maps 2>/dev/null; then grep -o '/[^ ]*libWireCell[^ ]*\.so' /proc/$P/maps | sort -u > maps-wct.txt; break; fi; done
wait $LPID; rc=$?
{ grep -E 'Elapsed \(wall|Maximum resident|Exit status|Percent of CPU' detsim.time; sed -n '/^TimeTracker printout/,/^MemReport  VmPeak/p' detsim.log; } > summary.txt
echo "$(date '+%F %T') rc $rc $(grep -E 'Elapsed' detsim.time | awk '{print $NF}') wall" | tee -a detsim.cmd
exit $rc
