#!/usr/bin/env bash
# ============================================================================
#  25 · Auto jump-cut: delete silence from video and audio
#  Detects silence with silencedetect, keeps only the speaking spans, joins them,
#  and re-renders. Third argument = noise floor dB (default −35), fourth = min gap s (0.35).
#  This is the single biggest time-saver in talking-head editing.
#  usage: ./25-auto-jumpcut-silence.sh <input> [output] [noise-dB] [min-gap]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 25-auto-jumpcut-silence.sh <input> [output] [noise-dB] [min-gap]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-jumpcut.mp4}"
TH="${3:--35dB}"; GAP="${4:-0.35}"
DUR=$($FF -hide_banner -nostats -loglevel info -i "$IN" -f null - 2>&1 | sed -n 's/.*time=\([0-9:.]*\).*/\1/p' | tail -1)
read -r H M SEC <<< "$(echo "$DUR" | tr ':' ' ')"
TOTAL=$(awk -v h="${H:-0}" -v m="${M:-0}" -v s="${SEC:-0}" 'BEGIN{printf "%.3f", h*3600+m*60+s}')
LOG=$($FF -hide_banner -nostats -loglevel info -i "$IN" -af "silencedetect=noise=${TH}:d=${GAP}" -f null - 2>&1 || true)
SPANS=$(printf '%s\n' "$LOG" | awk -v dur="$TOTAL" '
  /silence_start:/ { s=$NF+0; if (s>0) printf "%.3f %.3f\n", (prev+0), s; inS=1; next }
  /silence_end:/   { for(i=1;i<=NF;i++) if($i=="silence_end:"){ e=$(i+1)+0; prev=e; inS=0 } }
  /silence_start:/ { }
  END { if (prev < dur) printf "%.3f %.3f\n", (prev+0), dur }')
SPANS=$(printf '%s\n' "$SPANS" | awk '$2-$1 > 0.15')
N=$(printf '%s\n' "$SPANS" | grep -c . || true)
if [ "${N:-0}" -eq 0 ]; then echo "no usable spans (try a different threshold)"; exit 1; fi
FC=""; PADS=""; i=0
while read -r a b; do
  [ -z "$a" ] && continue
  FC+="[0:v]trim=start=${a}:end=${b},setpts=PTS-STARTPTS[v${i}];"
  FC+="[0:a]atrim=start=${a}:end=${b},asetpts=PTS-STARTPTS[a${i}];"
  PADS+="[v${i}][a${i}]"; i=$((i+1))
done <<< "$SPANS"
FC+="${PADS}concat=n=${i}:v=1:a=1[v][a]"
$FF $Q -i "$IN" -filter_complex "$FC" -map "[v]" -map "[a]" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT (${i} spans kept, was ${TOTAL}s)"
