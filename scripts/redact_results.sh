#!/usr/bin/env bash
set -euo pipefail
# Redact obvious secrets from a results directory before committing to private repo.
# This is a safety net; workflows also avoid printing secrets.
RESULTS="$1"
if [ ! -d "$RESULTS" ]; then echo "no results dir"; exit 0; fi
# Redact common RPC key patterns and private-key-like hex blobs
python3 - <<'PY' "$RESULTS"
import os, re, sys
root = sys.argv[1]
patterns = [
    re.compile(r'https?://[^\s"\']*(?:alchemy|infura|ankr|llamarpc|drpc)[^\s"\']*', re.I),
    re.compile(r'\b[0-9a-fA-F]{64}\b'),
    re.compile(r'ghp_[A-Za-z0-9]+'),
    re.compile(r'github_pat_[A-Za-z0-9_]+'),
]
for dp,_,fnames in os.walk(root):
    for fn in fnames:
        p=os.path.join(dp,fn)
        try:
            with open(p,'r',errors='ignore') as f: s=f.read()
        except: 
            continue
        ns=s
        for pat in patterns:
            ns=pat.sub('[REDACTED]', ns)
        if ns!=s:
            with open(p,'w') as f: f.write(ns)
print('redact: done')
PY