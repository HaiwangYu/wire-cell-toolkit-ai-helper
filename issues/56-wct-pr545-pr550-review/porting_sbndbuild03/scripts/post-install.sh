#!/bin/bash
# Issue 56: complete $B/rel/<variant> so that it looks like the Nov30 release directory (WCL_R of setup-wcl30.sh):
#   opt -> the toolkit install, with larwirecell (the fresh build, RPATH -> this opt/lib) and ups-patches;
#   wct -> the source worktree (cfg), bdt and pydv2 -> Nov30's.
set -eu
B=/exp/sbnd/data/users/yuhw/pr545-550; V=$1; LWC=${2:-$V}; N30=/exp/sbnd/data/users/yuhw/wclocal-nov30; O=$B/opt/$V
mkdir -p $B/rel/$V; cd $B/rel/$V
ln -sfn $O opt; ln -sfn $B/src/$V wct; ln -sfn $N30/bdt bdt; ln -sfn $N30/pydv2 pydv2
cp -a $N30/opt/ups-patches $O/; rm -rf $O/larwirecell; cp -a $N30/opt/larwirecell $O/
L=$O/larwirecell/v10_01_28/slf7.x86_64.e26.prof/lib; n=0; kept=
for f in $L/*.so; do
  b=$(basename $f); new=$(find $B/lwc/$LWC -name $b -not -path '*/inst/*' | head -1)
  if [ -n "$new" ]; then cp -f $new $f; n=$((n+1)); else kept="$kept $b"; fi
  rp=$(patchelf --print-rpath $f); rp=$(echo "$rp" | tr ':' '\n' | grep -v -e "$N30/opt" -e "$B/opt/" -e "$B/lwc" -e "^/exp/sbnd/app/users/yuhw/opt" | paste -sd:)
  patchelf --force-rpath --set-rpath "$O/lib${rp:+:$rp}" $f
done
echo "$V: $n larwirecell libs replaced by the $LWC build; not rebuilt:${kept:- none}"
