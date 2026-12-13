# MacTool

macOS **menu-bar** utility. First feature: **Cursor Movement** — schedules tiny (1px) synthetic cursor movements via Accessibility APIs.

**Download:** [GitHub Releases](https://github.com/abappdev/MacTool/releases) · **Current:** v1.0.2  
**Bundle ID:** `in.abappdev.MacTool`

## Install (release build)

1. Download `MacTool-1.0.2.dmg` from [Releases](https://github.com/abappdev/MacTool/releases/latest)
2. Open the disk image → drag **MacTool** to **Applications**
3. Eject the DMG, open MacTool from Applications (right-click → **Open** if Gatekeeper warns)
4. Grant **Accessibility** when enabling Cursor Movement (Settings → Permissions)

```bash
codesign -dv --verbose=4 /Applications/MacTool.app
spctl --assess --type execute /Applications/MacTool.app
```

## Requirements

- macOS 13+
- Xcode 15+ (to build from source)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to regenerate `MacTool.xcodeproj` from `project.yml`

## Open & run (debug)

```bash
./run.sh
```

The script quits any running MacTool instance, builds and signs a Debug copy, then replaces and launches `/Applications/MacTool.app`. It shares the release script’s `APPLE_TEAM_ID` and `APPLE_SIGN_IDENTITY` settings. If no identity is set, it looks for a Developer ID Application identity for that team in your keychain. Use the same Developer ID across builds so macOS can recognize MacTool when checking permissions.

For an ad-hoc test in a separate folder, run `APPLE_SIGN_IDENTITY=- MACTOOL_INSTALL_DIR=/path/to/folder ./run.sh`. The folder must already exist. macOS may require you to grant Accessibility again with ad-hoc signing.

Click the MacTool icon in the menu bar to open MacTool. The panel shows a countdown ring that resets each time Cursor Movement runs.

## Menu bar panel

The panel opens from the pointer-and-click icon in the menu bar.

- **MacTool** has a Settings shortcut and a Quit button.
- **Keyboard** toggles click sounds and selects or previews Red, Blue, and Brown switches.
- **Mouse** toggles click sounds and sets the cursor movement interval.
- **Not.ch** shows or hides the notch on the displays selected in Settings.

## Settings window

- **General** controls whether MacTool opens at login.
- **Mouse** contains optional click sounds and a sound preview, followed by the cursor simulation interval and status.
- **Keyboard** plays optional Red, Blue, or Brown switch sounds. Preview the selected sound and use Semi-silent for a softer click.
- **Not.ch** adds a simulated notch to one, all, or selected displays. Choose a style and preview Cut, Copy, Paste, Shift, and Caps Lock effects. Shift animates while held, and Caps Lock animates while on. Metal effects require macOS 14 or later. See the [Not.ch shader design guidelines](docs/notch-shader-design.md).
- **Permissions** shows Accessibility access and opens the corresponding System Settings panes.

## Permissions (TCC)

| Permission | Required? | Why |
|---|---|---|
| **Accessibility** | For Cursor Movement, system-wide Not.ch animations, and keyboard sounds | Enables synthetic cursor moves and key press detection across apps |
| **Input Monitoring** | Optional | Keyboard sounds respond to key presses without reading typed characters |
| **Login Items** | Optional | Open at Login via `SMAppService` |

## Release (Developer ID DMG)

Credentials live in your shell env (not in the repo). See [`scripts/env.example`](scripts/env.example) and [`docs/release.md`](docs/release.md).

```bash
# after APPLE_TEAM_ID + APPLE_SIGN_IDENTITY in ~/.zshrc
./scripts/release.sh                 # notarized DMG + GitHub Release
./scripts/release.sh --skip-notarize # signed DMG + GitHub Release
```


> Prefer GitHub Releases / Developer ID over the Mac App Store: App Sandbox blocks synthetic input that affects other apps.

## Tests

```bash
xcodebuild -scheme MacTool -destination 'platform=macOS' test
```

## License

Copyright © 2026. All rights reserved.
