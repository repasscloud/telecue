<p align="center">
  <img src="res/TeleCue-Minimal.svg" alt="" width="112">
</p>

<h1 align="center">TeleCue</h1>

<h3 align="center">A native teleprompter for Mac, iPhone and iPad.</h3>

<p align="center">
  <a href="https://github.com/repasscloud/telecue/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/repasscloud/telecue?label=release&color=156BA8"></a>
  <a href="#install"><img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-0B1220?logo=apple"></a>
  <a href="src/macos/Package.swift"><img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white"></a>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue"></a>
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="docs/SUPPORT.md">Support</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

![TeleCue: Look at the lens. Sound like yourself.](docs/assets/banner.png)

**TeleCue** turns a text or Markdown script into a smooth prompt that scrolls at your speaking pace, for videos,
podcasts, presentations and calls. There is no account, cloud service, advertising or tracking: your scripts stay on
your device.

![The Mac editor with the prompter floating above it](docs/assets/screenshots/mac.png)

## Why TeleCue

| When you're recording | TeleCue |
| --- | --- |
| Your eyes drift away from the camera | The prompter floats above other apps, so you can put it right under the lens |
| The text runs ahead of you, or behind | It scrolls at your pace, from 80 to 250 words per minute |
| You lose your line | A focus guide lights the words to read now and dims the rest |
| Your script is full of Markdown symbols | Headings, lists and emphasis are formatted, and only spoken words are counted |
| You use teleprompter glass | One key mirrors the text |
| The screen goes to sleep mid-take | The display stays awake while the prompter is open |

## Install

With [Homebrew](https://brew.sh), on a Mac with macOS 14 or later:

```sh
brew install --cask repasscloud/tap/telecue
```

Or download the disk image for your Mac from the [latest release](https://github.com/repasscloud/telecue/releases/latest),
open it and drag TeleCue to Applications:

| Your Mac | File to download |
| --- | --- |
| Apple silicon (M1 or later) | `TeleCue-<version>-aarch64-apple-darwin.dmg` |
| Intel | `TeleCue-<version>-x86_64-apple-darwin.dmg` |

The app is signed and notarized by Apple. Each file has a matching `.sha256` checksum.

## Quick start

1. Paste or write your script, or press <kbd>⌘</kbd> <kbd>O</kbd> to open a `.txt`, `.md` or `.markdown` file.
2. Set your pace. TeleCue shows the word count and reading time.
3. Press <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>P</kbd> to open the prompter, and drag it close to your camera.
4. Press <kbd>Space</kbd> and start talking.

Your script is saved as you type and is there when you reopen the app.

## Screenshots

| Formatted Markdown | Mirrored for glass |
| --- | --- |
| ![Markdown shown in the prompter](docs/app-store/screenshots/mac-3-markdown.png) | ![Mirrored text in the prompter](docs/app-store/screenshots/mac-4-mirror.png) |

<p align="center">
  <img src="docs/assets/screenshots/iphone-editor.png" alt="Script editor on iPhone" width="24%">
  <img src="docs/assets/screenshots/iphone-prompter.png" alt="Prompter on iPhone" width="24%">
  <img src="docs/assets/screenshots/ipad-prompter.png" alt="Prompter on iPad" width="39%">
</p>

## Features

| | Mac | iPhone and iPad |
| --- | --- | --- |
| Text size, line spacing and pace | ✓ | ✓ |
| Focus guide at the height you choose | ✓ | ✓ |
| Mirrored text | ✓ | ✓ |
| Scroll by hand at any time | ✓ | ✓ |
| Prompter | Floats above other apps, with a borderless mode | Full screen, with controls that fade while you read |
| Files | Open, Save, Save As, Open Recent, and opening from Finder | Open from Files |
| Keyboard control | ✓ | Hardware keyboards and Bluetooth page turners |

## Keyboard shortcuts

Anywhere in the Mac app:

| Shortcut | Action |
| --- | --- |
| <kbd>⌘</kbd> <kbd>N</kbd> / <kbd>⌘</kbd> <kbd>O</kbd> | New script / open a script |
| <kbd>⌘</kbd> <kbd>S</kbd> / <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>S</kbd> | Save / save as |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>P</kbd> | Open the prompter |
| <kbd>⌘</kbd> <kbd>+</kbd> / <kbd>⌘</kbd> <kbd>-</kbd> | Larger / smaller text |
| <kbd>⌥</kbd> <kbd>↑</kbd> / <kbd>⌥</kbd> <kbd>↓</kbd> | Faster / slower by 5 WPM |
| <kbd>⌘</kbd> <kbd>,</kbd> | Settings |

In the prompter window, so they never interfere with typing:

| Key | Action |
| --- | --- |
| <kbd>Space</kbd> | Play or pause |
| <kbd>R</kbd> | Restart from the beginning |
| <kbd>↑</kbd> / <kbd>↓</kbd> | Faster / slower by 5 WPM |
| <kbd>M</kbd> | Mirror the text |
| <kbd>F</kbd> | Enter or leave borderless mode |
| <kbd>Esc</kbd> | Leave borderless mode |

The iPhone and iPad keys are in the [iOS guide](src/ios/README.md).

## Platform support

| Platform | Status | Built with |
| --- | --- | --- |
| macOS 14 or later | Available | Swift, SwiftUI, AppKit |
| iOS and iPadOS 17 or later | Ready for testing, not yet in the App Store ([details](src/ios/README.md)) | Swift, SwiftUI, UIKit |
| Windows | Planned, not started | C#, WinUI 3 |
| Linux | Planned, not started | Rust, GTK4 |

## Build it yourself

You need macOS 14 or later and Xcode 16 or later. The only dependency is Apple's
[swift-markdown](https://github.com/swiftlang/swift-markdown), which is fetched for you.

```sh
scripts/build-macos-app.sh
open src/macos/build/aarch64-apple-darwin/TeleCue.app   # x86_64-apple-darwin on Intel
scripts/test.sh                                         # run every test
```

For iPhone, iPad and the App Store version of the Mac app, open `src/ios/TeleCue.xcodeproj` in Xcode.
Releases are made on a maintainer's Mac, not by GitHub Actions: see [Releasing](docs/RELEASING.md).

<details>
<summary><b>Project layout</b></summary>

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

</details>

## Help and contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

- [Get support](docs/SUPPORT.md)
- [Report a security problem](SECURITY.md)
- [Privacy policy](docs/PRIVACY.md)

## License

MIT. See [LICENSE](LICENSE). Made by [RePass Cloud](https://repasscloud.com).
