#!/bin/zsh
#
# Seed a simulator's photo library with fixtures for testing the survey.
#
#   tools/seed-simulator-photos.sh <simulator-udid> [bundle-id]
#
# Generates the photos and two short videos into .build/sample-library, adds
# them to Photos, and grants the app read/write photo access so it does not
# have to show the system prompt during a screenshot run.
#
set -euo pipefail

UDID="${1:?usage: seed-simulator-photos.sh <simulator-udid> [bundle-id]}"
BUNDLE_ID="${2:-com.yoinklabs.sweep}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/.build/sample-library"

rm -rf "$OUT"
mkdir -p "$OUT"

swift "$ROOT/tools/GenerateSampleLibrary.swift" "$OUT"

ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "testsrc2=size=720x1280:rate=30:duration=6" \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart \
  "$OUT/clip-01.mp4"

ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "smptebars=size=720x1280:rate=30:duration=4" \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart \
  "$OUT/clip-02.mp4"

xcrun simctl addmedia "$UDID" "$OUT"/*.jpg "$OUT"/*.mp4
xcrun simctl privacy "$UDID" grant photos "$BUNDLE_ID" || true

echo "Seeded $OUT into simulator $UDID"
