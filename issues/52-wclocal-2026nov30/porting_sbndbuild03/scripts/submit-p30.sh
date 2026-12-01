#!/bin/bash
# Issue 52: submit WCLocal2026Nov30 to FermiGrid (porting_sbndbuild03).
#   submit-p30.sh <pilot> [--dry-run]
#   pilot   lists/pilot-<s>-{full,step2}.tsv (made from the Nov16 lists, every N-th row), 1 pair per job, into the
#           campaign tag WCLocal2026Nov30-pilot (kept apart from the production folder WCLocal2026Nov30):
#             MC (mc-cv 4, mc-nuecc 2, mc-ncdr 2): full mode, from reco1 (step 1 changes on MC: SP x1.071);
#             data (beam-off, opendata, run3bnb, 2 each): step-2 mode on the Nov16 kept step-1 tars (data step 1
#             is unchanged by Nov30, checked on 3 pairs).
# Every job gets WC_RELEASE=wclocal-nov30 (aurora/env/release/wclocal-nov30.env: SP scale, curved FV, BDT sets).
# Tarball: wclocal-nov30/tar/wcgrid-wcl1130-9e435e2.tar.gz (workflow wclocal-nov30 9e435e2).
set -u
WHAT=${1:?pilot}; DRY=${2:-}
R=/exp/sbnd/data/users/yuhw/wclocal-nov30
TARBALL=${TARBALL:-$R/tar/wcgrid-wcl1130-9e435e2.tar.gz}
cd /exp/sbnd/app/users/yuhw/sbnd-wirecell-production/fermigrid || exit 1
[ "$(git rev-parse --abbrev-ref HEAD)" = wclocal-nov30 ] || { echo "workflow checkout is not on wclocal-nov30" >&2; exit 1; }
export WC_RELEASE=wclocal-nov30
export WC_STEP2_PASSES="pr:dv2_split_move:space:recTreeWireCell-dlvtx-space.schema.json pr-dv2snap:dv2_snap:nospace:recTreeWireCell.schema.json"
export WC_DV2_BUNDLE=dv2max/sbnd/aurora_space/bundle.json
export WC_GRID_LINES='+FERMIHTC_AutoRelease=True;+FERMIHTC_GraceMemory=2048;+FERMIHTC_GraceLifetime=3600'
case $WHAT in
  pilot) TAG=WCLocal2026Nov30-pilot
         SPECS=("mc-cv full 1" "mc-nuecc full 1" "mc-ncdr full 1" "beam-off step2 1" "opendata step2 1" "run3bnb step2 1") ;;
  *) echo "unknown $WHAT" >&2; exit 2 ;;
esac
for s in "${SPECS[@]}"; do
  set -- $s; f=$R/lists/$WHAT-$1-$2.tsv
  if [ $2 = full ]; then export WC_GRID_MODE=full WC_GRID_MEMORY=4000MB WC_GRID_LIFETIME=8h WC_GRID_DISK=15GB
  else export WC_GRID_MODE=step2 WC_GRID_MEMORY=4000MB WC_GRID_LIFETIME=6h WC_GRID_DISK=10GB; fi
  echo "== $1 ($2, $(grep -vc '^#' "$f") pairs, $3 per job, $WC_GRID_MEMORY)"
  bin/submit.sh "$TARBALL" "$f" "$3" "$1" $TAG $DRY 2>&1 | grep -E "submitted to cluster|Use job id|^20|rror|jobsub_submit"
done
