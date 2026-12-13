#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
frames=$(mktemp -d)
trap 'rm -rf "$frames"' EXIT
swift run Screenshots --frames "$frames"
ffmpeg -hide_banner -loglevel error -y -framerate 30 -i "$frames/%04d.png" \
    -an -c:v libx264 -crf 17 -pix_fmt yuv420p -movflags +faststart docs/driver.mp4
ffmpeg -hide_banner -loglevel error -y -framerate 10 -i "$frames/banner-%04d.png" \
    -filter_complex "split[a][b];[a]palettegen=max_colors=160[p];[b][p]paletteuse=dither=none" \
    -loop 0 docs/driver.gif
