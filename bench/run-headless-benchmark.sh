#!/bin/sh
#
# Run the headless MulleCG benchmark through the isolated test project.
# The benchmark source lives in test/50-render/benchmark-headless.m and is
# skipped by normal test runs.
#
# Usage:
#   bench/run-headless-benchmark.sh
#   UIOS_BENCH_SHAPES=240 UIOS_BENCH_FRAMES=120 UIOS_BENCH_WARMUP=20 \
#     UIOS_BENCH_BACKGROUND=0 bench/run-headless-benchmark.sh
#
# UIOS_BENCH_BACKGROUND=1 draws an explicit full-screen solid fill through
# the normal drawing path. 0 relies on the window framebuffer glClear.
# Set UIOS_BENCH_RELEASE=1 to build/run the Release configuration.
#
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$ROOT/test/50-render"
NAME="benchmark-headless"
SKIP="$TEST_DIR/$NAME.skip"
SAVED="$SKIP.run"
ENVFILE="$TEST_DIR/$NAME.environment"

cleanup()
{
   rm -f "$ENVFILE"
   if [ -e "$SAVED" ]; then
      mv "$SAVED" "$SKIP"
   fi
}

trap cleanup EXIT HUP INT TERM

if [ -e "$SKIP" ]; then
   mv "$SKIP" "$SAVED"
fi

cat > "$ENVFILE" <<ENV
export UIOS_BENCH_SHAPES="${UIOS_BENCH_SHAPES:-64}"
export UIOS_BENCH_FRAMES="${UIOS_BENCH_FRAMES:-120}"
export UIOS_BENCH_WARMUP="${UIOS_BENCH_WARMUP:-20}"
export UIOS_BENCH_BACKGROUND="${UIOS_BENCH_BACKGROUND:-0}"
ENV

cd "$ROOT"

if [ "${UIOS_BENCH_RELEASE:-0}" = "1" ]; then
   mulle-sde test --release run --keep-exe "test/50-render/$NAME.m"
else
   mulle-sde test run --keep-exe "test/50-render/$NAME.m"
fi

cat "$TEST_DIR/$NAME.tmp.stdout"
