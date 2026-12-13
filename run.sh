#!/bin/bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
derived_data="$repo_dir/DerivedData"
app="$derived_data/Build/Products/Debug/MacTool.app"
install_dir="${MACTOOL_INSTALL_DIR:-/Applications}"
bundle_id="in.abappdev.MacTool"
team_id="${APPLE_TEAM_ID:-44GWMTNP57}"

# Use the standard Xcode installation when the active tools are CLI-only.
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p 2>/dev/null || true)" != */Contents/Developer ]]; then
    if [[ -x /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild ]]; then
        export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    fi
fi

# Resolve the release certificate name to a valid fingerprint. Renewed certificates
# can share a name with older certificates that no longer have a private key.
requested_identity="${APPLE_SIGN_IDENTITY:-}"
if [[ "$requested_identity" == "-" ]]; then
    signing_identity="-"
    echo "Using ad-hoc signing. macOS may ask for Accessibility access again." >&2
else
    signing_identity="$(security find-identity -v -p codesigning | awk -F '"' \
        -v team="$team_id" -v requested="$requested_identity" '
        NF > 1 {
            split($1, fields, " ")
            fingerprint = fields[2]
            if (requested != "")
                matches = ($2 == requested || fingerprint == toupper(requested))
            else
                matches = ($2 ~ /^Developer ID Application: / && index($2, "(" team ")"))
            if (matches && !found) { print fingerprint; found = 1 }
        }
    ')"
    if [[ -z "$signing_identity" ]]; then
        echo "No matching signing identity with a private key found for MacTool." >&2
        echo "Run security find-identity -v -p codesigning, or use APPLE_SIGN_IDENTITY=- for ad-hoc testing." >&2
        exit 1
    fi
fi

if [[ ! -d "$install_dir" || ! -w "$install_dir" ]]; then
    echo "MacTool cannot install into $install_dir. Use a writable Applications folder." >&2
    exit 1
fi
install_dir="$(cd -- "$install_dir" && pwd -P)"
installed_app="$install_dir/MacTool.app"

if [[ -e "$installed_app" || -L "$installed_app" ]]; then
    if [[ -L "$installed_app" ]] || [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
        "$installed_app/Contents/Info.plist" 2>/dev/null)" != "$bundle_id" ]]; then
        echo "The existing $installed_app is not a MacTool app bundle." >&2
        exit 1
    fi
fi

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

xcodebuild \
    -project "$repo_dir/MacTool.xcodeproj" \
    -scheme MacTool \
    -configuration Debug \
    -destination 'platform=macOS' \
    -derivedDataPath "$derived_data" \
    DEVELOPMENT_TEAM="$team_id" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$signing_identity" \
    build

codesign --verify --deep --strict "$app"

echo "Installing $installed_app"
staging_dir="$(mktemp -d "$install_dir/.MacTool-install.XXXXXX")"
trap 'rm -rf -- "$staging_dir"' EXIT
staged_app="$staging_dir/MacTool.app"
ditto "$app" "$staged_app"
codesign --verify --deep --strict "$staged_app"

# Swap bundles on the same filesystem so a failed install leaves the old bundle in place.
if [[ -e "$installed_app" ]]; then
    xcrun swift - "$staged_app" "$installed_app" <<'SWIFT'
import Darwin

let args = CommandLine.arguments
if renameatx_np(AT_FDCWD, args[1], AT_FDCWD, args[2], UInt32(RENAME_SWAP)) != 0 {
    perror("Could not replace the installed MacTool")
    exit(EXIT_FAILURE)
}
SWIFT
else
    mv "$staged_app" "$installed_app"
fi

echo "Launching $installed_app"
open "$installed_app"
