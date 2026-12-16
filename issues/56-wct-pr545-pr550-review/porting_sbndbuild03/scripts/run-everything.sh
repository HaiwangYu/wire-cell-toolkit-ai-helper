#!/bin/bash
# Issue 56: chain (4 variants + master repeat) -> detsim -> data NF+SP -> comparisons.  Start detached (setsid nohup).
H=$(dirname "$(readlink -f "$0")"); B=/exp/sbnd/data/users/yuhw/pr545-550; R=$H/../results; PY=/exp/sbnd/app/users/yuhw/wire-cell-python/venv/bin/python
say() { echo "$(/bin/date '+%F %T') $*"; }
say chain start
for x in "master master" "master master-rep" "pr545 pr545" "pr550 pr550" "both both"; do set -- $x; $H/run-chain.sh $1 $2 > $B/logs/chain-$2.log 2>&1 & done; wait
say chain done; for d in master master-rep pr545 pr550 both; do say "$d: $(tail -1 $B/chain/$d/pool.log)"; done
for t in master-rep pr545 pr550 both; do taskset -c 32-63 $PY $H/cmp-chain.py $B/chain/master $B/chain/$t --json $B/chain/cmp-$t.json > $R/chain-$t.txt 2>&1 & done
$H/run-detsim-all.sh; say detsim done
for v in master pr545 pr550 both; do taskset -c 32-63 $H/run-data-sp.sh $B/datasp/$v $v & done; wait
say data-sp and chain comparison done; tail -qn 1 $R/chain-*.txt
say EVERYTHING-DONE
