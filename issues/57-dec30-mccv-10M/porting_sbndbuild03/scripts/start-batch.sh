#!/bin/bash
# start-batch.sh <NN>: make the pair list of batch NN, check it, split it in two submissions (<10,000 jobs each), submit both
set -eu; cd /exp/sbnd/data/users/yuhw/wcl-dec30; N=$1; B=batch$N
[ ! -e logs/submit-$B-part0.log ] || { echo "$B was already submitted"; exit 1; }
[ -s lists/$B.tsv ] || lists/mk-batch.sh $N > lists/mk-$B.log 2>&1 || { tail -5 lists/mk-$B.log; exit 1; }
python3 - $B <<'P'
import sys, glob
B = sys.argv[1]; R = lambda f: [l.rstrip('\n').split('\t') for l in open(f) if not l.startswith('#')]
r = R(f'lists/{B}.tsv'); ids = {x[0] for x in r}
old = {x[0] for x in R('/exp/sbnd/data/users/yuhw/wclocal-nov30/lists/catalog/pairs-mc-cv.tsv')}
for f in glob.glob('lists/batch[0-9][0-9].tsv'):
    if f != f'lists/{B}.tsv': old |= {x[0] for x in R(f)}
bad = [x for x in r if len(x) < 5 or x[1] != 'sim' or not x[4].isdigit() or int(x[4]) < 1 or x[0] not in x[2] or x[0] not in x[3]]
print(B, len(r), 'pairs', sum(int(x[4]) for x in r), 'events; duplicates', len(r) - len(ids), 'in Nov30 or other batches', len(ids & old), 'bad rows', len(bad))
if len(r) != len(ids) or ids & old or bad or len(r) > 119000: sys.exit('LIST CHECK FAILED')
h = (len(r) // 2 + 5) // 6 * 6
for k, p in enumerate((r[:h], r[h:])): open(f'lists/{B}-part{k}.tsv', 'w').write('#id\treality\treco1\tcaf\treco1_events\n' + ''.join('\t'.join(x) + '\n' for x in p))
P
export WC_GRID_AVOID_HOSTS=${WC_GRID_AVOID_HOSTS-fnpc9015.fnal.gov}
for k in 0 1; do ./submit-dec30.sh Dec30 $B lists/$B-part$k.tsv 6 > logs/submit-$B-part$k.log 2>&1 || { echo "submit part$k failed"; tail -5 logs/submit-$B-part$k.log; exit 1; }
  grep 'submitted to cluster\|Use job id' logs/submit-$B-part$k.log; done
