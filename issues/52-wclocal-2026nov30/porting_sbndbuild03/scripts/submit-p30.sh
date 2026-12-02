#!/bin/bash
# Issue 52: submit WCLocal2026Nov30 to FermiGrid (porting_sbndbuild03).
#   submit-p30.sh <pilot|full> [--dry-run]
#   pilot   lists/pilot-<s>-{full,step2}.tsv (made from the Nov16 lists, every N-th row), 1 pair per job, into the
#           campaign tag WCLocal2026Nov30-pilot (kept apart from the production folder WCLocal2026Nov30):
#             MC (mc-cv 4, mc-nuecc 2, mc-ncdr 2): full mode, from reco1 (step 1 changes on MC: SP x1.071);
#             data (beam-off, opendata, run3bnb, 2 each): step-2 mode on the Nov16 kept step-1 tars (data step 1
#             is unchanged by Nov30, checked on 3 pairs).
#   full    P5 (approved by the owner 2026-12-01 after Xuyang's answer): every Nov16 FermiGrid pair, tag WCLocal2026Nov30.
#           lists/full-<s>-<mode>.tsv, made from wclocal-nov16/lists/pairs-*.tsv:
#             MC: step-2 + full lists, cut to columns 1-5 (no kept tar: step 1 reruns from reco1), 0-event files
#                 dropped (mc-ncdr-full = 6,626 0-event files, never run in Nov16 either; 4 in mc-nuecc);
#             data: step-2 lists as they are (Nov16 kept step-1 tars) + the 47 data pairs that ran from reco1 in Nov16.
#           Pairs per job: mc-cv 6, mc-nuecc 4, mc-ncdr 24 (pilot: ~20, ~25, ~3 min per pair, max RSS 2.3 GB);
#           data as in Nov16 (3, 2, 2). The 4th field of a spec is extra env (mc-ncdr: the Nov16 step-2 timeout base).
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
  full)  TAG=WCLocal2026Nov30
         SPECS=("mc-cv full 6" "mc-nuecc full 4" "mc-ncdr full 24 WC_TIMEOUT_STEP2_BASE=3600"
                "beam-off step2 3" "run3bnb step2 2" "opendata step2 2"
                "beam-off full 1" "run3bnb full 1" "opendata full 1") ;;
  retry) TAG=WCLocal2026Nov30   # P5 retries, lists/retry-<s>-full.tsv: pairs with neither <id>.done nor the four outputs, 1 per job
         SPECS=("mc-cv full 1" "mc-nuecc full 1") ;;
  recover) TAG=WCLocal2026Nov30   # as Nov16: pairs whose step 1 or 2 was killed at the 4 GB slot limit (rc 137),
         # lists/recover-<s>-<mode>.tsv, 8000 MB, 1 per job, into <s>-mem8g/ so the first try's outputs stay as they are
         MEM=8000MB; SUF=-mem8g
         SPECS=("mc-cv full 1" "mc-nuecc full 1" "beam-off full 1" "run3bnb full 1" "beam-off step2 1" "opendata step2 1") ;;
  *) echo "unknown $WHAT" >&2; exit 2 ;;
esac
# ONLY="mc-cv:full opendata:step2" resubmits just those groups; VERBOSE=1 shows the whole jobsub/condor output.
for s in "${SPECS[@]}"; do
  set -- $s; f=$R/lists/$WHAT-$1-$2.tsv
  [ -f "$f" ] || { echo "== $1 $2: no list"; continue; }
  [ -n "${ONLY:-}" ] && [[ " $ONLY " != *" $1:$2 "* ]] && continue
  unset WC_TIMEOUT_STEP2_BASE; [ -n "${4:-}" ] && export "$4"
  if [ $2 = full ]; then export WC_GRID_MODE=full WC_GRID_MEMORY=${MEM:-4000MB} WC_GRID_LIFETIME=8h WC_GRID_DISK=15GB
  else export WC_GRID_MODE=step2 WC_GRID_MEMORY=${MEM:-4000MB} WC_GRID_LIFETIME=6h WC_GRID_DISK=10GB; fi
  echo "== $1 ($2, $(grep -vc '^#' "$f") pairs, $3 per job, $WC_GRID_MEMORY${4:+, $4})"
  bin/submit.sh "$TARBALL" "$f" "$3" "$1${SUF:-}" $TAG $DRY 2>&1 | if [ -n "${VERBOSE:-}" ]; then cat; else grep -E "submitted to cluster|Use job id|^20|rror|jobsub_submit"; fi
done
