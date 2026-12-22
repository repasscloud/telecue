#!/bin/zsh
# Builds TeleCue.app for the Mac outside Xcode, for local use and GitHub releases.
set -euo pipefail

repo_dir=${0:A:h:h}
package_dir="$repo_dir/src/macos"
version_file="$repo_dir/Config/Version.xcconfig"

configuration="release"
bump=""
typeset -aU archs

usage() {
  print -u2 "Usage: $0 [debug|release] [--major|--minor|--revision|--build] [--arch=arm64|x86_64|universal]..."
  print -u2 "  --major, --minor, --revision  raise the version (and the build number) first"
  print -u2 "  --build                       raise only the build number first"
  exit 64
}

for arg in "$@"; do
  case "$arg" in
    debug|release) configuration="$arg" ;;
    --major|--minor|--revision|--build)
      [[ -z "$bump" ]] || usage
      bump="${arg#--}"
      ;;
    --arch=arm64|--arch=x86_64) archs+=("${arg#--arch=}") ;;
    --arch=universal) archs+=(arm64 x86_64) ;;
    *) usage ;;
  esac
done

(( ${#archs} )) || archs=("$(uname -m)")

setting() {
  sed -n "s/^$1 = //p" "$version_file"
}

version=$(setting MARKETING_VERSION)
build_number=$(setting CURRENT_PROJECT_VERSION)

if [[ ! "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' || ! "$build_number" =~ '^[0-9]+$' ]]; then
  print -u2 "Unexpected version in $version_file: '$version' ($build_number)"
  exit 65
fi

if [[ -n "$bump" ]]; then
  parts=(${(s:.:)version})
  case "$bump" in
    major) version="$(( parts[1] + 1 )).0.0" ;;
    minor) version="${parts[1]}.$(( parts[2] + 1 )).0" ;;
    revision) version="${parts[1]}.${parts[2]}.$(( parts[3] + 1 ))" ;;
  esac
  # The Mac App Store needs build numbers that only ever go up, so never reset this.
  (( build_number += 1 ))
  sed -i '' \
    -e "s/^MARKETING_VERSION = .*/MARKETING_VERSION = $version/" \
    -e "s/^CURRENT_PROJECT_VERSION = .*/CURRENT_PROJECT_VERSION = $build_number/" \
    "$version_file"
fi

print "TeleCue $version ($build_number)"

# "-" is an ad-hoc signature, which is enough to run the app on this Mac.
identity="${TELECUE_CODESIGN_IDENTITY:--}"
bundle_id="${TELECUE_BUNDLE_ID:-com.repasscloud.TeleCue}"
sign_options=(--force --sign "$identity")
if [[ "$identity" != "-" ]]; then
  sign_options+=(--options runtime --timestamp)
fi

for arch in "${archs[@]}"; do
  case "$arch" in
    arm64) triple="aarch64-apple-darwin" ;;
    x86_64) triple="x86_64-apple-darwin" ;;
    *) print -u2 "Unsupported architecture: $arch"; exit 65 ;;
  esac

  print "Building $arch ($configuration)..."
  build=(swift build --package-path "$package_dir" -c "$configuration" --arch "$arch")
  "${build[@]}"
  binary_dir=$("${build[@]}" --show-bin-path)

  app="$package_dir/build/$triple/TeleCue.app"
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
  cp "$binary_dir/TeleCue" "$app/Contents/MacOS/TeleCue"
  cp "$package_dir/Resources/AppIcon.icns" "$package_dir/Resources/PrivacyInfo.xcprivacy" "$app/Contents/Resources/"
  sed \
    -e "s/\$(MARKETING_VERSION)/$version/" \
    -e "s/\$(CURRENT_PROJECT_VERSION)/$build_number/" \
    -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$bundle_id/" \
    "$package_dir/Resources/Info.plist" > "$app/Contents/Info.plist"
  if grep -q '\$(' "$app/Contents/Info.plist"; then
    print -u2 "Info.plist still has unfilled build settings"
    exit 65
  fi

  # Sign last: the signature must cover the finished bundle, or macOS calls the app damaged.
  codesign "${sign_options[@]}" "$app"
  codesign --verify --deep --strict "$app"
  print "$app"
done
