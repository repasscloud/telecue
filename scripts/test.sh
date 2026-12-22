#!/bin/zsh
# Runs every test on this Mac: the shared and Mac tests, then the iOS app's tests.
# Usage: scripts/test.sh [simulator name]...   (default: iPhone 17)
set -euo pipefail

repo_dir=${0:A:h:h}
simulators=("$@")
(( ${#simulators} )) || simulators=("iPhone 17")

swift test --package-path "$repo_dir/src/macos"

for simulator in "${simulators[@]}"; do
  print "Testing on $simulator..."
  xcodebuild test -quiet \
    -project "$repo_dir/src/ios/TeleCue.xcodeproj" \
    -scheme TeleCue \
    -destination "platform=iOS Simulator,name=$simulator" \
    CODE_SIGNING_ALLOWED=NO
done

print "All tests passed."
