#!/bin/zsh
# Turns the pages in docs/app-store/artwork into the App Store header and search result pictures. Needs Google Chrome.
set -euo pipefail

artwork="${0:A:h:h}/docs/app-store/artwork"
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
profile=$(mktemp -d)
trap 'rm -rf "${profile:?}"' EXIT

for picture in "header:1920,823" "search:1920,1280"; do
  name=${picture%%:*}
  "$chrome" --headless=new --user-data-dir="$profile" --hide-scrollbars --allow-file-access-from-files \
    --force-device-scale-factor=2 --window-size="${picture#*:}" --screenshot="$artwork/$name.png" "file://$artwork/$name.html" 2>/dev/null
  # Apple refuses pictures with transparency, so save without an alpha channel.
  ffmpeg -y -loglevel error -i "$artwork/$name.png" -pix_fmt rgb24 "$profile/$name.png"
  mv "$profile/$name.png" "$artwork/$name.png"
done
