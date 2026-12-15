#!/usr/bin/env bash
# ============================================================================
#  46 · Hit a target file size (two-pass)
#  Third argument is the target size in MB. Computes the video bitrate, runs a
#  measurement pass, then the final pass. Windows: set NUL_DEV=NUL.
#  usage: ./46-hit-target-size.sh <input> [output] [MB]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 46-hit-target-size.sh <input> [output] [MB]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-sized.mp4}"
MB="${3:-25}"
DUR=$($FF -hide_banner -nostats -loglevel info -i "$IN" -f null - 2>&1 | sed -n 's/.*time=\([0-9:.]*\).*/\1/p' | tail -1)
read -r H M SEC <<< "$(echo "$DUR" | tr ':' ' ')"
TOTAL=$(awk -v h="${H:-0}" -v m="${M:-0}" -v s="${SEC:-0}" 'BEGIN{printf "%.3f", h*3600+m*60+s}')
ABR=128
VBR=$(awk -v mb="$MB" -v t="$TOTAL" -v abr="$ABR" 'BEGIN{printf "%d", (mb*8*1024/t) - abr}')
NULL="${NUL_DEV:-/dev/null}"
echo "duration ${TOTAL}s → video bitrate ${VBR}k, audio ${ABR}k"
$FF $Q -i "$IN" -c:v libx264 -b:v "${VBR}k" -preset medium -pass 1 -passlogfile "${OUT%.*}.pass" \
  -an -pix_fmt yuv420p -f mp4 "$NULL"
$FF $Q -i "$IN" -c:v libx264 -b:v "${VBR}k" -preset medium -pass 2 -passlogfile "${OUT%.*}.pass" \
  -c:a aac -b:a "${ABR}k" -pix_fmt yuv420p -movflags +faststart "$OUT"
rm -f "${OUT%.*}.pass"*
echo "done: $OUT (target ${MB} MB)"
