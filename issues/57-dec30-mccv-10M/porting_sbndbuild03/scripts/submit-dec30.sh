#!/bin/bash
# Campaign Dec30: submit one batch of MC-CV to FermiGrid with the WCLocal2026Nov30 configuration.
#   submit-dec30.sh <campaign tag: Dec30|Dec30-pilot> <batch, e.g. batch01> <pairs.tsv> <pairs per job> [--dry-run]
# Same tarball, WC_RELEASE, step-2 passes, memory, disk and lifetime as submit-p30.sh (mc-cv, full mode).
# CAF + logs + .done -> /pnfs/sbn/persistent/users/yuhw/wirecell_prod/<tag>/<batch>/<id>/
# qlpctree + tracking-pr tars -> /pnfs/sbnd/scratch/users/yuhw/prod-fermigrid/<tag>/<batch>/<id>/
# MEM=8000MB for the memory-killed pairs.
set -eu
TAG=${1:?tag}; B=${2:?batch}; LIST=$(realpath "${3:?pairs}"); K=${4:?pairs per job}; DRY=${5:-}
case $TAG in Dec30|Dec30-pilot) ;; *) echo "tag must be Dec30 or Dec30-pilot" >&2; exit 2 ;; esac
TARBALL=/exp/sbnd/data/users/yuhw/wclocal-nov30/tar/wcgrid-wcl1130-9e435e2.tar.gz
export WC_GRID_OUTBASE=/pnfs/sbn/persistent/users/yuhw/wirecell_prod
export WC_GRID_TAROUTBASE=/pnfs/sbnd/scratch/users/yuhw/prod-fermigrid
export WC_RELEASE=wclocal-nov30 WC_GRID_MODE=full
export WC_STEP2_PASSES="pr:dv2_split_move:space:recTreeWireCell-dlvtx-space.schema.json pr-dv2snap:dv2_snap:nospace:recTreeWireCell.schema.json"
export WC_DV2_BUNDLE=dv2max/sbnd/aurora_space/bundle.json
export WC_GRID_LINES='+FERMIHTC_AutoRelease=True;+FERMIHTC_GraceMemory=2048;+FERMIHTC_GraceLifetime=3600'
export WC_GRID_MEMORY=${MEM:-4000MB} WC_GRID_LIFETIME=8h WC_GRID_DISK=15GB
# the folders are made here, as yuhw: a folder made by a grid token inherits its parent's owner
[ "$DRY" = --dry-run ] || mkdir -p "$WC_GRID_OUTBASE/$TAG/$B" "$WC_GRID_TAROUTBASE/$TAG/$B"
exec /exp/sbnd/data/users/yuhw/wcl-dec30/workflow/fermigrid/bin/submit.sh "$TARBALL" "$LIST" "$K" "$B" "$TAG" $DRY
