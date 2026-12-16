#!/bin/bash
# Issue 56: build and run multimain against one toolkit variant.   run-multimain.sh <variant> <toy|icarus> 
B=/exp/sbnd/data/users/yuhw/pr545-550; V=$1; W=$2; H=$(dirname "$(readlink -f "$0")")
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then
  exec /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash "$(readlink -f "$0")" "$@"
fi
export V56=$V; source $H/../setup-variant.sh >/dev/null 2>&1
O=$B/opt/$V; P=/cvmfs/larsoft.opensciencegrid.org/products; mkdir -p $B/multimain; cd $B/multimain
X=multimain-$V
[ $X -nt $H/multimain.cxx ] || g++ -std=c++17 -O1 -DSPDLOG_FMT_EXTERNAL -DFMT_HEADER_ONLY -I$O/include -I$P/jsoncpp/v1_9_5a/Linux64bit+3.10-2.17-e26-prof/include \
  -I$P/boost/v1_82_0/Linux64bit+3.10-2.17-e26-prof/include -I$P/eigen/v23_08_01_66e8f/include/eigen3 -I$P/spdlog/v1_14_1/Linux64bit+3.10-2.17-e26-prof/include \
  -I$P/fmt/v11_0_2/Linux64bit+3.10-2.17-e26-prof/include $H/multimain.cxx -o $X -L$O/lib -lWireCellApps -lWireCellAux -lWireCellIface -lWireCellUtil \
  -Wl,-rpath,$O/lib -Wl,-rpath-link,$LD_LIBRARY_PATH -L$P/jsoncpp/v1_9_5a/Linux64bit+3.10-2.17-e26-prof/lib -ljsoncpp \
  -L$P/boost/v1_82_0/Linux64bit+3.10-2.17-e26-prof/lib -lboost_exception -lboost_filesystem -ldl || exit 2
D=defstate-$V
[ $D -nt $H/defstate.cxx ] || g++ -std=c++17 -O1 -DSPDLOG_FMT_EXTERNAL -DFMT_HEADER_ONLY -I$O/include -I$P/jsoncpp/v1_9_5a/Linux64bit+3.10-2.17-e26-prof/include \
  -I$P/boost/v1_82_0/Linux64bit+3.10-2.17-e26-prof/include -I$P/eigen/v23_08_01_66e8f/include/eigen3 -I$P/spdlog/v1_14_1/Linux64bit+3.10-2.17-e26-prof/include \
  -I$P/fmt/v11_0_2/Linux64bit+3.10-2.17-e26-prof/include -I$P/gojsonnet/v0_18_0/Linux64bit+3.10-2.17-e26/include $H/defstate.cxx -o $D -L$O/lib -lWireCellApps -lWireCellAux -lWireCellIface -lWireCellUtil \
  -Wl,-rpath,$O/lib -Wl,-rpath-link,$LD_LIBRARY_PATH -L$P/jsoncpp/v1_9_5a/Linux64bit+3.10-2.17-e26-prof/lib -ljsoncpp \
  -L$P/boost/v1_82_0/Linux64bit+3.10-2.17-e26-prof/lib -lboost_exception -lboost_filesystem -ldl || exit 2
case $W in
  defstate)   # run-multimain.sh <variant> defstate <plugins> <app> <cfg.json>
    I=/cvmfs/icarus.opensciencegrid.org/products/icarus; export WIRECELL_PATH=$WIRECELL_PATH:$I/icarus_data/v10_21_00/icarus_data/WirecellData
    ./$D $3 $4 $5 ;;
  toy)
    echo "--- $V: 2 Mains, unnamed Pgrapher, different edges"; RUN=1 ./$X WireCellGen,WireCellPgraph Pgrapher $H/toy.jsonnet,V:n=1,V:named=false $H/toy.jsonnet,V:n=2,V:named=false
    echo "--- $V: 2 Mains, each Pgrapher with its own name"
    RUN=1 ./$X WireCellGen,WireCellPgraph Pgrapher $H/toy.jsonnet,V:n=1,V:named=true,A:Pgrapher:p1 $H/toy.jsonnet,V:n=2,V:named=true,A:Pgrapher:p2 ;;
  icarus-named)   # compiled ICARUS configs with a distinct Pgrapher name per module
    I=/cvmfs/icarus.opensciencegrid.org/products/icarus; export WIRECELL_PATH=$WIRECELL_PATH:$I/icarus_data/v10_21_00/icarus_data/WirecellData
    echo "--- $V: ICARUS stage0, Pgrapher named per module"
    ${MMPRE:+env LD_PRELOAD=$MMPRE} ./$X WireCellGen,WireCellSigProc,WireCellRoot,WireCellPgraph,WireCellLarsoft,WireCellHio,WireCellPytorch Pgrapher $(for i in 0 1 2 3; do echo $B/cfg/icarus-named$i.json,A:Pgrapher:vol$i; done) ;;
  icarus)
    I=/cvmfs/icarus.opensciencegrid.org/products/icarus; C=$I/icaruscode/v10_31_00_02/wire-cell-cfg
    export WIRECELL_PATH=$C:$B/src/$V/cfg:$I/icarus_data/v10_21_00/icarus_data/WirecellData
    # the parameters of stage0_icarus_defs.fcl + wcls-decode-to-sig-base.fcl for decon2droi{EE,EW,WE,WW}
    A=()
    for i in 0 1 2 3; do L=(EE EW WE WW)
      A+=("pgrapher/experiment/icarus/wcls-decode-to-sig-twofaced.jsonnet,V:raw_input_label=daqTPCROI:PHYSCRATEDATATPC${L[$i]},V:tpc_volume_label=$i,V:reality=data,V:files_fields=icarus_fnal_fit_ks_P0nom.json.bz2,V:epoch=after,V:signal_output_form=dense,V:file_rcresp=icarus_fnal_rc_tail.json,V:col_threshold_factor=3.0,V:ind_threshold_factor=3.0,C:gain0=17.05212,C:gain1=12.1420344,C:gain2=13.0261362,C:shaping0=1.3,C:shaping1=1.45,C:shaping2=1.3,C:gain_ADC_per_e=0.01214,C:Gaus_wide_sigma=0.06,C:Wiener_tight_U_power=4.4,C:Wiener_tight_U_sigma=0.065,C:Wiener_tight_V_power=2.6,C:Wiener_tight_V_sigma=0.065,C:Wiener_tight_W_power=3.4,C:Wiener_tight_W_sigma=0.07,C:Wire_col_sigma=2.2,C:Wire_ind_sigma=0.4")
    done
    echo "--- $V: ICARUS stage0 (icaruscode v10_31_00_02), the 4 decon2droi modules"
    ${MMPRE:+env LD_PRELOAD=$MMPRE} ./$X WireCellGen,WireCellSigProc,WireCellRoot,WireCellPgraph,WireCellLarsoft,WireCellHio,WireCellPytorch Pgrapher "${A[@]}" ;;
esac
