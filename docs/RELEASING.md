# Releasing TeleCue

Releases are built on a maintainer's Mac. No GitHub Actions minutes are used.

## Set up once

1. Install the RePass Cloud Pty Limited certificates (team `S4B6L5VAFG`): Developer ID Application, Apple Distribution
   and Mac Installer Distribution.
2. Sign in to GitHub with `gh auth login`.
3. Store a login for Apple's notarization service. Use an
   [app-specific password](https://support.apple.com/102654) when asked:

   ```bash
   xcrun notarytool store-credentials telecue --team-id S4B6L5VAFG --apple-id <your Apple ID>
   ```

## Prepare a version

1. Set `MARKETING_VERSION` and raise `CURRENT_PROJECT_VERSION` in `Config/Version.xcconfig`. Running
   `scripts/build-macos-app.sh --minor` (or `--major` or `--revision`) does both.
2. Move the `Unreleased` notes in `CHANGELOG.md` to a section for the version, and update the links at the bottom.
3. Run `scripts/test.sh "iPhone 17" "iPhone Duo" "iPad Pro 11-inch (M5)"`.
4. Merge to `main`.

## GitHub and Homebrew

1. On an up-to-date `main`, run `scripts/release.sh`. It tests, builds, signs and notarizes the Mac app, then creates a
   draft release. To rehearse without uploading anything, run `scripts/release.sh --local`.
2. Check the draft on GitHub and publish it. Publishing creates the version tag.
3. In `homebrew-tap`, update the version and both checksums in `Casks/telecue.rb`, then run `./telecue-cask-test.sh`.

## App Stores

1. Raise `CURRENT_PROJECT_VERSION` if this build number has been uploaded before.
2. Run `scripts/archive-app-store.sh`.
3. In Xcode, open Window > Organizer. For each archive, choose Validate App, then Distribute App.
4. Test both apps with TestFlight.
5. Complete the listing in App Store Connect using [the store text](app-store/listing.md), then submit.
