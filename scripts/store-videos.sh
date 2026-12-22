#!/bin/zsh
# Films the iPhone, iPhone Duo and iPad App Store videos (app previews) in dist/app-store-videos.
# Usage: scripts/store-videos.sh [iphone|duo|ipad]...   (default: all). Needs ffmpeg.
#
# Apple's rules: 15 to 30 seconds, 30 frames a second, H.264 with stereo sound, and set sizes.
set -euo pipefail

repo_dir=${0:A:h:h}
output="$repo_dir/dist/app-store-videos"
work="$output/raw"
recorder=""
trap '[[ -z "$recorder" ]] || kill -INT "$recorder" 2>/dev/null || true' EXIT
mkdir -p "$work"
wanted=("$@")
font="/System/Library/Fonts/SFNS.ttf"

for device in "iphone:iPhone 18 Pro Max:886:1920" "duo:iPhone Duo:886:1920" "ipad:iPad Pro 13-inch (M5):1200:1600"; do
  IFS=: read -r prefix name width height <<< "$device"
  (( ! ${#wanted} || ${wanted[(Ie)$prefix]} )) || continue
  id=$(xcrun simctl list devices available -j | /usr/bin/python3 -c '
import json, sys
print(next(d["udid"] for group in json.load(sys.stdin)["devices"].values() for d in group if d["name"] == sys.argv[1]))' "$name")
  print "Filming on $name..."
  xcrun simctl bootstatus "$id" -b >/dev/null
  xcrun simctl status_bar "$id" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4

  xcodebuild build-for-testing -quiet -project "$repo_dir/src/ios/TeleCue.xcodeproj" -scheme TeleCue \
    -destination "id=$id" CODE_SIGNING_ALLOWED=NO
  # Start from the default text size.
  xcrun simctl uninstall "$id" com.repasscloud.TeleCue
  : > "$work/$prefix.log"
  # iPhone Duo has two screens, so name the one to film.
  display=()
  [[ "$prefix" == duo ]] && display=(--display=primary)
  xcrun simctl io "$id" recordVideo --codec=h264 --force "${display[@]}" "$work/$prefix.mov" 2> "$work/$prefix.log" &
  recorder=$!
  for _ in {1..100}; do grep -q "Recording started" "$work/$prefix.log" && break; sleep 0.1; done
  grep -q "Recording started" "$work/$prefix.log" || { cat "$work/$prefix.log" >&2; exit 1; }
  began=$(/usr/bin/python3 -c 'import time; print(time.time())')

  TEST_RUNNER_TELECUE_PREVIEW_MARKS="$work/$prefix.marks" \
    xcodebuild test-without-building -quiet -project "$repo_dir/src/ios/TeleCue.xcodeproj" -scheme TeleCue \
    -destination "id=$id" -only-testing:TeleCueUITests/StoreScreenshotTests/testRunThroughForStoreVideo CODE_SIGNING_ALLOWED=NO
  kill -INT "$recorder"
  wait "$recorder" || true
  recorder=""
  xcrun simctl status_bar "$id" clear

  typeset -A at
  while read -r mark time; do at[$mark]=$(( time - began )); done < "$work/$prefix.marks"
  # The film can start a little after simctl says so. Find when the dark prompter covers the white editor, which is about
  # 2.3 seconds after the "write" mark, and line everything up with that.
  opened=$(ffmpeg -hide_banner -i "$work/$prefix.mov" -vf "scale=300:-2,blackdetect=d=3:pic_th=0.7:pix_th=0.45" -an -f null - 2>&1 \
    | sed -n 's/.*black_start:\([0-9.]*\).*/\1/p' | tail -1)
  start=$(( opened - 2.3 ))
  (( start >= 0 )) || { print -u2 "The film started too late; try again"; exit 1; }
  length=$(( at[end] - at[write] ))
  (( length <= 29.5 )) || length=29.5
  read_at=2.3
  adjust_at=$(( at[adjust] - at[write] ))

  if [[ "$prefix" == duo ]]; then
    # The Duo's screen is wider than Apple's video size, so centre it and use the space above for captions.
    caption() {
      print -n ",drawtext=fontfile=${font}:text='$1':fontsize=56:fontcolor=white:x=(w-text_w)/2:y=190:enable='between(t,$2,$3)'"
    }
    picture="scale=${width}:-2,pad=${width}:${height}:0:400:color=0x0b1220"
    picture+="$(caption 'Write or paste your script' 0 $read_at)"
    picture+="$(caption 'Read at your own pace' $read_at $adjust_at)"
    picture+="$(caption 'Make the text yours' $adjust_at 99)"
  else
    picture="scale=${width}:${height}:force_original_aspect_ratio=increase,crop=${width}:${height}"
  fi

  # The film has no frames while nothing moves on screen, so fill those in before cutting.
  picture="fps=30:start_time=0,trim=start=$start,setpts=PTS-STARTPTS,$picture"
  ffmpeg -y -loglevel error -i "$work/$prefix.mov" -f lavfi -i anullsrc=r=48000:cl=stereo \
    -t "$length" -vf "$picture,setsar=1,format=yuv420p" \
    -c:v libx264 -profile:v high -level 4.0 -b:v 11M -maxrate 12M -bufsize 24M \
    -c:a aac -b:a 256k -movflags +faststart "$output/$prefix.mp4"
done

print "Videos are in $output"
