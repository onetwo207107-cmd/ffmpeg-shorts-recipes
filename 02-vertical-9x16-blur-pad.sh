#!/usr/bin/env bash
# ============================================================================
#  02 · Vertical 9:16 with blurred background
#  Keeps the whole frame visible over a blurred, darkened copy of itself.
#  Use this when cropping would cut off hands, text or a subject.
#  usage: ./02-vertical-9x16-blur-pad.sh <input> [output]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 02-vertical-9x16-blur-pad.sh <input> [output]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-9x16blur.mp4}"
$FF $Q -i "$IN" -filter_complex \
  "[0:v]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,gblur=sigma=30,eq=brightness=-0.06[bg];\
   [0:v]scale=1080:-2:force_original_aspect_ratio=decrease[fg];\
   [bg][fg]overlay=(W-w)/2:(H-h)/2,setsar=1[v]" \
  -map "[v]" -map 0:a? \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT"
