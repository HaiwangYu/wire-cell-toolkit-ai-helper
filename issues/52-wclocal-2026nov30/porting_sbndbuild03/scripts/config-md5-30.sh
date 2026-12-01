#!/bin/bash
# Issue 52: md5 of the compiled step-2 configuration (wct-pr.jsonnet) of the two production passes with the Nov30
# curved-FV TLAs (as issue 48 config-md5.sh, plus curved_fv=true, curved_fv_profile=d50, curved_fv_form=poly).
#   config-md5-30.sh <wct source tree> <wire-cell-data dir>   (inside the release setup: wcsonnet + python3)
# WIRECELL_PATH = the tree's cfg + the wire-cell-data dir (for sbnd/sbnd-effective-boundary-d50-v1.json) only.
SRC=${1:?wct source tree}; WCD=${2:?wire-cell-data}; T=$(mktemp)
md5() { python3 -c 'import json,sys,hashlib; print(hashlib.md5(json.dumps(json.load(open(sys.argv[1])),sort_keys=True,separators=(",",":")).encode()).hexdigest())' "$1"; }
echo "d50 json sha256 $(sha256sum < $WCD/sbnd/sbnd-effective-boundary-d50-v1.json | cut -c1-16)"
for R in sim data; do
  TM=false; [ $R = sim ] && TM=true
  for M in split snap; do
    case $M in
      split) X=(-A vertex_method=dv2_split_move -S dl_vtx_dump_space=true) ;;
      snap)  X=(-A vertex_method=dv2_snap       -S dl_vtx_dump_space=false) ;;
    esac
    WIRECELL_PATH=$SRC/cfg:$WCD wcsonnet -P $SRC/cfg -P $WCD -A input=qlpctree.tar.gz -A reality=$R -A 'evt_subdir=pr_evt{run}_{subrun}_{event}' \
      "${X[@]}" -A dv2_bundle=dv2max/sbnd/aurora_space/bundle.json -S dl_vtx_dump=true -S flat_tree=true -S truth_match=$TM \
      -S curved_fv=true -A curved_fv_profile=d50 -A curved_fv_form=poly \
      $SRC/cfg/pgrapher/experiment/sbnd/wct-pr.jsonnet > $T || { echo "$R $M: wcsonnet failed"; continue; }
    echo "$R $M $(md5 $T) $(python3 -c 'import json,sys; c=json.load(open(sys.argv[1])); print(sorted({x["type"] for x in c if "Fiducial" in x["type"]}))' $T)"
  done
done
rm -f $T
