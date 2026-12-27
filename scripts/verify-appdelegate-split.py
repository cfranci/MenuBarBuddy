#!/usr/bin/env python3
"""Check the Round 2 AppDelegate split lost no code vs the pre-split file at 7aaa214.
Compares whitespace/`private`-normalized line multisets. Exit 1 if any original line is missing."""
# REQ-015#6624
import collections, glob, re, subprocess, sys
orig = subprocess.check_output(['git', 'show', '7aaa214:Sources/MenuBarBuddy/AppDelegate.swift']).decode()
files = ['Sources/MenuBarBuddy/AppDelegate.swift'] + sorted(glob.glob('Sources/MenuBarBuddy/AppDelegate+*.swift')) \
    + ['Sources/MenuBarBuddy/Models/CollapseModels.swift', 'Sources/MenuBarBuddy/Util/NSColor+Hex.swift']
new = '\n'.join(open(f).read() for f in files)
def norm(t):
    return collections.Counter(re.sub(r'\bprivate ', '', l).strip() for l in t.split('\n') if l.strip())
missing = norm(orig) - norm(new)
print('missing lines:', dict(missing) or 'none')
sys.exit(1 if missing else 0)
