#!/bin/sh
#
# Render the aex-gl kitchen sink scene to a PPM file and, if ImageMagick is
# available, convert it to PNG.
#
# Usage:
#   bench/run-kitchensink.sh
#   bench/run-kitchensink.sh /tmp/kitchensink.ppm
#
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$ROOT/test/50-render"
NAME="aex-kitchensink"
ENVFILE="$TEST_DIR/$NAME.environment"
OUTPUT="$1"

if [ -z "$OUTPUT" ]; then
   OUTPUT="$ROOT/kitchensink.ppm"
else
   case "$OUTPUT" in
      /*) ;;
      *) OUTPUT="$ROOT/$OUTPUT" ;;
   esac
fi

cleanup()
{
   rm -f "$ENVFILE"
}

trap cleanup EXIT HUP INT TERM

cat > "$ENVFILE" <<ENV
export UIOS_KITCHENSINK_PPM="$OUTPUT"
ENV

cd "$ROOT"
mulle-sde test run "test/50-render/$NAME.m"

if [ -f "$OUTPUT" ]; then
   echo "wrote $OUTPUT"
   PNG="${OUTPUT%.ppm}.png"
   if command -v magick >/dev/null 2>&1; then
      magick "$OUTPUT" "$PNG"
      echo "wrote $PNG"
   elif command -v convert >/dev/null 2>&1; then
      convert "$OUTPUT" "$PNG"
      echo "wrote $PNG"
   fi
fi
