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

The script builds MacTool in Debug, quits the running instance after a successful build, and opens the new app. To run in the Xcode debugger, open `MacTool.xcodeproj`.

Click the pointer icon in the menu bar to open MacTool. The panel shows a countdown ring that resets each time Cursor Movement runs.

## Menu bar panel

Use **Interval** to turn Cursor Movement off or choose how often it runs. The panel shows its current status and links to Permissions when Accessibility needs attention. Open **Settings…** for the main window or use **Quit MacTool** to exit.

## Settings window

- **General** controls whether MacTool opens at login.
- **Cursor Movement** shows the interval and current status.
- **Permissions** shows Accessibility access and opens the corresponding System Settings panes.

## Permissions (TCC)

| Permission | Required? | Why |
|---|---|---|
| **Accessibility** | Yes | Required to post synthetic `CGEvent` mouse events |
| **Input Monitoring** | Optional | MacTool does not monitor input |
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
