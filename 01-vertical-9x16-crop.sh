#!/usr/bin/env bash
# ============================================================================
#  01 · Vertical 9:16 from any source (crop to fill)
#  Center-crops to 1080x1920 for Reels / Shorts / TikTok with no letterbox.
#  usage: ./01-vertical-9x16-crop.sh <input> [output]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 01-vertical-9x16-crop.sh <input> [output]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-9x16.mp4}"
$FF $Q -i "$IN" \
  -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,setsar=1" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT"
