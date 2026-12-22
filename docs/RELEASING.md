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

On an up-to-date `main`, run:

```bash
scripts/release.sh v0.3.0
```

It creates a draft release, runs the tests, then builds, signs, notarizes and staples the Mac app for Apple silicon and
Intel. It uploads a zip and a branded DMG for each, with `.sha256` files, and publishes the release, which creates the
version tag. Last, it checks the public downloads and pushes the new cask to the `dev` branch of `homebrew-tap`, whose CI
promotes it to `main`.

To take it in steps:

| Command | What it does |
| --- | --- |
| `scripts/release.sh v0.3.0 --local` | Rehearse: build and sign only, sending nothing to Apple or GitHub |
| `scripts/release.sh v0.3.0 --draft` | Do everything up to publishing, so you can check the draft |
| `scripts/release.sh v0.3.0 --publish` | Publish that draft unchanged, then update Homebrew |

If a run fails before publishing, fix the problem and run it again: the draft is reused. If it fails after publishing,
run it with `--publish` to finish.

The cask comes from `scripts/cask.sh`, so change it there and not in `homebrew-tap`. The DMG window is drawn by
`scripts/dmg/background.py` and laid out by `scripts/dmg/settings.py`.

## App Stores

1. Raise `CURRENT_PROJECT_VERSION` if this build number has been uploaded before.
2. Run `scripts/archive-app-store.sh`.
3. In Xcode, open Window > Organizer. For each archive, choose Validate App, then Distribute App.
4. Test both apps with TestFlight.
5. Complete the listing in App Store Connect using [the store text](app-store/listing.md), then submit.
