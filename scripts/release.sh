#!/bin/zsh
# Makes a GitHub release from this Mac: test, build, sign, notarize, then upload a draft.
#
#   scripts/release.sh            make a draft release of the version in Config/Version.xcconfig
#   scripts/release.sh --local    build and sign only; nothing is sent to Apple or GitHub
#
# One-time setup, which stores your Apple login in the keychain:
#   xcrun notarytool store-credentials telecue --team-id S4B6L5VAFG --apple-id <your Apple ID>
set -euo pipefail

repo_dir=${0:A:h:h}
cd "$repo_dir"

repo="repasscloud/telecue"
export TELECUE_CODESIGN_IDENTITY="${TELECUE_CODESIGN_IDENTITY:-Developer ID Application: RePass Cloud Pty Limited (S4B6L5VAFG)}"
notary_profile="${TELECUE_NOTARY_PROFILE:-telecue}"

local_only=false
case "${1:-}" in
  "") ;;
  --local) local_only=true ;;
  *) sed -n '2,8p' "$0" >&2; exit 64 ;;
esac

fail() {
  print -u2 "error: $1"
  exit 1
}

version=$(sed -n 's/^MARKETING_VERSION = //p' Config/Version.xcconfig)
tag="v$version"
dist="$repo_dir/dist/$tag"

notes=$(awk -v heading="## [$version]" '
  index($0, "## [") == 1 { if (found) exit; found = (index($0, heading) == 1); next }
  found && /^\[[^]]+\]:/ { exit }
  found { print }
' CHANGELOG.md)
[[ -n "${notes//[[:space:]]/}" ]] || fail "CHANGELOG.md has no section for $version"

security find-identity -v -p codesigning | grep -qF "$TELECUE_CODESIGN_IDENTITY" \
  || fail "signing certificate not found: $TELECUE_CODESIGN_IDENTITY"

if [[ "$local_only" == false ]]; then
  [[ -z "$(git status --porcelain)" ]] || fail "commit or stash your changes first"
  git fetch --quiet --tags origin
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail "check out an up-to-date main first"
  [[ -z "$(git tag --list "$tag")" ]] || fail "$tag already exists; raise the version first"
  ! gh release view "$tag" --repo "$repo" >/dev/null 2>&1 || fail "a release for $tag already exists"
  xcrun notarytool history --keychain-profile "$notary_profile" >/dev/null 2>&1 \
    || fail "no notarization login called '$notary_profile'; see the setup note in $0"
fi

scripts/test.sh
scripts/build-macos-app.sh release --arch=universal

rm -rf "$dist"
mkdir -p "$dist"

archive() {
  ditto -c -k --sequesterRsrc --keepParent "$1" "$2"
}

for triple in aarch64-apple-darwin x86_64-apple-darwin; do
  app="src/macos/build/$triple/TeleCue.app"
  zip="$dist/TeleCue-$version-$triple.zip"
  archive "$app" "$zip"

  if [[ "$local_only" == false ]]; then
    print "Notarizing $triple..."
    # notarytool can exit 0 for a rejected app, so read the status itself.
    result=$(xcrun notarytool submit "$zip" --keychain-profile "$notary_profile" --wait --output-format json)
    [[ "$(print -r -- "$result" | plutil -extract status raw -)" == "Accepted" ]] \
      || fail "notarization failed: $result"
    xcrun stapler staple "$app"
    rm "$zip"
    archive "$app" "$zip"
  fi

  # Check the exact file people will download, not the copy it was made from.
  check_dir=$(mktemp -d)
  ditto -x -k "$zip" "$check_dir"
  codesign --verify --deep --strict "$check_dir/TeleCue.app"
  if [[ "$local_only" == false ]]; then
    xcrun stapler validate "$check_dir/TeleCue.app"
    spctl --assess --type execute "$check_dir/TeleCue.app"
  fi
  rm -rf "$check_dir"

  (cd "$dist" && shasum -a 256 "${zip:t}" > "${zip:t}.sha256")
done

print -r -- "$notes" > "$dist/notes.md"
print "Files are in $dist"

if [[ "$local_only" == true ]]; then
  print "Local build only: not notarized or uploaded."
  exit 0
fi

gh release create "$tag" "$dist"/*.zip "$dist"/*.sha256 \
  --repo "$repo" --draft --target "$(git rev-parse HEAD)" \
  --title "TeleCue $version" --notes-file "$dist/notes.md"

print "Draft created. Publish it on GitHub, then update Casks/telecue.rb in homebrew-tap with:"
cat "$dist"/*.sha256
