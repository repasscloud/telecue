#!/bin/zsh
# Archives both apps for the App Stores. Nothing is uploaded: use Xcode's Organizer
# (Window > Organizer) to validate the archives and send them to App Store Connect.
#
#   scripts/archive-app-store.sh                          use the provisioning profiles on this Mac
#   scripts/archive-app-store.sh --create-profiles        let Xcode register IDs and create profiles
set -euo pipefail

repo_dir=${0:A:h:h}
build_options=()
case "${1:-}" in
  "") ;;
  --create-profiles) build_options+=(-allowProvisioningUpdates) ;;
  *) sed -n '2,6p' "$0" >&2; exit 64 ;;
esac

archives="$HOME/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)"
stamp=$(date +%H.%M.%S)

for app in "TeleCue:iOS" "TeleCueMac:macOS"; do
  scheme=${app%%:*}
  platform=${app#*:}
  print "Archiving $platform..."
  xcodebuild archive -quiet \
    -project "$repo_dir/src/ios/TeleCue.xcodeproj" \
    -scheme "$scheme" \
    -destination "generic/platform=$platform" \
    -archivePath "$archives/TeleCue $platform $stamp.xcarchive" \
    "${build_options[@]}"
done

print "Done. Open Xcode's Organizer to validate and upload."
