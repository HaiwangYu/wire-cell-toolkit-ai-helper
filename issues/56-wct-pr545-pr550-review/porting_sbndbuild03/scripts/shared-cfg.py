#!/usr/bin/env python3
"""Issue 56: shared-cfg.py <cfg1.json> <cfg2.json> ... : components (type:name) present in more than one compiled
Wire-Cell configuration, split into identical and different 'data'.  Different = PR #550 throws when both are live."""
import json, sys, os
C = {os.path.basename(p)[:-5]: {'%s:%s' % (c['type'], c.get('name', '')): c.get('data', {}) for c in json.load(open(p))
                               if c['type'] != 'wire-cell'} for p in sys.argv[1:]}
keys = sorted(set().union(*C.values()))
sh = [k for k in keys if sum(k in c for c in C.values()) > 1]
dif = [k for k in sh if len({json.dumps(c[k], sort_keys=True) for c in C.values() if k in c}) > 1]
print('files: ' + ', '.join('%s (%d components)' % (n, len(c)) for n, c in C.items()))
print('shared: %d, identical: %d, DIFFERENT: %d' % (len(sh), len(sh) - len(dif), len(dif)))
for k in dif:
    ds = [c[k] for c in C.values() if k in c]
    kk = sorted({q for d in ds for q in d if len({json.dumps(x.get(q), sort_keys=True) for x in ds}) > 1})
    print('  %-40s differing keys: %s' % (k, ', '.join(kk)))
