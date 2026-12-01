#!/bin/bash
# Issue 52 local smoke: launch one variant in the background.  launch-smoke.sh <on|n16|off> <list> 
S=/exp/sbnd/data/users/yuhw/wclocal-nov30/smoke; H=$(dirname "$(readlink -f "$0")")
v=$1; L=$2; mkdir -p $S/logs
case $v in
  on)  ;;
  n16) export WCL_SETUP=/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/48-wclocal-2026nov16-productions/porting_sbndbuild03/scripts/setup-wcl.sh ;;
  off) export WCL_NO_RELEASE_ENV=1 ;;
esac
nohup $H/run-pairs30.sh $L $S/runs/${RUNDIR:-$v} > $S/logs/${RUNDIR:-$v}.log 2>&1 < /dev/null &
echo "$v launched pid $!"
