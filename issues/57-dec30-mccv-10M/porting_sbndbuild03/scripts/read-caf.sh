#!/bin/bash
# read-caf.sh <batch> [id list]: run/subrun/event/wc.valid of every merged CAF (reader rse, 80 at a time, mostly waiting on
# storage) -> scan/<batch>/rse.txt.  With an id list: only those pairs, replacing their lines (after a swap or retry).
D=/exp/sbnd/data/users/yuhw/wcl-dec30; export R=$D/rse O=$D/scan/$1; W=$O/rse; [ -n "$2" ] && W=$O/rse-part; export W
mkdir -p $W; rm -f $W/*; cd /pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/$1 || exit 1
source /cvmfs/sft.cern.ch/lcg/views/LCG_109/x86_64-el9-gcc13-opt/setup.sh
if [ -n "$2" ]; then sed 's,$,/,' $2 | xargs -I{} sh -c 'ls {}*.wc.flat.caf.root'; else grep '\.wc\.flat\.caf\.root	' $O/ls.txt | cut -f1; fi > $W/paths   # ls.txt: check-batch.sh
split -n r/80 $W/paths $W/in.; ls $W/in.* | nice xargs -P 80 -I{} sh -c '$R < {} > {}.part 2> {}.err'
if [ -n "$2" ]; then grep -vFf $2 $O/rse.txt > $W/keep; cat $W/keep $W/in.*.part > $O/rse.txt; else cat $W/in.*.part > $O/rse.txt; fi
echo "$(date) read $(wc -l < $W/paths) CAFs; events $(grep -vc '^ERR' $O/rse.txt) errors $(grep -c '^ERR' $O/rse.txt)"
