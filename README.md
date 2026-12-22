<p align="center">
  <img src="res/TeleCue-Minimal.svg" alt="TeleCue" width="160">
</p>

<h1 align="center">TeleCue</h1>

<p align="center">A native teleprompter for Mac, iPhone and iPad.</p>

TeleCue turns a text or Markdown script into a smooth prompt that scrolls at your speaking pace, for videos, podcasts,
presentations and calls. There is no account, cloud service, advertising or tracking: your scripts stay on your device.

![TeleCue demo](docs/assets/telecue-demo.webp)

[Watch the demo as a video](docs/assets/telecue-recording.mp4)

## Screenshots

![The Mac editor and floating prompter](docs/assets/screenshots/mac.png)

<p align="center">
  <img src="docs/assets/screenshots/iphone-editor.png" alt="Script editor on iPhone" width="240">
  <img src="docs/assets/screenshots/iphone-prompter.png" alt="Prompter on iPhone" width="240">
  <img src="docs/assets/screenshots/ipad-prompter.png" alt="Prompter on iPad" width="360">
</p>

## Platforms

| Platform | Status | Built with |
| --- | --- | --- |
| macOS 14 or later | Available | Swift, SwiftUI, AppKit |
| iOS and iPadOS 17 or later | Ready for testing, not yet in the App Store ([details](src/ios/README.md)) | Swift, SwiftUI, UIKit |
| Windows | Planned, not started | C#, WinUI 3 |
| Linux | Planned, not started | Rust, GTK4 |

## Install on a Mac

With Homebrew:

```bash
brew install --cask repasscloud/tap/telecue
```

Or download the zip for your Mac from the [latest release](https://github.com/repasscloud/telecue/releases/latest):
`aarch64` for Apple silicon, `x86_64` for Intel.

## Features

On every device:

- Write or paste a script, or open a UTF-8 `.txt`, `.md` or `.markdown` file.
- Markdown is formatted in the prompter, and only spoken words are counted.
- See the word count and reading time, at 80–250 words per minute.
- Change text size, line spacing and the height of the focus guide.
- Mirror the text for teleprompter glass.
- Scroll by hand at any time without losing the pace.
- Your script is saved as you type and is there when you reopen the app.
- The display stays awake while the prompter is open.

On the Mac:

- The prompter floats above other apps, with an optional borderless mode.
- Save, Save As and Open Recent, plus opening scripts from Finder.

On iPhone and iPad:

- A full-screen prompter with controls that fade while you read.
- Open scripts straight from Files.
- Works with hardware keyboards and Bluetooth page turners.

## Mac keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| Command-N, Command-O | New script, open a script |
| Command-S, Shift-Command-S | Save, save as |
| Shift-Command-P | Open the prompter |
| Command-Plus, Command-Minus | Change text size |
| Option-Up, Option-Down | Change pace by 5 WPM |
| Command-Comma | Settings |

These work while the prompter window is active, so they never interfere with typing:

| Key | Action |
| --- | --- |
| Space | Play or pause |
| R | Restart from the beginning |
| Up, Down | Change pace by 5 WPM |
| M | Mirror the text |
| F | Enter or leave borderless mode |
| Escape | Leave borderless mode |

The iPhone and iPad keys are in the [iOS guide](src/ios/README.md).

## Build it yourself

You need macOS 14 or later and Xcode 16 or later. The only dependency is Apple's
[swift-markdown](https://github.com/swiftlang/swift-markdown), which is fetched for you.

```bash
scripts/build-macos-app.sh
open src/macos/build/aarch64-apple-darwin/TeleCue.app   # x86_64-apple-darwin on Intel
```

For iPhone, iPad and the App Store version of the Mac app, open `src/ios/TeleCue.xcodeproj` in Xcode.

Run every test with:

```bash
scripts/test.sh
```

Releases are made on a maintainer's Mac, not by GitHub Actions. See [Releasing](docs/RELEASING.md).

## Project layout

```text
.
├── Config/          the version number shared by every app
├── docs/            support, privacy, releasing and store listing
├── scripts/         build, test, release and App Store archives
└── src/
    ├── macos/       TeleCueCore (shared code) and the Mac app
    ├── ios/         iPhone and iPad app, and the Xcode project
    ├── windows/     planning notes
    └── linux/       planning notes
```

## Help and contributing

- [Get support](docs/SUPPORT.md)
- [Contribute](CONTRIBUTING.md)
- [Report a security problem](SECURITY.md)
- [Privacy policy](docs/PRIVACY.md)

## License

TeleCue is available under the [MIT License](LICENSE).
