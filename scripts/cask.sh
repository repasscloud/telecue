#!/bin/zsh
# Prints the Homebrew cask for a release. scripts/release.sh pushes it to homebrew-tap,
# so change the cask here, not there.
#
#   scripts/cask.sh <version> <arm64 zip sha256> <x86_64 zip sha256>
set -euo pipefail

[[ $# -eq 3 && "$2" =~ '^[0-9a-f]{64}$' && "$3" =~ '^[0-9a-f]{64}$' ]] || { sed -n '2,5p' "$0" >&2; exit 64; }

sed -e "s/@VERSION@/$1/" -e "s/@ARM@/$2/" -e "s/@INTEL@/$3/" <<'CASK'
cask "telecue" do
  arch arm: "aarch64", intel: "x86_64"

  version "@VERSION@"
  sha256 arm:   "@ARM@",
         intel: "@INTEL@"

  url "https://github.com/repasscloud/telecue/releases/download/v#{version}/TeleCue-#{version}-#{arch}-apple-darwin.zip"
  name "TeleCue"
  desc "Native teleprompter with an always-on-top floating prompter window"
  homepage "https://github.com/repasscloud/telecue"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates false
  depends_on macos: :sonoma

  app "TeleCue.app"

  zap trash: [
    "~/Library/Application Support/com.repasscloud.TeleCue",
    "~/Library/Caches/com.repasscloud.TeleCue",
    "~/Library/Preferences/com.repasscloud.TeleCue.plist",
    "~/Library/Saved Application State/com.repasscloud.TeleCue.savedState",
  ]
end
CASK
