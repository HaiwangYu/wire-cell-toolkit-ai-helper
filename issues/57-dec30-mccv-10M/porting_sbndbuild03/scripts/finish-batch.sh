#!/bin/bash
# finish-batch.sh <NN>: wait for batch NN's main jobs, check, rerun (pairs without .done: 1 per job; rc 137 pairs: 8 GB),
# open every CAF, swap in the recovered pairs, make the catalog.  Ends with a summary; the README is done by hand.
cd /exp/sbnd/data/users/yuhw/wcl-dec30; N=$1; B=batch$N; O=scan/$B; P=/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30
waitq() {   # wait until no job of that list is in the queue (or all that are left are held), seen twice
  local z=0 r q h
  while :; do
    if r=$(./qcount.sh "$1"); then read q h <<< "$r"; echo "$(date '+%F %T') $1: $q in queue, $h held" >> logs/finish-$B.q
      if [ $q = $h ]; then z=$((z+1)); [ $z -ge 2 ] && { [ $h = 0 ] || echo "$h jobs held: $1"; return 0; }; else z=0; fi; fi
    sleep 300
  done; }
while [ ! -s logs/submit-$B-part1.log ] || ! grep -q 'Use job id' logs/submit-$B-part1.log; do sleep 300; done
waitq "$B-part"; echo "$(date '+%F %T') main pass over"; ./check-batch.sh $B
nu=$(wc -l < $O/unfinished.txt); np=$(wc -l < $O/partial.txt)
[ $nu -gt 2000 ] || [ $np -gt 200 ] && { echo "STOP: $nu unfinished, $np partial - look first"; exit 1; }
export P B; xargs -P 12 -I{} sh -c 'echo "{} $(tar xzOf $P/$B/{}/{}.logs.tar.gz run_pair.log | grep -oE "step[12][^;]* rc [0-9]+|skipping event" | grep -v " rc 0" | tr "\n" ";")"' < $O/partial.txt > $O/reasons.txt
cut -d' ' -f2- $O/reasons.txt | sed -E 's/s[0-9]+-[0-9]+/sX/g' | sort | uniq -c
grep 'rc 137' $O/reasons.txt | cut -d' ' -f1 > lists/$B.mem8g-ids.txt; touch lists/$B.recovered-8gb.txt
source ./env-krb.sh || exit 1; export WC_GRID_AVOID_HOSTS=fnpc9015.fnal.gov
pick() { head -1 lists/$B.tsv; grep -Ff $1 lists/$B.tsv; }
if [ $nu -gt 0 ]; then pick $O/unfinished.txt > lists/$B-retry.tsv; cp $O/unfinished.txt $O/retried.txt
  ./submit-dec30.sh Dec30 $B lists/$B-retry.tsv 1 > logs/submit-$B-retry.log 2>&1; grep 'submitted to\|Use job' logs/submit-$B-retry.log || { echo "STOP: retry submission failed"; exit 1; }; fi
if [ -s lists/$B.mem8g-ids.txt ]; then pick lists/$B.mem8g-ids.txt > lists/$B-mem8g.tsv
  MEM=8000MB ./submit-dec30.sh Dec30 $B-mem8g lists/$B-mem8g.tsv 1 > logs/submit-$B-mem8g.log 2>&1; grep 'submitted to\|Use job' logs/submit-$B-mem8g.log || { echo "STOP: 8 GB submission failed"; exit 1; }; fi
./read-caf.sh $B & rp=$!; [ $nu -gt 0 ] || [ -s lists/$B.mem8g-ids.txt ] && waitq "$B-(retry|mem8g)"; wait $rp
if [ $nu -gt 0 ]; then ./check-batch.sh $B; ./read-caf.sh $B $PWD/$O/retried.txt; [ -s $O/unfinished.txt ] && { echo "STOP: $(wc -l < $O/unfinished.txt) pairs still unfinished"; exit 1; }; fi
[ -s lists/$B.mem8g-ids.txt ] && ./swap-8gb.sh $B
python3 catalog.py $B; awk -F'\t' 'NR>1 && $2!="OK"{print "events lost split/snap:", $4-$5, $4-$6}' catalog/$B/status.tsv | sort | uniq -c
python3 - $B <<'Q'
import gzip, glob, sys
r = lambda f: {tuple(l.split('\t')[1:4]) for l in gzip.open(f, 'rt') if l[0] != '#'}
B = sys.argv[1]; a = r(f'catalog/{B}/events.tsv.gz'); print('unique events', len(a))
for f in ['/pnfs/sbnd/persistent/users/yuhw/prod-fermigrid/WCLocal2026Nov30/lists/events-mc-cv.tsv.gz'] + sorted(glob.glob('catalog/batch*/events.tsv.gz')):
    if B not in f: print('in common with', f.split('/')[-2] if 'catalog' in f else 'Nov30', len(a & r(f)))
Q
echo "$(date '+%F %T') finish-batch $B complete"
