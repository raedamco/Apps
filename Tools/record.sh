#!/bin/sh
# Capture the app on a booted simulator with a fresh driver session.
set -eu
cd "$(dirname "$0")/.."
if [ "$#" -ne 1 ]; then
    echo "Run Tools/record.sh <simulator-UDID> with Raedam installed." >&2
    exit 2
fi
udid=$1
RECORD_RAW=${RECORD_RAW:-}
for tool in xcrun axe ffmpeg; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
captures=$(mktemp -d)
recorder=
cleanup() {
    if [ -n "$recorder" ]; then
        kill -INT "$recorder" 2>/dev/null || true
        wait "$recorder" || true
    fi
    rm -rf "$captures"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

# simctl restricts recording to a simulator. Never install or erase an app here.
xcrun simctl launch "$udid" com.waked.Raedam
sleep 2
check_screen() {
    if ! axe describe-ui --udid "$udid" | grep -Fq "$1"; then
        echo "Expected the Raedam screen containing '$1'." >&2
        exit 1
    fi
}
check_screen 'garage.riverplace'
check_screen 'CHEMISTRY FINAL'
if axe describe-ui --udid "$udid" | grep -Fq '$'; then
    echo "Unexpected price on the garage finder." >&2
    exit 1
fi
xcrun simctl io "$udid" screenshot "$captures/find.png"
xcrun simctl io "$udid" recordVideo --codec=h264 "$captures/driver.mov" 2>"$captures/recorder.log" &
recorder=$!
attempts=0
until grep -q 'Recording started' "$captures/recorder.log"; do
    if ! kill -0 "$recorder" 2>/dev/null || [ "$attempts" -ge 200 ]; then
        cat "$captures/recorder.log" >&2
        exit 1
    fi
    sleep 0.1
    attempts=$((attempts + 1))
done

# Target controls by their accessibility identifiers. Keep each screen
# readable at normal speed and leave the initial screen ready for another take.
axe batch --udid "$udid" --ax-cache perStep --wait-timeout 3 \
    --step "sleep 3.65" \
    --step "tap --id garage.riverplace --hold 0.16" \
    --step "sleep 2.8"
xcrun simctl io "$udid" screenshot "$captures/levels.png"
axe batch --udid "$udid" --ax-cache perStep --wait-timeout 3 \
    --step "tap --id level.2 --hold 0.16" \
    --step "sleep 3.6"
check_screen 'Start parking'
xcrun simctl io "$udid" screenshot "$captures/arrival.png"
axe batch --udid "$udid" --ax-cache perStep --wait-timeout 3 \
    --step "sleep 0.3" \
    --step "tap --id visit.advance --hold 0.16" \
    --step "sleep 1.0" \
    --step "tap --id visit.skip --hold 0.16" \
    --step "sleep 1.0" \
    --step "tap --id visit.skip --hold 0.16" \
    --step "sleep 1.3" \
    --step "tap --id visit.skip --hold 0.16" \
    --step "sleep 1.3" \
    --step "tap --id visit.advance --hold 0.16" \
    --step "sleep 1.25"
check_screen 'Park again'
xcrun simctl io "$udid" screenshot "$captures/receipt.png"
axe tap --udid "$udid" --id visit.advance --pre-delay 0.7 --hold 0.16
sleep 0.4
kill -INT "$recorder"
wait "$recorder"
recorder=
if [ -n "$RECORD_RAW" ]; then
    cp "$captures/driver.mov" "$RECORD_RAW"
fi
check_screen 'garage.riverplace'

# Capture a separate meter still to avoid interrupting the recorded taps.
axe batch --udid "$udid" --ax-cache perStep --wait-timeout 3 \
    --step "tap --id garage.riverplace" --step "sleep 0.6" \
    --step "tap --id level.2" --step "sleep 0.6" \
    --step "tap --id visit.advance" --step "sleep 0.8" \
    --step "tap --id visit.skip" --step "sleep 0.6" \
    --step "tap --id visit.skip" --step "sleep 1"
xcrun simctl io "$udid" screenshot "$captures/parked.png"
axe batch --udid "$udid" --ax-cache perStep --wait-timeout 3 \
    --step "tap --id visit.advance" --step "sleep 0.8" \
    --step "tap --id visit.advance"

# Keep the original H.264 frames and timestamps. The GIF is a downscaled copy.
ffmpeg -hide_banner -loglevel error -i "$captures/driver.mov" -map 0:v:0 \
    -c:v copy -movflags +faststart "$captures/driver.mp4"
ffmpeg -hide_banner -loglevel error -i "$captures/driver.mp4" -filter_complex_threads 2 \
    -filter_complex "fps=12,scale=402:-2:flags=lanczos,split[a][b];[a]palettegen=max_colors=192[p];[b][p]paletteuse=dither=none" \
    -loop 0 "$captures/driver.gif"
mkdir -p docs
cp "$captures/"*.png "$captures/driver.mp4" "$captures/driver.gif" docs/
