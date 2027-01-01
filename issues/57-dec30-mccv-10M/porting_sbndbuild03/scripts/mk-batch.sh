#!/bin/bash
# mk-batch.sh <NN> [target events]: pair list of batch NN = the next files of one fixed shuffled order (seed 20261230),
# after WCLocal2026Nov30 and every earlier batch.
source /cvmfs/fermilab.opensciencegrid.org/products/common/etc/setups >/dev/null 2>&1; setup sam_web_client >/dev/null 2>&1
cd /exp/sbnd/data/users/yuhw/wcl-dec30/lists; N=$1; X=(--exclude /exp/sbnd/data/users/yuhw/wclocal-nov30/lists/catalog/pairs-mc-cv.tsv)
for ((i=1;i<10#$N;i++)); do f=$(printf 'batch%02d.tsv' $i); [ -s $f ] || { echo "no $f"; exit 1; }; X+=(--exclude $f); s=$f.skipped; [ -f $s ] || continue
  # the last batch tries the files again that were not on disk before
  [ $N = 10 ] && { grep -v 'not ONLINE' $s > sam/$f.noretry || true; s=sam/$f.noretry; }; [ -s $s ] && X+=(--exclude $s); done
P=aurora_SBND2026A_gen2_BNBLight_prodgenie_corsika_proton_rockbox0p1_sbnd_CV_v10_14_02_03
exec /usr/bin/python3 ../workflow/fermigrid/bin/make-pairs-bulk.py --reco1-def ${P}_reco1_sbnd --caf-def ${P}_flatcaf_sbnd --relation name --reality sim \
  --target-events ${2:-1000000} --seed 20261230 --reco1-locations sam/reco1.loc --parallel-blocks 4 "${X[@]}" -o batch$N.tsv
