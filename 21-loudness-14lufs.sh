#!/usr/bin/env bash
# ============================================================================
#  21 · Normalise to −14 LUFS, two passes (the platform standard)
#  Measures first, then applies the measured values — the only way loudnorm is accurate.
#  Targets −14 LUFS integrated, −1.5 dBTP true peak, LRA 11.
#  usage: ./21-loudness-14lufs.sh <input> [output]
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 21-loudness-14lufs.sh <input> [output]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-lufs.mp4}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
$FF -hide_banner -nostats -loglevel info -i "$IN" -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" \
    -f null - 2>"$TMP/scan.txt" || true
J="$(tail -n 40 "$TMP/scan.txt")"
get() { printf '%s' "$J" | sed -n "s/.*\"$1\" : \"\([-0-9.]*\)\".*/\1/p" | head -1; }
I_I=$(get input_i); I_TP=$(get input_tp); I_LRA=$(get input_lra); I_TH=$(get input_thresh)
OFF=$(get target_offset)
if [ -z "$I_I" ]; then echo "measure pass failed; run with -v info to see why" >&2; exit 1; fi
echo "measured: I=${I_I} LUFS  TP=${I_TP} dBTP  LRA=${I_LRA}  thresh=${I_TH}"
$FF $Q -i "$IN" -c:v copy -af \
  "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=${I_I}:measured_TP=${I_TP}:measured_LRA=${I_LRA}:measured_thresh=${I_TH}:offset=${OFF:-0}:linear=true" \
  -c:a aac -b:a 192k -ar 48000 "$OUT"
echo "done: $OUT (−14 LUFS)"
