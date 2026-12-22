#!/bin/zsh
# Releases the Mac app from this Mac: GitHub release, signed and notarized zips and DMGs, Homebrew cask.
#
#   scripts/release.sh v0.3.0             do everything: release, build, upload, publish, Homebrew
#   scripts/release.sh v0.3.0 --draft     stop before publishing, to check the draft on GitHub
#   scripts/release.sh v0.3.0 --publish   publish that draft as it is, then update Homebrew
#   scripts/release.sh v0.3.0 --local     rehearse: build and sign only; nothing is sent to Apple or GitHub
#
# The version must match Config/Version.xcconfig and have a section in CHANGELOG.md.
# If a run fails, fix the problem and run it again: an unpublished draft is reused.
#
# One-time setup, which stores your Apple login in the keychain:
#   xcrun notarytool store-credentials telecue --team-id S4B6L5VAFG --apple-id <your Apple ID>
set -euo pipefail

script=${0:A}   # inside a function, $0 is the function's name
repo_dir=${script:h:h}
cd "$repo_dir"

repo="repasscloud/telecue"
tap_url="${TELECUE_TAP_URL:-git@github.com:repasscloud/homebrew-tap.git}"
export TELECUE_CODESIGN_IDENTITY="${TELECUE_CODESIGN_IDENTITY:-Developer ID Application: RePass Cloud Pty Limited (S4B6L5VAFG)}"
notary_profile="${TELECUE_NOTARY_PROFILE:-telecue}"
triples=(aarch64-apple-darwin x86_64-apple-darwin)

usage() {
  sed -n '2,10p' "$script" >&2
  exit 64
}

fail() {
  print -u2 "error: $1"
  exit 1
}

step() {
  print "\n==> $1"
}

(( $# == 1 || $# == 2 )) || usage
tag="$1"
mode="${2:---all}"
[[ "$tag" =~ '^v[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "the version must look like v0.3.0, got '$tag'"
[[ "$mode" == (--all|--draft|--publish|--local) ]] || usage

version=${tag#v}
dist="$repo_dir/dist/$tag"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

assets=()
for triple in $triples; do
  for kind in zip dmg; do
    assets+=("TeleCue-$version-$triple.$kind" "TeleCue-$version-$triple.$kind.sha256")
  done
done

# "none", "draft" or "published". Any other GitHub error stops the script.
release_state() {
  local out
  if out=$(gh release view "$tag" --repo "$repo" --json isDraft --jq 'if .isDraft then "draft" else "published" end' 2>&1); then
    print -r -- "$out"
  elif [[ "$out" == *"release not found"* ]]; then
    print none
  else
    fail "cannot read the release from GitHub: $out"
  fi
}

# notarytool can exit 0 for a rejected file, so read the status itself.
notarize() {
  local result notary_status id
  result=$(xcrun notarytool submit "$1" --keychain-profile "$notary_profile" --wait --output-format json) || true
  notary_status=$(print -r -- "$result" | plutil -extract status raw - 2>/dev/null) || true
  if [[ "$notary_status" != "Accepted" ]]; then
    id=$(print -r -- "$result" | plutil -extract id raw - 2>/dev/null) || true
    [[ -z "$id" ]] || xcrun notarytool log "$id" --keychain-profile "$notary_profile" >&2 || true
    fail "notarization of ${1:t} failed: $result"
  fi
  print "Accepted: ${1:t}"
}

# Apple checks the files at the same time, so waiting for two takes no longer than one.
notarize_all() {
  local file pid
  local -a pids
  for file in "$@"; do
    notarize "$file" &
    pids+=($!)
  done
  local failed=false
  for pid in $pids; do
    wait $pid || failed=true
  done
  [[ "$failed" == false ]] || fail "Apple did not accept every file"
}

archive() {
  ditto -c -k --sequesterRsrc --keepParent "$1" "$2"
}

# Checks an app as people will get it: version, architecture, signature and notarization.
check_app() {
  local app="$1" triple="$2" arch=x86_64
  [[ "$triple" == aarch64-* ]] && arch=arm64
  [[ "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" == "$version" ]] \
    || fail "$app is not version $version"
  [[ "$(lipo -archs "$app/Contents/MacOS/TeleCue")" == "$arch" ]] || fail "$app is not $arch"
  codesign --verify --deep --strict "$app"
  if [[ "$mode" != --local ]]; then
    xcrun stapler validate -q "$app"
    spctl --assess --type execute "$app"
  fi
}

check_public_downloads() {
  local name
  for name in $assets; do
    curl -fsSL --retry 5 --retry-all-errors --max-time 300 -o "$work/$name" \
      "https://github.com/$repo/releases/download/$tag/$name" || fail "cannot download $name"
    cmp -s "$work/$name" "$dist/$name" || fail "the published $name is not the file built here"
  done
  (cd "$work" && for name in *.sha256; do shasum -a 256 -c "$name"; done)
}

update_homebrew() {
  local tap="$work/homebrew-tap" arm intel
  arm=$(awk '{print $1}' "$dist/TeleCue-$version-aarch64-apple-darwin.zip.sha256")
  intel=$(awk '{print $1}' "$dist/TeleCue-$version-x86_64-apple-darwin.zip.sha256")
  # A fresh clone, so nothing half-finished in a local checkout is pushed.
  git clone --quiet --depth 1 --branch dev "$tap_url" "$tap"
  scripts/cask.sh "$version" "$arm" "$intel" > "$tap/Casks/telecue.rb"
  brew style "$tap/Casks/telecue.rb"
  if [[ -z "$(git -C "$tap" status --porcelain)" ]]; then
    print "The cask is already on $version."
    return
  fi
  git -C "$tap" add Casks/telecue.rb
  git -C "$tap" commit --quiet -m "update telecue $tag"
  git -C "$tap" push --quiet origin dev
  print "Pushed to dev. The tap's CI checks it, then promotes it to main."
}

publish() {
  local name
  for name in $assets; do
    [[ -f "$dist/$name" ]] || fail "$dist/$name is missing; run scripts/release.sh $tag --draft first"
  done

  step "Checking the files on GitHub"
  gh release view "$tag" --repo "$repo" --json assets --jq '.assets[] | "\(.name) \(.digest)"' | sort > "$work/uploaded"
  for name in $assets; do
    print "$name sha256:$(shasum -a 256 "$dist/$name" | awk '{print $1}')"
  done | sort > "$work/expected"
  diff "$work/expected" "$work/uploaded" || fail "the files on GitHub are not the ones in $dist"

  if [[ "$(release_state)" == draft ]]; then
    step "Publishing $tag"
    gh release edit "$tag" --repo "$repo" --draft=false --latest
  fi

  step "Checking the public downloads"
  check_public_downloads

  step "Updating Homebrew"
  update_homebrew
  print "\nReleased: https://github.com/$repo/releases/tag/$tag"
}

if [[ "$mode" == --publish ]]; then
  [[ "$(release_state)" != none ]] || fail "there is no release for $tag; run scripts/release.sh $tag --draft first"
  publish
  exit 0
fi

step "Checking everything is ready for $tag"
config_version=$(sed -n 's/^MARKETING_VERSION = //p' Config/Version.xcconfig)
[[ "$config_version" == "$version" ]] || fail "Config/Version.xcconfig says $config_version, not $version"

awk -v heading="## [$version]" '
  index($0, "## [") == 1 { if (found) exit; found = (index($0, heading) == 1); next }
  found && /^\[[^]]+\]:/ { exit }
  found { print }
' CHANGELOG.md > "$work/notes.md"
grep -q '[^[:space:]]' "$work/notes.md" || fail "CHANGELOG.md has no section for $version"

security find-identity -v -p codesigning | grep -F "$TELECUE_CODESIGN_IDENTITY" >/dev/null \
  || fail "signing certificate not found: $TELECUE_CODESIGN_IDENTITY"

if [[ "$mode" != --local ]]; then
  [[ -z "$(git status --porcelain)" ]] || fail "commit or stash your changes first"
  git fetch --quiet --tags origin
  commit=$(git rev-parse HEAD)
  [[ "$commit" == "$(git rev-parse origin/main)" ]] || fail "check out an up-to-date main first"
  xcrun notarytool history --keychain-profile "$notary_profile" >/dev/null 2>&1 \
    || fail "no notarization login called '$notary_profile'; see the setup note in scripts/release.sh"
  state=$(release_state)
  [[ "$state" != published ]] || fail "$tag is already published; use --publish to finish its Homebrew update"
  [[ -z "$(git tag --list "$tag")" ]] || fail "the tag $tag already exists; raise the version first"
  if [[ "$mode" == --all ]]; then
    git ls-remote --exit-code "$tap_url" refs/heads/dev >/dev/null || fail "cannot reach the dev branch of $tap_url"
  fi
fi

venv="$repo_dir/dist/dmg-venv"
if ! cmp -s scripts/dmg/requirements.txt "$venv/installed.txt"; then
  step "Installing the DMG tools"
  python3 -m venv --clear "$venv"
  "$venv/bin/pip" install --quiet --disable-pip-version-check -r scripts/dmg/requirements.txt
  cp scripts/dmg/requirements.txt "$venv/installed.txt"
fi

if [[ "$mode" != --local ]]; then
  step "Preparing the draft release on GitHub"
  release_options=(--repo "$repo" --draft --target "$commit" --title "TeleCue $version" --notes-file "$work/notes.md")
  if [[ "$state" == draft ]]; then
    gh release edit "$tag" "${release_options[@]}"
  else
    gh release create "$tag" "${release_options[@]}"
  fi
fi

step "Testing"
scripts/test.sh

step "Building and signing"
scripts/build-macos-app.sh release --arch=universal
rm -rf "$dist"
mkdir -p "$dist"
cp "$work/notes.md" "$dist/notes.md"

if [[ "$mode" != --local ]]; then
  step "Notarizing the apps"
  for triple in $triples; do
    archive "src/macos/build/$triple/TeleCue.app" "$work/TeleCue-$triple.zip"
  done
  notarize_all "$work"/TeleCue-*.zip
  for triple in $triples; do
    xcrun stapler staple -q "src/macos/build/$triple/TeleCue.app"
  done
fi

step "Making the zips and DMGs"
"$venv/bin/python" -I scripts/dmg/background.py "$work" "$version"
# One TIFF with both sizes: Finder picks the sharp one on Retina screens.
tiffutil -cathidpicheck "$work/background.png" "$work/background@2x.png" -out "$work/background.tiff" 2>/dev/null
for triple in $triples; do
  app="src/macos/build/$triple/TeleCue.app"
  archive "$app" "$dist/TeleCue-$version-$triple.zip"
  dmg="$dist/TeleCue-$version-$triple.dmg"
  "$venv/bin/dmgbuild" -s scripts/dmg/settings.py -D app="$app" -D background="$work/background.tiff" \
    TeleCue "$dmg" >/dev/null
  codesign --timestamp --sign "$TELECUE_CODESIGN_IDENTITY" "$dmg"
done

if [[ "$mode" != --local ]]; then
  step "Notarizing the DMGs"
  notarize_all "$dist"/*.dmg
  for dmg in "$dist"/*.dmg; do
    xcrun stapler staple -q "$dmg"
  done
fi

# Check the exact files people will download, not the copies they were made from.
step "Checking the finished files"
for triple in $triples; do
  name="TeleCue-$version-$triple"
  mkdir "$work/$triple" "$work/$triple-mount"
  ditto -x -k "$dist/$name.zip" "$work/$triple"
  check_app "$work/$triple/TeleCue.app" "$triple"

  codesign --verify --strict "$dist/$name.dmg"
  if [[ "$mode" != --local ]]; then
    spctl --assess --type open --context context:primary-signature "$dist/$name.dmg"
  fi
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/$triple-mount" "$dist/$name.dmg"
  { check_app "$work/$triple-mount/TeleCue.app" "$triple" } always {
    hdiutil detach -quiet "$work/$triple-mount" || hdiutil detach -quiet -force "$work/$triple-mount"
  }

  for kind in zip dmg; do
    (cd "$dist" && shasum -a 256 "$name.$kind" > "$name.$kind.sha256")
  done
  print "OK: $name"
done
print "Files are in $dist"

if [[ "$mode" == --local ]]; then
  print "Rehearsal only: not notarized or uploaded."
  exit 0
fi

step "Uploading to the draft release"
(cd "$dist" && gh release upload "$tag" $assets --repo "$repo" --clobber)

if [[ "$mode" == --draft ]]; then
  print "\nCheck the draft on GitHub, then publish it with: scripts/release.sh $tag --publish"
  exit 0
fi
publish
