#!/bin/sh
# Enforce the Layer 1 bloodkit wall (Blood ladder: L0 clot, L1 bloodkit, L2 systems, L3 spine, L4 products).
# bloodkit may ONLY depend on std, approved Blood registry deps, clot.lib (L0), and peer bloodkit.* packages.
# Lower layers never import higher ones: every L2, L3 and L4 repo is forbidden here.
set -eu
fail=0
if [ -d ".github/workflows" ]; then
  echo "LAYER WALL VIOLATION: .github/workflows is forbidden" >&2
  fail=1
fi
# L2 systems, L3 framework, L4 products and personal sites.
# Match any quoted string starting with the repo ("bloodui.core") or a git url path (".../bloodui.git").
# Single LC_ALL=C grep pass over all manifests with static alternation; only on a hit do we loop to name each offending repo.
alt="bloodui|bloodflows|openvein|hollyblood|freewill|bloodserver|bloodspine|spine|bloodbot|getzeny|eddy|stucky|unstucky|yaptocash|yappy|scaly|story|findy|decisions|decidy|personal-henry|personal-indy"
if LC_ALL=C grep -Eq "(\"($alt)|/($alt)(\\.git)?\")" packages/*/package.blood 2>/dev/null; then
  for forbidden in bloodui bloodflows openvein hollyblood freewill bloodserver bloodspine spine bloodbot getzeny eddy stucky unstucky yaptocash yappy scaly story findy decisions decidy personal-henry personal-indy; do
    if LC_ALL=C grep -Eq "(\"$forbidden|/$forbidden(\\.git)?\")" packages/*/package.blood 2>/dev/null; then
      echo "LAYER WALL VIOLATION: bloodkit (L1) depends on higher-layer repo $forbidden; fix it in the lower layer or move the code up" >&2
      fail=1
    fi
  done
fi
[ "$fail" -eq 0 ] || exit 1
echo "layer-wall: OK (bloodkit Layer 1 clean)"
