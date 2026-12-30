source /cvmfs/fermilab.opensciencegrid.org/products/common/etc/setups >/dev/null 2>&1
setup sam_web_client >/dev/null 2>&1; export SAM_EXPERIMENT=sbnd
cd $(dirname $(readlink -f $0))
P=aurora_SBND2026A_gen2_BNBLight_prodgenie_corsika_proton_rockbox0p1_sbnd_CV_v10_14_02_03
samweb list-file-locations --defname=${P}_reco1_sbnd > reco1.loc 2> reco1.err; echo "reco1 rc $? $(wc -l < reco1.loc)" 
samweb list-files --summary "defname: ${P}_flatcaf_sbnd" > flatcaf.sum 2>&1; echo "flatcaf rc $?"; cat flatcaf.sum
samweb list-files --summary "defname: ${P}_reco1_sbnd and sbn_dm.event_count > 0" > nonempty.sum 2>&1; echo "nonempty rc $?"; cat nonempty.sum
