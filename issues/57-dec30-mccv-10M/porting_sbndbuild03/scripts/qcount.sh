#!/bin/bash
# qcount.sh <list name pattern>: "<jobs in queue> <held>" of the jobs whose command has that pairs list; exit 1 = query failed
o=$(timeout 200 jobsub_q -G sbnd --user yuhw 2>/dev/null); grep -q ' total; ' <<< "$o" || exit 1
grep -E "$1" <<< "$o" | awk '{n++; if ($6=="H") h++} END {print n+0, h+0}'
