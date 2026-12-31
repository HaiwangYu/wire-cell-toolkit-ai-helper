#!/bin/bash
# swap-8gb.sh <batch>: every pair that is OK in <batch>-mem8g takes its place in <batch>; the first try is renamed into
# <batch>-firsttry (nothing is deleted). Then refresh scan/<batch>/{ls,done,rse}.txt for those pairs.
D=/exp/sbnd/data/users/yuhw/wcl-dec30; B=$1; P=/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30; O=$D/scan/$B; L=$D/lists/$B.recovered-8gb.txt
mkdir -p $P/$B-firsttry; touch $L
while read i; do n=$P/$B-mem8g/$i
  [ "$(head -1 $n/$i.done 2>/dev/null)" = "status	OK" ] || { echo "not OK, left: $i"; continue; }
  [ $(ls $n | wc -l) = 3 ] && ls $n | grep -q 'wc.flat.caf.root$' && [ ! -e $P/$B-firsttry/$i ] && mv -n $P/$B/$i $P/$B-firsttry/$i && [ ! -e $P/$B/$i ] && mv -n $n $P/$B/$i && echo $i >> $L || echo "PROBLEM $i"
done < $D/lists/$B.mem8g-ids.txt
echo "$(wc -l < $L) swapped"; cd $P/$B
for f in ls done; do grep -vFf $L $O/$f.txt > $O/$f.keep; done
{ cat $O/ls.keep; xargs -I{} find {} -type f -printf '%p\t%s\n' < $L; } > $O/ls.txt; { cat $O/done.keep; xargs -I{} grep -H "" {}/{}.done < $L; } > $O/done.txt
$D/read-caf.sh $B $L
