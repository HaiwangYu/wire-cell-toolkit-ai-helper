# source: use the newest still-valid Kerberos ticket of yuhw and renew it
for c in $(ls -t /tmp/krb5cc_53514_* 2>/dev/null); do klist -s -c $c && { export KRB5CCNAME=FILE:$c; break; }; done
kinit -R 2>/dev/null; klist -s || { echo "NO VALID KERBEROS TICKET"; false; }
