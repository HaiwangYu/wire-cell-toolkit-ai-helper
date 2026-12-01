#!/bin/bash
# Issue 52 P0: complete the Nov30 install $R/opt after `wcb install`: the larwirecell ad5d942 copies and the
# ups-patches from the Nov16 release, with the RPATH entry .../wclocal-nov16/opt/lib -> .../wclocal-nov30/opt/lib.
set -eu
N16=/exp/sbnd/data/users/yuhw/wclocal-nov16/opt; R=/exp/sbnd/data/users/yuhw/wclocal-nov30/opt
cp -a $N16/larwirecell $N16/ups-patches $R/
for f in $(find $R/larwirecell -name '*.so'); do
  rp=$(patchelf --print-rpath $f)
  case $rp in *$N16/lib*) patchelf --force-rpath --set-rpath "${rp//$N16\/lib/$R/lib}" $f ;; esac
done
grep -rl "$N16" $R/larwirecell $R/ups-patches 2>/dev/null | grep -v '\.so$' | head
n=$(for f in $(find $R/larwirecell -name '*.so'); do patchelf --print-rpath $f; done | grep -c "$N16" || true)
echo "post-install: $(find $R/larwirecell -name '*.so' | wc -l) libs, $n still point at Nov16"
