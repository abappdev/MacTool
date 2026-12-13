# Releasing MacTool

Distributed via **Developer ID** + **DMG** on GitHub Releases (not the Mac App Store).

## Credentials (bashrc / zshrc)

List signing identities on this Mac:

```bash
security find-identity -v -p codesigning
```

Permanent one-liner (zsh) — shared across apps:

```bash
grep -q 'APPLE_TEAM_ID' ~/.zshrc 2>/dev/null || cat >> ~/.zshrc <<'EOF'

# Shared Developer ID (common across apps)
export APPLE_TEAM_ID="44GWMTNP57"
export APPLE_SIGN_IDENTITY="Developer ID Application: Abhishek Bhalerao (44GWMTNP57)"
EOF
source ~/.zshrc
```

Notary profile is **hardcoded** as `MacTool` in `scripts/release.sh` (Keychain). Template: [`scripts/env.example`](../scripts/env.example)

### One-time notarization profile (Keychain)

```bash
xcrun notarytool store-credentials "MacTool" \
  --apple-id "you@example.com" \
  --team-id "$APPLE_TEAM_ID" \
  --password
```

## Single release command

```bash
cd /path/to/MacTool
./scripts/release.sh                 # DMG + notarize + GitHub (needs notary profile)
./scripts/release.sh --skip-notarize # DMG signed only
```

Current marketing version in `project.yml` is **1.1.0** (tag `v1.1.0`, build 2). If `MACTOOL_VERSION` is unset, `scripts/release.sh` still falls back to `1.0.1`, and `MACTOOL_BUILD` falls back to `1`. Set both explicitly for the next release.

Pipeline:

1. Archive Release with Developer ID + Hardened Runtime  
2. Build a **drop-to-Applications** DMG (`create-dmg` uses the checked-in [660 × 400 background](../scripts/dmg-background.png))
3. Sign the DMG  
4. Notarize + staple the DMG (unless `--skip-notarize`)  
5. Tag + GitHub Release uploading `MacTool-<version>.dmg`

### Flags

| Flag | Meaning |
|---|---|
| `--skip-notarize` | Skip Apple notary |
| `--skip-github` | Artifacts only |
| `--dry-run` | Print plan |

### Env vars

| Variable | Required | Notes |
|---|---|---|
| `APPLE_TEAM_ID` | yes | Apple Team ID (bashrc, shared) |
| `APPLE_SIGN_IDENTITY` | yes | Developer ID Application string (bashrc, shared) |
| Notary profile | hardcoded | `MacTool` in `release.sh` |
| `MACTOOL_VERSION` | no | Script fallback `1.0.1`. Current `project.yml` / tag is `1.1.0` — set this for the next release. |
| `MACTOOL_BUILD` | no | Script fallback `1` |

## Install from Releases

1. Download `MacTool-*.dmg`
2. Open → drag **MacTool** to **Applications**
3. Eject → launch from Applications

## Verify

```bash
codesign -dv --verbose=4 /Applications/MacTool.app
spctl --assess --type execute --verbose=4 /Applications/MacTool.app
```
