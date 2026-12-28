#!/bin/sh
# Live Chromium integration gate for bloodkit.browser and bloodkit.crawl.
# Runs locally through local-gate.sh (BLOOD_FORCE_LOCAL=1) with verdict cache
# disabled (BLOOD_NO_VERDICT_CACHE=1) and fail-closed browser discovery
# (BLOODKIT_REQUIRE_LIVE_BROWSER=1) so offloaded skips can never land green.
set -eu

MIN_LIVE_TESTS="${BLOODKIT_MIN_LIVE_BROWSER_TESTS:-7}"

export BLOOD_FORCE_LOCAL=1
export BLOOD_NO_VERDICT_CACHE=1
export BLOODKIT_REQUIRE_LIVE_BROWSER=1

TMP_OUT="$(mktemp "${TMPDIR:-/tmp}/bloodkit-live-browser.XXXXXX")"
trap 'rm -f "$TMP_OUT"' EXIT HUP INT TERM

run_suite() {
  label="$1"
  shift
  rc=0
  blood test "$@" --show-output >"$TMP_OUT.part" 2>&1 || rc=$?
  cat "$TMP_OUT.part"
  cat "$TMP_OUT.part" >>"$TMP_OUT"
  rm -f "$TMP_OUT.part"
  if [ "$rc" -ne 0 ]; then
    echo "LIVE-BROWSER GATE FAILED: $label exited with status $rc" >&2
    return "$rc"
  fi
  return 0
}

# Run all live-Chromium tests in packages/browser and packages/crawl in a single
# local-gate.sh invocation using the standardized [live-chromium] tag.
run_suite "live-browser" \
  packages/browser packages/crawl \
  -k "[live-chromium]"

# Fail closed if any live-browser skip marker appeared in stdout/stderr.
if grep -E 'BLOODKIT_LIVE_BROWSER_SKIPPED|skipped: no local Chromium|skipped live Chromium' "$TMP_OUT" >/dev/null 2>&1; then
  echo "LIVE-BROWSER GATE FAILED: detected live-browser skip marker in test output" >&2
  grep -En 'BLOODKIT_LIVE_BROWSER_SKIPPED|skipped: no local Chromium|skipped live Chromium' "$TMP_OUT" >&2 || true
  exit 1
fi

# Sum passed= and skipped= across all blood test summary lines (handles both
# single-invocation and multi-invocation runs).
TOTAL_PASSED="$(awk '
  /^ok / {
    for (i = 1; i <= NF; i++) {
      if ($i ~ /^passed=[0-9]+$/) {
        sub(/^passed=/, "", $i)
        sum += $i + 0
      }
    }
  }
  END { print sum + 0 }
' "$TMP_OUT")"

TOTAL_SKIPPED="$(awk '
  /^ok / {
    for (i = 1; i <= NF; i++) {
      if ($i ~ /^skipped=[0-9]+$/) {
        sub(/^skipped=/, "", $i)
        sum += $i + 0
      }
    }
  }
  END { print sum + 0 }
' "$TMP_OUT")"

if [ "$TOTAL_SKIPPED" -gt 0 ]; then
  echo "LIVE-BROWSER GATE FAILED: skipped=$TOTAL_SKIPPED (must be 0)" >&2
  exit 1
fi

if [ "$TOTAL_PASSED" -lt "$MIN_LIVE_TESTS" ]; then
  echo "LIVE-BROWSER GATE FAILED: passed=$TOTAL_PASSED < min_tests=$MIN_LIVE_TESTS" >&2
  exit 1
fi

# Emit an explicit aggregate summary line so clot's parse_test_count (which takes
# the max passed=N across lines) always observes the full live-browser test count.
echo "ok passed=${TOTAL_PASSED} failed=0 skipped=0 (live-browser gate)"
