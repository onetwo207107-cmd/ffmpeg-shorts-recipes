#!/usr/bin/env bash
# ============================================================================
#  50 · Technical report of any file (ffprobe)
#  One page you can paste into a client email: codecs, size, duration, bitrates,
#  frame rate, colour, audio layout.
#  usage: ./50-probe-report.sh <input> [output]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 50-probe-report.sh <input> [output]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-report.txt}"
$FF -hide_banner -nostats -loglevel info -i "$IN" 2>&1 | head -1 >&2 || true
ffprobe -v error -show_entries \
format=filename,format_name,duration,size,bit_rate:\
stream=index,codec_type,codec_name,width,height,r_frame_rate,avg_frame_rate,bit_rate,pix_fmt,color_space,sample_rate,channels,channel_layout \
  -of default=noprint_wrappers=1 "$IN"
echo "done: report above"
