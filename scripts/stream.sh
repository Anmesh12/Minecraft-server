#!/usr/bin/env bash
set -Eeuo pipefail

: "${VIDEO_URL:?Add the VIDEO_URL GitHub secret}"
: "${YOUTUBE_RTMP_URL:?Add the YOUTUBE_RTMP_URL GitHub secret}"
: "${YOUTUBE_STREAM_KEY:?Add the YOUTUBE_STREAM_KEY GitHub secret}"

VIDEO_FILE="$RUNNER_TEMP/vertical-video.mp4"

echo "Downloading video..."
curl --fail --location --silent --show-error \
  "$VIDEO_URL" --output "$VIDEO_FILE"

if [[ ! -s "$VIDEO_FILE" ]]; then
  echo "Video download failed or returned an empty file."
  exit 1
fi

echo "Starting vertical livestream..."

RTMP_BASE="${YOUTUBE_RTMP_URL%/}"
STREAM_URL="${RTMP_BASE}/${YOUTUBE_STREAM_KEY}"

ffmpeg \
  -hide_banner \
  -loglevel warning \
  -stream_loop -1 \
  -re \
  -i "$VIDEO_FILE" \
  -map 0:v:0 \
  -map '0:a:0?' \
  -vf "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2,setsar=1,fps=30,format=yuv420p" \
  -c:v libx264 \
  -preset veryfast \
  -tune zerolatency \
  -b:v 4500k \
  -maxrate 4500k \
  -bufsize 9000k \
  -g 60 \
  -c:a aac \
  -b:a 128k \
  -ar 44100 \
  -f flv \
  "$STREAM_URL"
