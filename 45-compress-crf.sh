#!/usr/bin/env bash
# ============================================================================
#  45 · Compress to a target quality (CRF)
#  Third argument is CRF: 18 near-lossless, 23 default, 28 small. Fourth is the preset.
#  Lower CRF = bigger file. This is the everyday re-encode command.
#  usage: ./45-compress-crf.sh <input> [output] [crf] [preset]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 45-compress-crf.sh <input> [output] [crf] [preset]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-crf.mp4}"
CRF="${3:-23}"; PRESET="${4:-medium}"
$FF $Q -i "$IN" \
  -c:v libx264 -crf "$CRF" -preset "$PRESET" -pix_fmt yuv420p \
  -c:a aac -b:a 160k -movflags +faststart "$OUT"
echo "done: $OUT (crf ${CRF}, ${PRESET})"
