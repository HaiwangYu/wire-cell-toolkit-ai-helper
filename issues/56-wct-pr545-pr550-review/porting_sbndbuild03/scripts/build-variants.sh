#!/bin/bash
# Issue 56: build the 4 toolkit variants in parallel (same configure as the Nov30 release, scripts/build.sh).
#   master = 6b921585; pr545, pr550, both = local merges of the PR heads fca43645 / 0664294f onto it.
B=${B:-/exp/sbnd/data/users/yuhw/pr545-550}
H=$(dirname "$(readlink -f "$0")"); W=/exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh
for v in ${*:-master pr545 pr550 both}; do
 ( mkdir -p $B/opt/$v
   $W bash -c "$H/build.sh $B/src/$v $B/opt/$v configure" > $B/logs/configure-$v.log 2>&1; echo "$v configure rc=$?"
   $W bash -c "J=${J:-8} $H/build.sh $B/src/$v $B/opt/$v install" > $B/logs/install-$v.log 2>&1; echo "$v install rc=$?" ) &
done; wait; echo BUILD-VARIANTS DONE
