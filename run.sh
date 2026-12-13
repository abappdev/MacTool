#!/bin/bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
derived_data="$repo_dir/DerivedData"
app="$derived_data/Build/Products/Debug/MacTool.app"

# Use the standard Xcode installation when the active tools are CLI-only.
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p 2>/dev/null || true)" != */Contents/Developer ]]; then
    if [[ -x /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild ]]; then
        export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    fi
fi

xcodebuild \
    -project "$repo_dir/MacTool.xcodeproj" \
    -scheme MacTool \
    -configuration Debug \
    -destination 'platform=macOS' \
    -derivedDataPath "$derived_data" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- \
    build

bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")"

echo "Stopping any running MacTool instances…"
xcrun swift - "$bundle_id" <<'SWIFT'
import AppKit

let bundleID = CommandLine.arguments[1]
let instances = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
for instance in instances where !instance.isTerminated {
    instance.terminate()
}

func waitForExit(seconds: TimeInterval) -> Bool {
    let deadline = ProcessInfo.processInfo.systemUptime + seconds
    while instances.contains(where: { !$0.isTerminated }) {
        guard ProcessInfo.processInfo.systemUptime < deadline else { return false }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    return true
}

if !waitForExit(seconds: 3) {
    for instance in instances where !instance.isTerminated {
        instance.forceTerminate()
    }
    guard waitForExit(seconds: 3) else {
        FileHandle.standardError.write(Data("Could not stop MacTool. Close it and rerun the script.\n".utf8))
        exit(EXIT_FAILURE)
    }
}
SWIFT

echo "Launching $app"
open "$app"
