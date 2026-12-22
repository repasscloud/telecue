# Contributing to TeleCue

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Before you start

- For a bug, [open an issue](https://github.com/repasscloud/telecue/issues/new/choose) with steps to reproduce it.
- For a new feature, open an issue first so we can agree on it before you write code.
- Current work covers macOS, iOS and iPadOS. Windows and Linux are planned, but aren't being worked on yet.
- Report security problems privately. See [SECURITY.md](SECURITY.md).

## Set up

You need macOS 14 or later, and Xcode 16 or later with an iOS 17 or later simulator.

```bash
git clone https://github.com/repasscloud/telecue.git
cd telecue
scripts/test.sh
```

To test on a different simulator, name it: `scripts/test.sh "iPad Pro 11-inch (M5)" "iPhone Duo"`.

## Where code goes

- `src/macos/Sources/TeleCueCore` is shared by every app. It must build for macOS and iOS.
- `src/macos/Sources/TeleCue` is the Mac app.
- `src/ios/TeleCue` is the iPhone and iPad app.

Put behaviour in `TeleCueCore` where you can, so that every app gets it and it can be tested without a user interface.

## Pull requests

- Keep each pull request to one change.
- Add or update tests for changes in behaviour.
- Run `scripts/test.sh` and say in the pull request what you tested. No macOS checks run on GitHub, so this matters.
- Add a line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md) if people using the app would notice the change.
- Include screenshots for visual changes.

By contributing, you agree that your work is released under the [MIT License](LICENSE), and to follow the
[code of conduct](CODE_OF_CONDUCT.md).
