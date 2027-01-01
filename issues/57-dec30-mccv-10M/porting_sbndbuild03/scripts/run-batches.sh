#!/bin/bash
# run-batches.sh <first> <last>: submit the batches one after another; the next goes in when <1500 jobs of the previous are left.
# Stops on a failed submission, >100 held jobs twice in a row (jobs are held for a moment while jobsub uploads their input), no Kerberos ticket, or 12 failed queue queries in a row.
cd /exp/sbnd/data/users/yuhw/wcl-dec30
last=$((10#$2)); for ((n=10#$1; n<=last; n++)); do N=$(printf %02d $n); p=$(printf %02d $((n-1))); e=0; hh=0
  while [ -e logs/submit-batch$p-part1.log ]; do
    if r=$(./qcount.sh "batch$p-part"); then e=0; read q h <<< "$r"; echo "$(date '+%F %T') batch$p: $q in queue, $h held"
      if [ $h -gt 100 ]; then hh=$((hh+1)); [ $hh -ge 2 ] && { echo "STOP: $h held"; exit 1; }; else hh=0; fi; [ $q -lt 1500 ] && break
    else e=$((e+1)); [ $e -ge 12 ] && { echo "STOP: jobsub_q failing"; exit 1; }; fi; sleep 600; done
  source ./env-krb.sh || { echo "STOP before batch$N"; exit 1; }
  echo "$(date '+%F %T') starting batch$N"; ./start-batch.sh $N || { echo "STOP: start-batch $N failed"; exit 1; }
done; echo "all submitted"
