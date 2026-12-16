#!/bin/bash
# Issue 56: detsim (sim + NF + SP + DNN ROI, 3 BNB events) of the four variants.
#   P-*: serial Pgrapher (reproducible noise), master twice;  T-*: stock TbbFlow with ASLR off.
B=/exp/sbnd/data/users/yuhw/pr545-550; R=$B/detsim; S=$(dirname "$(readlink -f "$0")")/run-detsim.sh; mkdir -p $R
j() { taskset -c 32-63 "$S" "$R/$1" "$2" "$3" none 0 3 "${4:-aslr-on}" > "$R/$1.out" 2>&1 & }
j P-master master Pgrapher; j P-master2 master Pgrapher; j P-pr545 pr545 Pgrapher; j P-pr550 pr550 Pgrapher; j P-both both Pgrapher
j T-master master TbbFlow aslr-off; j T-pr545 pr545 TbbFlow aslr-off; j T-pr550 pr550 TbbFlow aslr-off; j T-both both TbbFlow aslr-off
wait; echo DETSIM-DONE; for d in $R/*/; do echo "$(basename $d): $(tail -1 $d/detsim/detsim.cmd)"; done
