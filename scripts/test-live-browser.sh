#!/bin/sh
# Live Chromium integration gate for bloodkit.browser and bloodkit.crawl.
# Compiles packages/crawl-cli remotely via blood-route
# (never blocking on local-gate.sh's single host-wide Blood compiler lock),
# then executes the native binary locally (`live-browser-gate`) against
# Playwright/system Chromium with BLOODKIT_REQUIRE_LIVE_BROWSER=1 (fail-closed
# on missing Chromium, any skip marker, skipped>0, failed>0, or passed<MIN_LIVE_TESTS).
set -eu

MIN_LIVE_TESTS="${BLOODKIT_MIN_LIVE_BROWSER_TESTS:-7}"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/bloodkit-live-browser.XXXXXX")"
TMP_OUT="$TMP_DIR/out.log"
GATE_BIN="$TMP_DIR/live-browser-gate"
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

# Build via fleet balancer (Cloud VPS) instead of queueing behind local-gate.sh.
rc=0
env -u BLOOD_FORCE_LOCAL -u BLOOD_LOCAL \
  blood build packages/crawl-cli -o "$GATE_BIN" >"$TMP_OUT.build" 2>&1 || rc=$?
cat "$TMP_OUT.build"
if [ "$rc" -ne 0 ] || [ ! -x "$GATE_BIN" ]; then
  echo "LIVE-BROWSER GATE FAILED: build exited with status $rc" >&2
  exit 1
fi

# Execute all 4 isolated live-Chromium lanes concurrently against local Chromium
# with fail-closed browser discovery (BLOODKIT_REQUIRE_LIVE_BROWSER=1).
BLOODKIT_REQUIRE_LIVE_BROWSER=1 "$GATE_BIN" live-browser-gate cdp >"$TMP_DIR/lane-1.out" 2>&1 &
PID_1=$!
BLOODKIT_REQUIRE_LIVE_BROWSER=1 "$GATE_BIN" live-browser-gate pool >"$TMP_DIR/lane-2.out" 2>&1 &
PID_2=$!
BLOODKIT_REQUIRE_LIVE_BROWSER=1 "$GATE_BIN" live-browser-gate fence >"$TMP_DIR/lane-3.out" 2>&1 &
PID_3=$!
BLOODKIT_REQUIRE_LIVE_BROWSER=1 "$GATE_BIN" live-browser-gate crawl >"$TMP_DIR/lane-4.out" 2>&1 &
PID_4=$!

RC_1=0; wait "$PID_1" || RC_1=$?
RC_2=0; wait "$PID_2" || RC_2=$?
RC_3=0; wait "$PID_3" || RC_3=$?
RC_4=0; wait "$PID_4" || RC_4=$?

cat "$TMP_DIR/lane-1.out" "$TMP_DIR/lane-2.out" "$TMP_DIR/lane-3.out" "$TMP_DIR/lane-4.out" >"$TMP_OUT"
cat "$TMP_OUT"

if [ "$RC_1" -ne 0 ] || [ "$RC_2" -ne 0 ] || [ "$RC_3" -ne 0 ] || [ "$RC_4" -ne 0 ]; then
  echo "LIVE-BROWSER GATE FAILED: lane exits cdp=$RC_1 pool=$RC_2 fence=$RC_3 crawl=$RC_4" >&2
  exit 1
fi

# Fail closed if any live-browser skip marker appeared in stdout/stderr.
if grep -E 'BLOODKIT_LIVE_BROWSER_SKIPPED|skipped: no local Chromium|skipped live Chromium' "$TMP_OUT" >/dev/null 2>&1; then
  echo "LIVE-BROWSER GATE FAILED: detected live-browser skip marker in test output" >&2
  grep -En 'BLOODKIT_LIVE_BROWSER_SKIPPED|skipped: no local Chromium|skipped live Chromium' "$TMP_OUT" >&2 || true
  exit 1
fi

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

TOTAL_FAILED="$(awk '
  /^ok / {
    for (i = 1; i <= NF; i++) {
      if ($i ~ /^failed=[0-9]+$/) {
        sub(/^failed=/, "", $i)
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

if [ "$TOTAL_FAILED" -gt 0 ]; then
  echo "LIVE-BROWSER GATE FAILED: failed=$TOTAL_FAILED (must be 0)" >&2
  exit 1
fi

if [ "$TOTAL_SKIPPED" -gt 0 ]; then
  echo "LIVE-BROWSER GATE FAILED: skipped=$TOTAL_SKIPPED (must be 0)" >&2
  exit 1
fi

if [ "$TOTAL_PASSED" -lt "$MIN_LIVE_TESTS" ]; then
  echo "LIVE-BROWSER GATE FAILED: passed=$TOTAL_PASSED < min_tests=$MIN_LIVE_TESTS" >&2
  exit 1
fi

# Emit an explicit aggregate summary line for clot's parse_test_count.
echo "ok passed=${TOTAL_PASSED} failed=0 skipped=0 (live-browser gate)"
