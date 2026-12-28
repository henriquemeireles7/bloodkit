#!/bin/sh
# Enforce Layer 2 bloodkit wall:
# bloodkit may ONLY depend on std, approved Blood registry deps, clot.lib, and peer bloodkit.* packages.
# NEVER bloodspine, getzeny.*, or any application repo.
set -eu
fail=0
if [ -d ".github/workflows" ]; then
  echo "LAYER WALL VIOLATION: .github/workflows is forbidden" >&2
  fail=1
fi
for forbidden in bloodspine getzeny eddy stucky yaptocash scaly decisions bloodbot freewill; do
  if grep -REn "\"$forbidden" packages/*/package.blood >/dev/null 2>&1; then
    echo "LAYER WALL VIOLATION: bloodkit depends on forbidden upward package $forbidden" >&2
    fail=1
  fi
done
[ "$fail" -eq 0 ] || exit 1
echo "layer-wall: OK (bloodkit Layer 2 clean)"
