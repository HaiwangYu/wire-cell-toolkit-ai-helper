#!/bin/bash
# check-batch.sh <batch>: list persistent + scratch, read every .done, get the job history (all in parallel), then summarize:
# pairs by status, size mismatches, failed jobs by node; writes scan/<batch>/{unfinished,partial}.txt
D=/exp/sbnd/data/users/yuhw/wcl-dec30; B=$1; export O=$D/scan/$B; mkdir -p $O/{ls,sc,dn}; rm -f $O/{ls,sc,dn}/*.part
P=/pnfs/sbn/persistent/users/yuhw/wirecell_prod/Dec30/$B; S=/pnfs/sbnd/scratch/users/yuhw/prod-fermigrid/Dec30/$B
(cd $P && ls -U | xargs -P 10 -n 300 sh -c 'find "$@" -type f -printf "%p\t%s\n" > $O/ls/$$.part' _; cat $O/ls/*.part > $O/ls.txt) &
(cd $S && ls -U | xargs -P 10 -n 300 sh -c 'find "$@" -type f -printf "%p\t%s\n" > $O/sc/$$.part' _; cat $O/sc/*.part > $O/sc.txt) &
(cd $P && ls -U | sed 's/.*/&\/&.done/' | xargs -P 64 -n 100 sh -c 'grep -sH "" "$@" > $O/dn/$$.part' _; cat $O/dn/*.part > $O/done.txt) &
for k in 0 1; do j=$(grep -h 'Use job id' $D/logs/submit-$B-part$k.log | grep -oE '[0-9]+\.0@jobsub[0-9]+'); [ -s $O/hist$k.txt ] || timeout 110 condor_history -pool gpcollector03.fnal.gov -name ${j##*@}.fnal.gov ${j%%.*} -limit 9999 -af ProcId ExitCode JobStatus NumJobStarts RemoteWallClockTime LastRemoteHost > $O/hist$k.txt 2>/dev/null & done
wait
python3 - $D $B <<'P'
import sys, collections as C
D, B = sys.argv[1:]; O = f'{D}/scan/{B}'; R = lambda f: [l.split('\t')[0] for l in open(f) if not l.startswith('#')]
want = R(f'{D}/lists/{B}.tsv'); sz = {}; n = C.Counter()
for f in ('ls', 'sc'):
    for l in open(f'{O}/{f}.txt'): p, s = l.rstrip('\n').split('\t'); sz[p] = int(s); n[p.split('/')[0]] += 1
st = {}; bad = 0; nf = 0
for l in open(f'{O}/done.txt'):
    k, v = l.rstrip('\n').split('.done:', 1); i = k.split('/')[0]; v = v.split('\t')
    if v[0] == 'status': st[i] = v[1]
    if v[0] == 'file': nf += 1; bad += sz.get(f'{i}/{v[2]}') != int(v[1])
print('status', C.Counter(st.get(i, 'no .done') for i in want), '| files checked', nf, 'size mismatches', bad)
un = [i for i in want if i not in st]; pa = [i for i in want if st.get(i) not in (None, 'OK')]
print('unfinished pairs by number of files present', C.Counter(n[i] for i in un))
open(f'{O}/unfinished.txt', 'w').writelines(i + '\n' for i in un); open(f'{O}/partial.txt', 'w').writelines(i + '\n' for i in pa)
U = set(un)
for k in (0, 1):
    ids = R(f'{D}/lists/{B}-part{k}.tsv'); badj = {j // 6 for j, i in enumerate(ids) if i in U}; H = [l.split() for l in open(f'{O}/hist{k}.txt')]
    print('part', k, 'history', len(H), 'exit codes', C.Counter(x[1] for x in H), 'jobs with unfinished pairs', len(badj))
    al = C.Counter(x[-1].split('@')[-1] for x in H); fh = C.Counter(x[-1].split('@')[-1] for x in H if int(x[0]) in badj)
    print('   nodes:', [(h, f'{c} of {al[h]}') for h, c in fh.most_common(8)])
P
