#!/usr/bin/env bash
# ============================================================================
#  41 · Pull a thumbnail frame at a timestamp
#  Third argument is the time in seconds (default 1.0); the frame is written as a JPG
#  at quality 2 (high).
#  usage: ./41-thumbnail-at.sh <input> [output] [seconds]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 41-thumbnail-at.sh <input> [output] [seconds]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-thumb.jpg}"
T="${3:-1.0}"
$FF $Q -ss "$T" -i "$IN" -frames:v 1 -q:v 2 "$OUT"
echo "done: $OUT (frame at ${T}s)"
