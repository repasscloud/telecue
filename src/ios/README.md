# TeleCue for iPhone and iPad

An iOS and iPadOS app built on the shared `TeleCueCore` library in
[`src/macos`](../macos), which also powers the macOS app. The prompter engine,
settings, Markdown handling, and word counts are identical on both platforms;
this directory contains only the iOS shell.

## Status

Ready for testing on real devices, and not yet in the App Store. Its tests pass in the iPhone, iPhone Duo and iPad
simulators.

- Write or paste a script, or open a UTF-8 `.txt`, `.md` or `.markdown` file from the app or straight from Files.
- The script is kept between launches. Changes stay in TeleCue; the original file isn't changed.
- Live word count and reading time, at 80–250 WPM.
- A full-screen prompter with a focus guide, text size, line spacing and mirror mode.
- Tap the script to show or hide the controls. They fade out once playback starts.
- Drag to reposition the script while it is paused or playing.
- The screen stays awake while the prompter is open.

Hardware keyboards and Bluetooth page-turner remotes work in the prompter:

| Key | Action |
| --- | --- |
| Space | Play or pause |
| R | Restart from the beginning |
| Up Arrow / Down Arrow | Change pace by 5 WPM |
| M | Toggle mirror mode |
| Escape | Close the prompter |

## Build and test

Requirements: Xcode 16 or later with an iOS 17+ Simulator runtime.

```bash
open src/ios/TeleCue.xcodeproj
```

From the command line:

```bash
xcodebuild -project src/ios/TeleCue.xcodeproj -scheme TeleCue \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

To run on your own device, choose the `TeleCue` scheme and your device in Xcode. If you aren't on the RePass Cloud team,
change the team and bundle identifier under Signing & Capabilities first.

## Layout

```text
src/ios/
├── TeleCue.xcodeproj/       iOS app and tests, plus the Mac App Store app (TeleCueMac)
├── TeleCue-Info.plist       supported file types, merged with generated keys
├── TeleCue/                 SwiftUI app: editor, prompter, UITextView bridge, assets
├── TeleCueTests/            UIKit layout and scroll tests for the prompter text view
└── TeleCueUITests/          end-to-end flow: write, prompt, play, mirror, close
```

The app target is named `TeleCueiOS` (module `TeleCueiOS`) so it doesn't clash
with the macOS `TeleCue` executable in the shared package. It still builds
`TeleCue.app` and appears as "TeleCue" on the Home Screen.
