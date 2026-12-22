# Changelog

All notable changes to TeleCue will be documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses semantic versioning.

## [Unreleased]

## [0.3.0] - 2026-12-22

### Added

- TeleCue for iPhone and iPad, including iPhone Duo. It isn't in the App Store yet: for now, you can build it with Xcode. It has a script editor, a full-screen prompter with controls that fade while you read, and support for hardware keyboards and page turners. You can open scripts straight from Files.
- Your script is saved as you type and restored when you reopen the app.
- A line spacing control.
- Mac: New, Save, Save As and Open Recent, opening scripts from Finder, and a Settings window.
- Mac: the display stays awake while the prompter is open.
- Mac: disk images (DMG) for Apple silicon and Intel, as well as the zips Homebrew uses.
- Mac: a sandboxed version of the app for the App Store, built from the Xcode project. It isn't in the App Store yet.
- VoiceOver names for every button.
- Privacy policy, support page, and guides for contributing and reporting security problems.

### Changed

- The Mac editor uses a standard toolbar and shows the script's name and whether it has unsaved changes.
- Replacing a script that isn't saved in a file now asks first.
- Closing the Mac prompter pauses playback.
- Releases are signed with a Developer ID and notarized by Apple, and are now built locally instead of on GitHub Actions.
- The prompter engine, Markdown handling and shared controls moved to a `TeleCueCore` library used by every app.

### Fixed

- The focus guide line is centred. It used to start too far right and run off the edge.
- TeleCue Help opens the support page instead of a placeholder address.

## [0.2.0] - 2026-09-23

### Added

- Markdown scripts (`.md`, `.markdown`) are now formatted in the prompter: headings are larger and bold, `**bold**` and `*italic*` are styled, lists show bullets or numbers, quotes are italic, and code is shown in a coloured monospaced font (code blocks left-aligned). Tables, diagram code blocks (Mermaid, PlantUML, Graphviz, D2), images, raw HTML, horizontal rules, and YAML front matter are hidden. Line breaks within a paragraph are kept as written. `.txt` scripts are still shown exactly as written.

### Fixed

- Word count and reading-time estimates for Markdown scripts count only the words spoken, not Markdown syntax, list bullets and numbers, or hidden content.

## [0.1.1] - 2026-09-19

### Fixed

- macOS release packaging now code-signs the fully assembled `TeleCue.app` bundle (executable, `Info.plist`, and resources) instead of relying on the stale ad-hoc signature left on the bare executable by `swift build`. This fixes Gatekeeper reporting the Homebrew-installed app as "damaged" (`code has no resources but signature indicates they must be present`).
- Release workflow now fails the build if `codesign --verify --deep --strict` does not pass, both right after signing and again after extracting the release ZIP, so a malformed `.app` can no longer reach a GitHub Release.

## [0.1.0] - 2026-09-17

### Added

- Native macOS TeleCue editor and always-on-top floating prompter window.
- UTF-8 plain text and Markdown file loading.
- Live word count and WPM-based reading-duration estimate.
- Elapsed-time smooth scrolling with play, pause, restart, and manual seek.
- Adjustable WPM, font size, line spacing model, and reading-focus position.
- Toggleable focus guide, horizontal mirror, and borderless presentation mode.
- Persistent local settings and prompter window placement.
- macOS keyboard shortcuts and native menu commands.
- Deterministic pacing, settings, model, and file-loading tests.
- Local `.app` packaging script and macOS continuous integration workflow.
- Automatic build-number increment on every `build-macos-app.sh` run, with `--major`, `--minor`, and `--revision` flags to bump the marketing version and reset the build number to 1.

### Fixed

- Copyright line break in the About panel now renders on two lines instead of collapsing to one.

[Unreleased]: https://github.com/repasscloud/telecue/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/repasscloud/telecue/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/repasscloud/telecue/compare/v0.1.1...v0.2.0
[0.1.1]: https://github.com/repasscloud/telecue/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/repasscloud/telecue/releases/tag/v0.1.0
