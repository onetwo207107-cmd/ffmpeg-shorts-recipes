# ffmpeg-shorts-recipes

Eleven small, tested ffmpeg recipes for the things you redo on every short: the 9:16 crop, the
safe-zone guide that shows what the app UI will cover, the loudness pass that stops platforms
from turning your audio down, the silence jump-cut, the burned-in subtitles, and getting the
file under an upload limit without wrecking it.

No wrappers, no Python, no build step. Each recipe is one shell script you can read in under a
minute, and every one of them ends with the same sane output settings
(`libx264`, `yuv420p`, AAC 192k, `+faststart`) so the result plays everywhere.

All eleven were run against real media on **ffmpeg n9.0.2**; the output of each was checked with
`ffprobe`.

## Install

You need `ffmpeg` and `ffprobe` on your `PATH` (5.0 or newer).

```bash
# macOS
brew install ffmpeg
# Debian / Ubuntu
sudo apt install ffmpeg
# Windows (winget)
winget install Gyan.FFmpeg
```

Then take what you need:

```bash
git clone https://github.com/onetwo207107-cmd/ffmpeg-shorts-recipes.git
cd ffmpeg-shorts-recipes
chmod +x *.sh
```

Every script takes `<input>` and writes a sibling file with a suffix, so a dry run never
overwrites your source:

```bash
./01-vertical-9x16-crop.sh interview.mp4
# → interview-9x16.mp4
```

## The eleven recipes

| # | Recipe | What it saves you |
|---|--------|-------------------|
| 01 | [Vertical 9:16, crop to fill](#01--vertical-916-crop-to-fill) | Reels / Shorts / TikTok with no letterbox |
| 02 | [Vertical 9:16, blurred pad](#02--vertical-916-with-blurred-padding) | Keeps the full frame when cropping would cut hands or text |
| 18 | [Loop a clip to a length](#18--loop-a-short-clip-to-a-fixed-length) | Turns 5 seconds of b-roll into a 30-second background |
| 21 | [−14 LUFS, two passes](#21--normalise-to-14-lufs-two-passes) | The only accurate way to hit the platform loudness target |
| 25 | [Auto jump-cut silence](#25--auto-jump-cut-remove-silence-from-video) | The biggest time-saver in talking-head editing |
| 31 | [Burn an .srt into the picture](#31--burn-an-srt-into-the-picture) | Subtitles that survive every player and app |
| 41 | [Thumbnail at a timestamp](#41--pull-a-thumbnail-frame-at-a-timestamp) | A frame-accurate JPG, no screenshotting the player |
| 45 | [Compress to a CRF](#45--compress-to-a-target-quality-crf) | The everyday re-encode |
| 46 | [Hit a target file size](#46--hit-a-target-file-size-two-pass) | Under 25 MB without guessing |
| 50 | [Technical report](#50--technical-report-of-any-file-ffprobe) | One page of specs you can paste into an email |
| 54 | [9:16 safe-zone guide overlay](#54--916-safe-zone-guide-overlay-tiktok--reels--shorts) | See what the app UI will cover before you place a caption |

---

### 01 · Vertical 9:16, crop to fill

Center-crops any source to 1080×1920. Fastest route to a Reel or Short when the subject is
already in the middle of the frame.

```bash
ffmpeg -i in.mp4 \
  -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,setsar=1" \
  -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart out.mp4
```

`force_original_aspect_ratio=increase` scales until *both* edges reach the target, then `crop`
takes the middle. `setsar=1` is the part people forget — without it, a source with non-square
pixels comes out stretched on some Android players.

### 02 · Vertical 9:16 with blurred padding

Keeps the whole frame, over a blurred and darkened copy of itself. Use it when a crop would
cut off hands, a whiteboard, or a caption that is already burned in.

```bash
ffmpeg -i in.mp4 -filter_complex \
  "[0:v]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,gblur=sigma=30,eq=brightness=-0.06[bg]; \
   [0:v]scale=1080:-2:force_original_aspect_ratio=decrease[fg]; \
   [bg][fg]overlay=(W-w)/2:(H-h)/2,setsar=1[v]" \
  -map "[v]" -map 0:a? \
  -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart out.mp4
```

Two details worth keeping: `sigma=30` is heavy enough that the background never competes with
the foreground, and `-map 0:a?` keeps the audio *if there is any* instead of failing on a
silent clip.

### 18 · Loop a short clip to a fixed length

Repeats the input until it reaches the target duration (default 30 s).

```bash
ffmpeg -stream_loop -1 -i in.mp4 -t 30 \
  -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart out.mp4
```

`-stream_loop -1` before `-i` repeats the input forever; `-t` cuts it at the length you want.
Put `-t` *after* the input, or you will trim the source instead of the loop.

### 21 · Normalise to −14 LUFS, two passes

The single most common reason a short sounds quieter than everything else in the feed. One-pass
`loudnorm` guesses at the gain it needs; two-pass measures first and then applies the measured
values, which is the only way it lands on target.

```bash
# pass 1 — measure (writes JSON to stderr)
ffmpeg -i in.mp4 -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" -f null -

# pass 2 — apply the measured_* values printed by pass 1
ffmpeg -i in.mp4 -c:v copy \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=…:measured_TP=…:measured_LRA=…:measured_thresh=…:offset=…:linear=true" \
  -c:a aac -b:a 192k -ar 48000 out.mp4
```

The script parses pass 1 for you. Targets used here: **−14 LUFS integrated, −1.5 dBTP true
peak, LRA 11** (YouTube, Spotify and most short-form feeds use −14). `-c:v copy` means the
video is not re-encoded, so pass 2 only costs the audio. `linear=true` keeps the dynamics of
the original instead of compressing them, which matters for music.

Measured result on the test clip: **−13.95 LUFS** against the −14 target.

### 25 · Auto jump-cut: remove silence from video

Detects silence, keeps only the speaking spans, and joins them. This is the single biggest
time-saver in talking-head editing, and it works on the audio *and* the picture, so the cuts
stay in sync.

```bash
./25-auto-jumpcut-silence.sh talk.mp4 talk-cut.mp4 -35dB 0.35
# third argument = noise floor, fourth = shortest gap worth cutting
```

It runs `silencedetect`, turns the silences into the complementary spans, and builds one
`filter_complex` with `trim`/`atrim` + `concat` for all of them. Two knobs you will actually
touch: the noise floor (`-35dB` on a treated mic, `-25dB` on a noisy room) and the minimum gap
(0.35 s keeps natural pauses; 0.5 s is more aggressive).

On the test clip: 9 s with nine silent gaps → **5.1 s out, all nine spans kept**.

### 31 · Burn an .srt into the picture

Burns the subtitles into the pixels, so every player, app and repost shows them.

```bash
ffmpeg -i in.mp4 -vf "subtitles='subs.srt':force_style='FontName=DejaVu Sans,Fontsize=16,\
PrimaryColour=&H00FFFFFF,OutlineColour=&H90000000,BorderStyle=3,Outline=1,Shadow=0,MarginV=38',setsar=1" \
  -c:v libx264 -crf 20 -preset veryfast -pix_fmt yuv420p \
  -c:a aac -b:a 192k -movflags +faststart out.mp4
```

`MarginV=38` lifts the text above the platform's own UI strip at the bottom of a Short.
`BorderStyle=3` draws an opaque outline box, which stays legible over any background.
`FontName` must be a font the machine actually has, and the filter needs an ffmpeg built with
`--enable-libass` (the brew/apt/winget builds are).

### 41 · Pull a thumbnail frame at a timestamp

```bash
ffmpeg -ss 1.5 -i in.mp4 -frames:v 1 -q:v 2 thumb.jpg
```

`-ss` *before* `-i` seeks fast and is accurate enough on modern files; `-q:v 2` is mjpeg
quality 2 (roughly 95 %) — noticeably cleaner than the default and still a small file.

### 45 · Compress to a target quality (CRF)

The everyday re-encode. CRF is quality-based, not bitrate-based: 18 ≈ near-lossless,
23 ≈ default, 28 ≈ small.

```bash
ffmpeg -i in.mp4 -c:v libx264 -crf 23 -preset medium -pix_fmt yuv420p \
  -c:a aac -b:a 160k -movflags +faststart out.mp4
```

Rule of thumb for social video: **20 for masters, 23 for uploads, 26–28 when the file has to
be small and the content is mostly talking heads.**

### 46 · Hit a target file size (two-pass)

When a platform says "25 MB max", CRF cannot tell you whether you made it. Bitrate can.

```bash
./46-hit-target-size.sh in.mp4 out.mp4 25
```

It reads the duration with ffprobe, subtracts the audio bitrate, and runs a two-pass x264
encode at the computed video bitrate. On Windows set `NUL_DEV=NUL`. Leave headroom: ask for
24 MB when the limit is 25.

### 50 · Technical report of any file (ffprobe)

```bash
ffprobe -v error -show_entries \
format=filename,format_name,duration,size,bit_rate:\
stream=index,codec_type,codec_name,width,height,r_frame_rate,avg_frame_rate,bit_rate,pix_fmt,color_space,sample_rate,channels,channel_layout \
  -of default=noprint_wrappers=1 in.mp4
```

Codecs, size, duration, bitrates, frame rate, colour, audio layout — the page you paste into a
client email when they say "it won't open".

### 54 · 9:16 safe-zone guide overlay (TikTok / Reels / Shorts)

Before you move a caption, look at where the app's own interface actually sits. This recipe
shades the bands the platform UI covers, outlines the clear rectangle in green, and prints the
numbers for the zone you picked.

```bash
./54-vertical-safezone-guide.sh master.mp4
# → master-safezone.mp4   (zone: all — the strict common box)
./54-vertical-safezone-guide.sh master.mp4 out-tiktok.mp4 tiktok
```

| `zone` | Top | Bottom | Left | Right | Clear rectangle |
|---|---|---|---|---|---|
| `all` (default) | 288 | 672 | 120 | 300 | 660 × 960, at x 120, y 288 |
| `tiktok` | 240 | 660 | 120 | 300 | 660 × 1020 |
| `reels` | 269 | 672 | 65 | 65 | 950 × 979 |
| `shorts` | 288 | 672 | 48 | 192 | 840 × 960 |

Pixels on a 1080×1920 frame, taken from the platforms' published vertical ad templates. The
source is letterboxed to fit (never cropped), the overlay is five plain `drawbox` filters, and
nothing is burned in from a font, so it runs anywhere. The clear box is not centred — x 120–780
puts its centre at x 450, 90 px left of the frame centre, because every platform puts its
buttons on the right. That is also why recipe 31's `MarginV=38` is only a quick fix: the strict
box needs a bottom margin of 672 px, not a small lift.

This recipe is the free sample of **[The Short-Form Subtitle & Localization Kit](https://junsailab.gumroad.com/l/short-form-subtitle-kit)** ($14): the same numbers in a 24-page field guide, plus a measured organic-feed zone, labelled previews, and the rest of the subtitle pass (see below).

## Gotchas worth knowing before you file a bug

- **`-ss` before `-i` vs after.** Before is fast (keyframe seek), after is frame-accurate.
  For cutting on a word, use after.
- **`+faststart` on everything you upload.** It moves the moov atom to the front so playback
  can start before the download finishes. Free, and it fixes "processing failed" on some hosts.
- **`yuv420p` on everything you upload.** Some encoders output `yuv444p`, which Safari and most
  phone players refuse.
- **Odd dimensions break x264.** If you scale by one axis, use `-2` (not `-1`) for the other so
  ffmpeg rounds to an even number: `scale=1080:-2`.
- **Length is not duration.** A file can have stream length, container duration and a bit of
  trailing garbage that all disagree by a few frames; that is why the two-pass scripts read the
  duration the way they do.
- **`loudnorm` is per-programme.** Normalising a 5-second clip and a 5-minute clip to −14 will
  make them *measure* the same and *feel* different. Normalise the finished piece.

## License

MIT — see [LICENSE](LICENSE). Use them commercially, fork them, ship them inside your own
tooling. A link back is nice but not required.

---

## If you want the rest of them

These eleven are the recipes I reach for most — recipe 54 included, as a free sample. The full
set of FFmpeg recipes I maintain is **53** of them, with the same treatment (each tested, each
documented, with the failure modes):

- **[The FFmpeg Creator Toolkit — 53 Tested Recipes for Video, Audio & Delivery](https://junsailab.gumroad.com/l/ffmpeg-creator-toolkit)** ($15) —
  53 scripts, a 27-page PDF that explains the *why* behind each filter, a printable 2-page
  cheat sheet, and batch automation (`ftk.sh` / `ftk.py` / `ftk.bat`) for running a folder of
  files through the same chain. It covers everything here except recipe 54, plus concat and
  crossfades, speed ramps, voice cleanup, ducking, watermarks, lower thirds, GIF/WebP, scene
  and black-frame detection, crop detection, fps conform, metadata stripping and batch variants.

### Subtitles and localization

If the subtitle pass is your bottleneck, the safe-zone guide above is one recipe out of
**[The Short-Form Subtitle & Localization Kit](https://junsailab.gumroad.com/l/short-form-subtitle-kit)** ($14):

- a 24-page field guide with the 9:16 safe-zone coordinates for TikTok, Reels and Shorts (plus a
  measured organic-feed zone), reading-speed and line-length limits for English, Spanish,
  Portuguese, Japanese and Korean, cut-boundary snapping, and the ASS style line explained
  field by field;
- four tested Python tools: `srt_lint` (line length, CPS, timing, cues that straddle a cut),
  `srt_to_ass` (SRT → 1080×1920 ASS with five portrait presets), a labelled `safezone_preview`
  and `batch_burn` (one master, every language).

If you make music with AI tools as well:

- **[The Hook & Shot Starter Kit](https://junsailab.gumroad.com/l/hook-shot-starter-kit)** (free, $0) —
  a 2-page hook scorecard and a character bible template for planning a song and its promo
  shorts before you generate anything.

Issues and pull requests with corrections are welcome on this repo.
