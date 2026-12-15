#!/usr/bin/env bash
# ============================================================================
#  18 · Loop a short clip out to a fixed length
#  Repeats the input until the target duration is reached (default 30s).
#  Handy for turning a 5-second b-roll loop into a full-length background.
#  usage: ./18-loop-to-duration.sh <input> [output] [seconds]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 18-loop-to-duration.sh <input> [output] [seconds]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-loop.mp4}"
DUR="${3:-30}"
$FF $Q -stream_loop -1 -i "$IN" -t "$DUR" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT (${DUR}s loop)"
