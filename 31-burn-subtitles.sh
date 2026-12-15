#!/usr/bin/env bash
# ============================================================================
#  31 · Burn an .srt into the picture
#  Third argument is the subtitle file. Burns it into the pixels so every player shows it,
#  with a legible outline and a bottom margin safe for platform UI.
#  usage: ./31-burn-subtitles.sh <input> [output] <subs.srt>
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 31-burn-subtitles.sh <input> [output] <subs.srt>}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-subbed.mp4}"
SRT="${3:-${FTK_SRT:-}}"
[ -f "$SRT" ] || { echo "need a subtitle file: $0 in.mp4 out.mp4 subs.srt" >&2; exit 1; }
STYLE="FontName=DejaVu Sans,Fontsize=16,PrimaryColour=&H00FFFFFF,OutlineColour=&H90000000,BorderStyle=3,Outline=1,Shadow=0,MarginV=38"
$FF $Q -i "$IN" -vf "subtitles='${SRT}':force_style='${STYLE}',setsar=1" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT (subtitles burned)"
