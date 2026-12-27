#!/bin/sh
# Turn any downloaded sound into one the Playdate likes.
#   sh tools/add-sound.sh ~/Downloads/crash.mp3 trip
# makes source/sounds/trip.wav: mono, 44.1 kHz, compressed (IMA ADPCM),
# with any silence at the start trimmed off so it plays right on time.
if [ $# -ne 2 ]; then
    echo "Usage: sh tools/add-sound.sh <downloaded file> <new name>"
    exit 1
fi
[ -f "$1" ] || { echo "Can't find $1"; exit 1; }
name="${2%.wav}"
dir="$(cd "$(dirname "$0")/.." && pwd)/source/sounds"
mkdir -p "$dir"
out="$dir/$name.wav"
if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -y -loglevel error -i "$1" -vn -map_metadata -1 -ac 1 -ar 44100 \
        -af silenceremove=start_periods=1:start_threshold=-50dB \
        -c:a adpcm_ima_wav "$out" || exit 1
elif command -v afconvert >/dev/null 2>&1; then
    # Built into macOS. No trimming or compression, but it works for short sounds.
    afconvert -f WAVE -d LEI16@22050 -c 1 "$1" "$out" || exit 1
    echo "(ffmpeg not found, so the start wasn't trimmed. To get it: brew install ffmpeg)"
else
    echo "Install ffmpeg first: brew install ffmpeg"
    exit 1
fi
echo "Made $out"
echo "Now add  file = \"$name\"  to a line in source/sfx.lua and rebuild."
