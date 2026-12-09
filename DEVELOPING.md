# Developing

Notes for people who want to build, change or release Close in Mission Control. Everyday
users do not need any of this; see the [README](README.md).

## How it works

1. Mission Control is drawn by the Dock. While it is open, the Dock's Accessibility tree
   lists each window thumbnail with a title and frame.
2. Once the thumbnails stop moving, the hovered one is matched to a real window by title
   and aspect ratio, and by front-to-back order when one app has several look-alikes. If
   the match is still not unique, no button is shown: closing the wrong window is worse
   than showing nothing.
3. A small × is drawn in the thumbnail's corner. Mission Control does not deliver clicks
   to other apps' windows, so an event tap (active only while Mission Control is open)
   catches a left click that begins on the ×.
4. The click presses the window's own close button through Accessibility, so unsaved
   documents still show their normal save prompt. When that happens, the app switches to
   the window (as a click on its thumbnail would) so the prompt appears on it.

All of this rests on undocumented macOS behaviour, listed in
[DEPENDENCIES.md](DEPENDENCIES.md). Expect macOS updates to break it from time to time.
Only public APIs are used.

## Layout

- `Sources/CloseInMissionControlCore` — pure logic (scanner, settle detection, matcher)
  and the thin live Accessibility wrapper
- `Sources/CloseInMissionControl` — menu-bar shell, welcome window, permission watcher,
  overlay, event tap
- `Tests` — unit tests for the pure logic
- `scripts` — build, test, release, icon and signing helpers

## Build and test

Requires macOS 14+ and the Swift 6 toolchain (Xcode or the Command Line Tools).

    ./scripts/build-app.sh
    open "build/Close in Mission Control.app"

Tests: `./scripts/test.sh` (works with Command Line Tools only; plain `swift test` needs
full Xcode). Launch with `--welcome` to force the welcome window. It also shows whenever the app is
opened by hand or reopened while running, but not when macOS starts it at login.

## Translations

User-facing text goes through `tr(key, english)` in `Strings.swift`: the English is the
default, written next to the code, and each other language is a
`Support/<language>.lproj/Localizable.strings` file with the same keys. `build-app.sh`
copies every `.lproj` folder into the app, and `CFBundleLocalizations` in `Info.plist`
lists the languages. Currently English and Simplified Chinese (`zh-Hans`); a Mac set to
anything else falls back to English. The menu's **Language** item saves its choice under the
`language` key in the app's preferences (`UserDefaults`), and `tr` honours that before the
Mac's own language list. It is the only thing the app stores. To check a language, launch
the app with `-AppleLanguages "(zh-Hans)"`, or run
`defaults write org.closeinmissioncontrol.app language zh-Hans` (and `defaults delete` it
afterwards). The Debug menu and the log are for developers and stay in
English. The Chinese README is `README.zh-CN.md`; keep it in step with `README.md`.

## One copy at a time

Two copies would each draw a × and each catch the same click, so only one runs. When a copy
starts and another copy of the app (same bundle identifier, any folder) is already running,
the newer one asks the running one to show its window (a distributed notification addressed
to its process ID), then quits. Started at login, it quits without asking for the window.
"Older" means the earlier launch date, then the lower process ID, so two copies started
together never both quit. A copy started by `Relauncher` (`--relaunched-at`) never gives way,
since it replaces one that is about to quit.

For development this means: **quit the installed copy before running a build**, or the build
will show the installed copy's window and quit.

## Which build is running

The menu shows the version. A build made by `./scripts/build-app.sh` is labelled a
development build and carries the git commit it came from, with a `+` when there are
uncommitted changes, for example `Version 0.1.5 · 2969ed0+`. Builds made
by `./scripts/release.sh` are marked as releases and show just `Version 0.1.5`. The same
details, plus the build number, are written to the log at every start. The stamps are added
to Info.plist by `build-app.sh`.

## Signing and the Accessibility grant

By default builds are ad-hoc signed, so macOS treats every rebuild as a new app and the
Accessibility grant must be given again. Run `./scripts/make-signing-identity.sh` once to
create a self-signed identity in your login keychain; builds signed with it keep the grant,
and so do releases signed with the same identity. Releases are not notarized by Apple.

## Releasing

1. Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Support/Info.plist`.
2. `./scripts/release.sh` runs the tests and builds a universal app, then writes
   `build/Close-in-Mission-Control-<version>.dmg` (for people) and `.zip` (for Homebrew).
3. Push, then create a GitHub release with both files and their SHA-256 checksums.
4. In the `leyiwu/homebrew-tap` repository, update `version` and `sha256` in
   `Casks/close-in-mission-control.rb` to the zip's, and keep its `zap trash` list in step with
   what the app writes: the log folder and
   `~/Library/Preferences/org.closeinmissioncontrol.app.plist`.

## Diagnostics

The app appends to `~/Library/Logs/CloseInMissionControl/app.log`: Mission Control opening
and closing, hovers, matches, clicks and close results. **Debug → Dump Mission Control AX
Tree in 5 s** writes the Dock's Accessibility tree to the same folder.

Other lines worth knowing: `overlay check ok` / `overlay NOT on screen although shown ...`
(0.15 s after the × is shown, the window server is asked whether it really is on screen),
and `system: ...` for sleep, wake, lock and display changes.

**Window health.** A window the app already has can go stale, usually within half an hour of
the Mac waking: it stays alive in AppKit but never reaches the screen again, while new
windows work. Two checks cover this:

- The × panel is checked 0.15 s after each show (`PanelCheck`: shown, fading, or missing,
  where missing includes a window the window server does not know at all). When it is
  missing, a fresh 1×1 window is put on screen. If that works, the app's windows are stale:
  the × panel and the menu-bar item are rebuilt and a hidden welcome window is dropped (the
  welcome window is also made fresh whenever it is not already open). The next check is
  always logged (`overlay check ok after rebuild`).
- After launch, wake, screen wake and unlock, `WindowHealth` puts a fresh 1×1 window on screen
  (`window check (...) ok` / `FAILED on try N`). If even a new window fails three times, four
  seconds apart, the app restarts itself through `Relauncher` (`open -n ... --args
  --relaunched-at <time>`; never twice within 120 s, and the new copy starts quietly).

The menu-bar item cannot be checked directly: on macOS 26 its window number is outside the
window server's 32-bit range (`menu-bar item check` in the log). Every AppKit window number
goes through `WindowNumbers.windowID`, because converting such a number with `CGWindowID(_:)`
stops the app. Test flags: `--simulate-stale-overlay` runs the stale-× recovery 3 s after
launch, and `--simulate-broken` makes every fresh-window check fail, to test the restart.
