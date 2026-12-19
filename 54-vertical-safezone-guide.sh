#!/usr/bin/env bash
# ============================================================================
#  54 · 9:16 safe-zone guide overlay (TikTok / Reels / Shorts)
#  Shades the bands the app's own interface sits on, outlines the clear
#  rectangle in green, and prints the pixel numbers. Overlay only: use it to
#  see what the platform UI will cover before you place a caption.
#  usage: ./54-vertical-safezone-guide.sh <input> [output] [zone]
#         zone: all (default, strict common box) | tiktok | reels | shorts
#  requires: ffmpeg 5.0+ (tested on ffmpeg 9.0.2)
# ============================================================================
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"
Q="-hide_banner -loglevel warning -stats -y"
IN="${1:?usage: 54-vertical-safezone-guide.sh <input> [output] [all|tiktok|reels|shorts]}"
OUT="${2:-$(dirname "$IN")/$(basename "${IN%.*}")-safezone.mp4}"
ZONE="${3:-all}"

# top bottom left right, in pixels on a 1080x1920 frame
case "$ZONE" in
  all)    NUMS="288 672 120 300"; NAME="strict common box (all platforms)" ;;
  tiktok) NUMS="240 660 120 300"; NAME="TikTok in-feed" ;;
  reels)  NUMS="269 672 65 65";   NAME="Instagram Reels" ;;
  shorts) NUMS="288 672 48 192";  NAME="YouTube Shorts" ;;
  *) echo "unknown zone: $ZONE (use all, tiktok, reels or shorts)" >&2; exit 1 ;;
esac
read -r TOP BOTTOM LEFT RIGHT <<< "$NUMS"
CW=$((1080 - LEFT - RIGHT))
CH=$((1920 - TOP - BOTTOM))

# contain the source in 1080x1920 (letterbox, never crops), then draw:
#   red   = covered by the app UI (top, bottom, left rail, right action rail)
#   green = the clear rectangle that is left
# 0xD32F2F@0.38 = translucent red, 0x00E5A0@0.95 = green outline
VF="scale=1080:1920:force_original_aspect_ratio=decrease"
VF="${VF},pad=1080:1920:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1"
VF="${VF},drawbox=x=0:y=0:w=iw:h=${TOP}:color=0xD32F2F@0.38:t=fill"
VF="${VF},drawbox=x=0:y=ih-${BOTTOM}:w=iw:h=${BOTTOM}:color=0xD32F2F@0.38:t=fill"
VF="${VF},drawbox=x=0:y=0:w=${LEFT}:h=ih:color=0xD32F2F@0.38:t=fill"
VF="${VF},drawbox=x=iw-${RIGHT}:y=0:w=${RIGHT}:h=ih:color=0xD32F2F@0.38:t=fill"
VF="${VF},drawbox=x=${LEFT}:y=${TOP}:w=${CW}:h=${CH}:color=0x00E5A0@0.95:t=5"

echo "zone: ${ZONE} — ${NAME}"
echo "  covered by UI:  top ${TOP} px  bottom ${BOTTOM} px  left ${LEFT} px  right ${RIGHT} px"
echo "  clear rectangle: x ${LEFT}..$((1080 - RIGHT))  y ${TOP}..$((1920 - BOTTOM))  (${CW} x ${CH})"
echo "  box centre: x $((LEFT + CW / 2)), y $((TOP + CH / 2)) on a 1080x1920 frame"

$FF $Q -i "$IN" -map 0:v:0 -map "0:a:0?" -vf "$VF" \
  -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$OUT"
echo "done: $OUT (safe-zone guide, zone: $ZONE)"
