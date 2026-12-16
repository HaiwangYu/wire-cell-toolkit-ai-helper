#!/bin/bash
# Issue 56: build larwirecell ad5d942 (the Nov30 source) against one toolkit variant, out of tree.
#   build-lwc.sh <variant>      -> $B/lwc/<variant>/lib/*.so
# Needed for pr550 / both: NamedFactory.h adds a mutex member to the factory classes, so a larwirecell
# compiled with the old header must not be mixed with the new toolkit.  Built for master too (same recipe).
B=/exp/sbnd/data/users/yuhw/pr545-550; V=${1:?variant}; M=/exp/sbnd/app/users/yuhw/larsoft-wct036/v10_14_02
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then
  exec /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash "$(readlink -f "$0")" "$@"
fi
source /nashome/y/yuhw/.bashrc >/dev/null 2>&1
source /exp/sbnd/app/users/yuhw/wcp-porting-img/sbnd/setup-local-opt.sh >/dev/null 2>&1
O=$B/opt/$V
cp -n $B/src/$V/util/inc/WireCellUtil/custard/miniz.h $O/include/WireCellUtil/custard/ 2>/dev/null
setup cetmodules v3_24_01 || exit 1   # the only build-only product (mrbsetenv is an alias, not usable in a script)
export WIRECELL_FQ_DIR=$O CMAKE_PREFIX_PATH=$O:$CMAKE_PREFIX_PATH
mkdir -p $B/lwc/$V && cd $B/lwc/$V || exit 1
CM=/cvmfs/larsoft.opensciencegrid.org/products/cmake/v3_27_4/Linux64bit+3.10-2.17/bin/cmake
C=$M/build_slf7.x86_64/larwirecell/CMakeCache.txt
echo "cached flags: $(grep -E '^CMAKE_(CXX_FLAGS|CXX_COMPILER|CXX_STANDARD|BUILD_TYPE)[:_]' $C | tr '\n' ' ')"
P=/cvmfs/larsoft.opensciencegrid.org/products
FL="-DSPDLOG_FMT_EXTERNAL -DFMT_HEADER_ONLY -I$P/spdlog/v1_14_1/Linux64bit+3.10-2.17-e26-prof/include -I$P/fmt/v11_0_2/Linux64bit+3.10-2.17-e26-prof/include"   # as the MRB build
# spdlog 1.14.1 as the toolkit and the production (MRB) build; the ups environment would give 1.9.2.
$CM -Dspdlog_DIR=$P/spdlog/v1_14_1/Linux64bit+3.10-2.17-e26-prof/lib64/cmake/spdlog -DCMAKE_CXX_FLAGS="$FL" -DCMAKE_INSTALL_PREFIX=$B/lwc/$V/inst -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_STANDARD=17 \
    -DCMAKE_CXX_COMPILER=$(command -v g++) -DCMAKE_C_COMPILER=$(command -v gcc) $M/srcs/larwirecell || { echo "cmake failed"; exit 1; }
make -j${J:-8} || { echo "make failed"; exit 1; }
grep -h "WireCell_INCLUDE_DIR:" CMakeCache.txt; find . -name "lib*.so" | wc -l; echo "LWC $V DONE"
