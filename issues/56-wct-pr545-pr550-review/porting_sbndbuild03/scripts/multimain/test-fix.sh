#!/bin/bash
# Issue 56: PR #550 with hash-user-config.patch (libWireCellApps only), ICARUS stage0 as is / with named Pgraphers.
B=/exp/sbnd/data/users/yuhw/pr545-550; H=$(dirname "$(readlink -f "$0")")
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then exec /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash "$(readlink -f "$0")" "$@"; fi
export V56=pr550; source $H/../setup-variant.sh >/dev/null 2>&1; O=$B/opt/pr550; P=/cvmfs/larsoft.opensciencegrid.org/products; cd $B/fixtest
g++ -std=c++17 -O2 -fPIC -shared -DSPDLOG_FMT_EXTERNAL -DFMT_HEADER_ONLY -I$B/src/pr550/apps/inc -I$B/src/pr550/build/apps -I$B/src/pr550/build -I$O/include -I$P/jsoncpp/v1_9_5a/Linux64bit+3.10-2.17-e26-prof/include \
 -I$P/boost/v1_82_0/Linux64bit+3.10-2.17-e26-prof/include -I$P/eigen/v23_08_01_66e8f/include/eigen3 -I$P/spdlog/v1_14_1/Linux64bit+3.10-2.17-e26-prof/include -I$P/gojsonnet/v0_18_0/Linux64bit+3.10-2.17-e26/include \
 -I$P/fmt/v11_0_2/Linux64bit+3.10-2.17-e26-prof/include -I$P/fftw/v3_3_10/Linux64bit+3.10-2.17/include Main.cxx -o libmainfix.so || exit 2
for w in icarus icarus-named; do echo "### PR 550 + hash-user-config.patch"; MMPRE=$B/fixtest/libmainfix.so $H/run-multimain.sh pr550 $w 2>&1 | grep -a -e "^---" -e "^Main" -e RESULT -e errmsg -e rror | cut -c1-260; done
