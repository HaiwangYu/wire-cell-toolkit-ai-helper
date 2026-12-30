#!/bin/bash
# watch.sh <batch>: every 10 min, log the queue and the number of pair folders; exit when the queue is empty
# (seen twice), more than 100 jobs are held, or jobsub_q fails 6 times in a row.
D=/exp/sbnd/data/users/yuhw/wcl-dec30; L=$D/logs/progress-$1.log; z=0; e=0
while :; do
  q=$(timeout 120 jobsub_q -G sbnd --user yuhw 2>/dev/null | grep ' total; ' | tail -1)
  n=$(ls -U /pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/$1 | wc -l)
  echo "$(date '+%F %T') folders $n | ${q:-query failed}" | tee -a $L > $D/logs/last-$1
  if [ -z "$q" ]; then e=$((e+1)); [ $e -ge 6 ] && { echo "jobsub_q failing"; break; }
  else e=0; case $q in "0 total"*) z=$((z+1)); [ $z -ge 2 ] && { echo "queue empty"; break; } ;; *) z=0 ;; esac
    h=$(sed -E 's/.* ([0-9]+) held.*/\1/' <<< "$q"); [ "$h" -gt 100 ] && { echo "$h held"; break; }; fi
  sleep 600
done; tail -2 $L
