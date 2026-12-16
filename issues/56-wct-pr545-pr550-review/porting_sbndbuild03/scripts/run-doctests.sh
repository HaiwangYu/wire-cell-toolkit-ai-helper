#!/bin/bash
# Issue 56: run the doctest programs (already built by `wcb --tests`; the waf target itself stops on a 404 of the test-data
# download, on master too) of every package, per variant.   run-doctests.sh <variant>...   -> $B/logs/dt/<variant>/<pkg>.log
B=/exp/sbnd/data/users/yuhw/pr545-550
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then exec /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash "$(readlink -f "$0")" "$@"; fi
for x56 in "$@"; do ( export V56=$x56; source $(dirname "$(readlink -f "$0")")/setup-variant.sh >/dev/null 2>&1; export OMP_NUM_THREADS=2
  v=$V56   # only now: setup-wcl.sh uses $v itself
  mkdir -p $B/logs/dt/$v; cd $B/src/$v || exit 1
  for x in build/*/wcdoctest-*; do [ -x $x ] && [ -f $x ] || continue; case $x in *.cxx|*.o) continue;; esac; p=$(basename $x); p=${p#wcdoctest-}
    timeout 1500 $x > $B/logs/dt/$v/$p.log 2>&1; rc=$?
    echo "$v $p rc=$rc $(grep -a '\[doctest\] test cases' $B/logs/dt/$v/$p.log | tail -1 | sed 's/\x1b\[[0-9;]*m//g; s/\[doctest\] //; s/  */ /g')"; done ) & done; wait
