#!/bin/bash
# wait-ids.sh <folder> <id list>: every 2 min; ends when every pair has its .done, or the queue is empty twice
P=/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/$1; z=0
while :; do n=0; while read i; do [ -e $P/$i/$i.done ] && n=$((n+1)); done < $2; [ $n -ge $(wc -l < $2) ] && break
  case "$(timeout 100 jobsub_q -G sbnd --user yuhw 2>/dev/null | grep ' total; ')" in "0 total"*) z=$((z+1)); [ $z -ge 2 ] && break ;; *) z=0 ;; esac; sleep 120; done
echo "$n of $(wc -l < $2) have .done"; while read i; do echo "$i $(head -1 $P/$i/$i.done 2>/dev/null)"; done < $2
