#!/bin/bash
# read-batch.sh <batch>: file scan, all .done markers, and run/subrun/event/wc.valid of every CAF (compiled reader rse), into scan/<batch>/
D=/exp/sbnd/data/users/yuhw/wcl-dec30; export O=$D/scan/$1; mkdir -p $O/rse $O/done $O/ls; rm -f $O/*/*.part
cd /pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/$1 || exit 1
ls -U | xargs -P 12 -n 300 sh -c 'find "$@" -type f -printf "%p\t%s\n" > $O/ls/$$.part' _; cat $O/ls/*.part > $O/ls.txt
source /cvmfs/sft.cern.ch/lcg/views/LCG_109/x86_64-el9-gcc13-opt/setup.sh
grep '\.done	' $O/ls.txt | cut -f1 | xargs -P 16 -n 200 sh -c 'grep -H "" "$@" > $O/done/$$.part' _; cat $O/done/*.part > $O/done.txt
export R=$D/rse
grep '\.wc\.flat\.caf\.root	' $O/ls.txt | cut -f1 | nice xargs -P 40 -n 100 sh -c 'printf "%s\n" "$@" | $R > $O/rse/$$.part 2> $O/rse/$$.err' _
cat $O/rse/*.part > $O/rse.txt; cat $O/rse/*.err | sort | uniq -c | sort -rn | head > $O/rse.err
echo "done $(date) CAFs $(grep -c '\.wc\.flat\.caf\.root	' $O/ls.txt) events $(grep -vc '^ERR' $O/rse.txt) errors $(grep -c '^ERR' $O/rse.txt)"
