#!/bin/bash
# Issue 55: build WCT master 93fae5ed (A, control) and master + PR #560 head 843c7cbf (B).
# Same configure as the Nov30 release (issue 52 build.sh).  Runs the SL7 container itself.
#   A: full install -> $OPT/master
#   B: checkout 843c7cbf in the same worktree, rebuild (only sigproc changes), then
#      $OPT/pr560/lib = symlinks to A's libs except libWireCellSigProc.so (B's build).
SRC=/exp/sbnd/data/users/yuhw/wct-pr560
OPT=/exp/sbnd/data/users/yuhw/opt-pr560
B52=/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/52-wclocal-2026nov30/porting_sbndbuild03/scripts/build.sh
W=/exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh
export J=${J:-12}
set -e
cd $SRC
git checkout -q --detach 93fae5ed
$W bash -c "$B52 $SRC $OPT/master configure"
$W bash -c "J=$J $B52 $SRC $OPT/master install"
git checkout -q --detach 843c7cbf
$W bash -c "source /exp/sbnd/app/users/yuhw/wcp-porting-img/sbnd/setup-local-opt.sh >/dev/null 2>&1; cd $SRC && CXXFLAGS=-DSPDLOG_FMT_EXTERNAL ./wcb -j$J --notests"
mkdir -p $OPT/pr560/lib
for f in $OPT/master/lib/*; do ln -sfn $f $OPT/pr560/lib/; done
rm -f $OPT/pr560/lib/libWireCellSigProc.so
cp -p $SRC/build/sigproc/libWireCellSigProc.so $OPT/pr560/lib/
md5sum $OPT/master/lib/libWireCellSigProc.so $OPT/pr560/lib/libWireCellSigProc.so
echo BUILD-AB DONE
