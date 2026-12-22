#!/bin/zsh
# Makes the iPhone, iPhone Duo and iPad App Store pictures in docs/app-store/screenshots.
# Usage: scripts/store-screenshots.sh [iphone-medium|iphone|duo|ipad]...   (default: all)
set -euo pipefail

repo_dir=${0:A:h:h}
output="$repo_dir/docs/app-store/screenshots"
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
mkdir -p "$output"
wanted=("$@")

for device in "iphone-medium:iPhone 17" "iphone:iPhone 18 Pro Max" "duo:iPhone Duo" "ipad:iPad Pro 13-inch (M5)"; do
  prefix=${device%%:*}
  (( ! ${#wanted} || ${wanted[(Ie)$prefix]} )) || continue
  name=${device#*:}
  id=$(xcrun simctl list devices available -j | plutil -convert json -o - - | /usr/bin/python3 -c '
import json, sys
print(next(d["udid"] for group in json.load(sys.stdin)["devices"].values() for d in group if d["name"] == sys.argv[1]))' "$name")
  print "Using $name..."
  xcrun simctl bootstatus "$id" -b >/dev/null
  xcrun simctl status_bar "$id" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
  TEST_RUNNER_TELECUE_SCREENSHOTS=1 xcodebuild test -quiet \
    -project "$repo_dir/src/ios/TeleCue.xcodeproj" -scheme TeleCue \
    -destination "id=$id" -only-testing:TeleCueUITests/StoreScreenshotTests/testTakeStoreScreenshots \
    -resultBundlePath "$work/$prefix.xcresult" CODE_SIGNING_ALLOWED=NO
  xcrun simctl status_bar "$id" clear
  xcrun xcresulttool export attachments --path "$work/$prefix.xcresult" --output-path "$work/$prefix" >/dev/null
  /usr/bin/python3 - "$work/$prefix" "$output/$prefix" <<'PY'
import json, shutil, sys
source, target = sys.argv[1:]
for test in json.load(open(f"{source}/manifest.json")):
    for item in test["attachments"]:
        name = item["suggestedHumanReadableName"]
        if name[0].isdigit() and item["exportedFileName"].endswith(".png"):
            shutil.copy(f"{source}/{item['exportedFileName']}", f"{target}-{name.split('_')[0]}.png")
PY
done

print "Pictures are in $output"
