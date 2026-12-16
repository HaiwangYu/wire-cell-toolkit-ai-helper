#!/bin/bash
# Issue 56: static check of which components several Wire-Cell modules in ONE art job would share, and whether their
# configurations differ (what PR #550's Main refuses).  Compiles the jsonnet of each module, then shared-cfg.py.
#   dump-cfg.sh  -> $B/cfg/{icarus0..3}.json, results via shared-cfg.py
B=/exp/sbnd/data/users/yuhw/pr545-550; H=$(dirname "$(readlink -f "$0")")
if ! grep -q 'release 7' /etc/redhat-release 2>/dev/null; then
  exec /exp/sbnd/app/users/yuhw/claude-utilities/in-gpvm-sl7.sh bash "$(readlink -f "$0")" "$@"
fi
export V56=master; source $H/setup-variant.sh >/dev/null 2>&1
mkdir -p $B/cfg; cd $B/cfg
I=/cvmfs/icarus.opensciencegrid.org/products/icarus; L=(EE EW WE WW)
for i in 0 1 2 3; do
  WIRECELL_PATH=$I/icaruscode/v10_31_00_02/wire-cell-cfg:$B/src/master/cfg:$I/icarus_data/v10_21_00/icarus_data/WirecellData \
  $B/opt/master/bin/wcsonnet -V raw_input_label=daqTPCROI:PHYSCRATEDATATPC${L[$i]} -V tpc_volume_label=$i -V reality=data \
    -V files_fields=icarus_fnal_fit_ks_P0nom.json.bz2 -V epoch=after -V signal_output_form=dense -V file_rcresp=icarus_fnal_rc_tail.json \
    -V col_threshold_factor=3.0 -V ind_threshold_factor=3.0 -C gain0=17.05212 -C gain1=12.1420344 -C gain2=13.0261362 \
    -C shaping0=1.3 -C shaping1=1.45 -C shaping2=1.3 -C gain_ADC_per_e=0.01214 -C Gaus_wide_sigma=0.06 -C Wiener_tight_U_power=4.4 -C Wiener_tight_U_sigma=0.065 -C Wiener_tight_V_power=2.6 -C Wiener_tight_V_sigma=0.065 -C Wiener_tight_W_power=3.4 -C Wiener_tight_W_sigma=0.07 -C Wire_col_sigma=2.2 -C Wire_ind_sigma=0.4 \
    -o icarus$i.json pgrapher/experiment/icarus/wcls-decode-to-sig-twofaced.jsonnet || echo "icarus$i failed"
done
ls -la $B/cfg
