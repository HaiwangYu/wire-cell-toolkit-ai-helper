#!/bin/bash
# Issue 55: the 10 detsim jobs (3 BNB events each of bnb-cv-10/g4.root), one directory per job.
#   stock config, serial Pgrapher (reproducible noise):  A1 A2 = master, B1 B2 = master + PR 560
#   split-plane test (nwires_separate_planes, Pgrapher): sA1 sA2 = master, sB1 sB2 = PR 560
#   stock TbbFlow engine, no ASLR:                        tA = master, tB = PR 560
R=${R:-/exp/sbnd/data/users/yuhw/pr560-sbnd/runs}
S=$(cd "$(dirname "$0")" && pwd)/run-detsim-ab.sh
NEV=${NEV:-3}
mkdir -p $R
j() { "$S" "$R/$1" "$2" "$3" "$4" 0 $NEV "${5:-aslr-on}" > "$R/$1.out" 2>&1 & }
j A1 master Pgrapher none; j A2 master Pgrapher none
j B1 pr560 Pgrapher none;  j B2 pr560 Pgrapher none
j sA1 master Pgrapher half; j sA2 master Pgrapher half
j sB1 pr560 Pgrapher half;  j sB2 pr560 Pgrapher half
j tA master TbbFlow none aslr-off; j tB pr560 TbbFlow none aslr-off
wait
echo ALL-JOBS-DONE; for d in A1 A2 B1 B2 sA1 sA2 sB1 sB2 tA tB; do echo "$d: $(tail -1 $R/$d/detsim/detsim.cmd)"; done
