# MacTool overview

**Path:** `/Users/ab/Documents/DevStudio/MacTool`  
**Repo:** https://github.com/abappdev/MacTool · **Release:** v1.0.2  
**Kind:** macOS menu-bar (`LSUIElement`) utility — **Cursor Movement**.

## What it does

Posts tiny **1px** synthetic cursor movements on a chosen interval. Accessibility is required for posting mouse events.

The tray icon is the SF Symbol `cursorarrow.click.2` with a countdown ring that fills over the selected interval, then resets when the nudge fires. Off shows the symbol with no ring.

## Tray menu

- **Cursor Movement** → Off · 30 sec · 1 · 2 · 5 · 10 min (persisted)
- **Settings…** → sidebar with **Cursor Movement** and **Permissions**
- **Open at Login**
- **Quit**

## How to run

```bash
open /Users/ab/Documents/DevStudio/MacTool/MacTool.xcodeproj
```

Run the **MacTool** scheme. No Dock icon — use the menu-bar icon.

## Permissions to expect

1. **Accessibility** (required) — first time you pick an interval or tap Request Access.
2. **Login Items** (optional) — when enabling Open at Login.
3. **Input Monitoring** — not required by MacTool; mentioned for IT policy only.

## Facts

1. Bundle ID is `in.abappdev.MacTool` (test target: `in.abappdev.MacToolTests`).
2. Menu bar uses system SF Symbol `cursorarrow.click.2` (no custom tray artwork). Finder/About App Icon is the teal cursor mark in `AppIcon.appiconset`.
3. Remote is `origin` → https://github.com/abappdev/MacTool. Releases are Developer ID DMGs on GitHub Releases (current: v1.0.2). Marketing version lives in `project.yml` (`MARKETING_VERSION`).

## Docs in repo

- [README.md](../README.md) — build / run / TCC
- [architecture.md](architecture.md) — modules, entitlements, App Store notes
- [release.md](release.md) — Developer ID, notarization, GitHub Release

## Open questions

1. Confirm whether a larger nudge or a click is needed in locked-screen scenarios (current design: 1px move only).
