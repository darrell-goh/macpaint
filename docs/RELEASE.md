# Release Runbook

This project publishes macOS DMGs through GitHub Actions.

## Release Principles

- Release only from a clean working tree.
- Release only from a CI-passing commit on `main`.
- Release tags use SemVer-style names such as `v1.0.0`.
- The release DMG and checksum must be verified both in the workflow and after downloading from GitHub.
- Do not copy Microsoft-owned assets into the release.

## Local Preflight

```sh
git status --short
make test
make build
make verify-app
VERSION=local make package
DMG_PATH=dist/Paint-local.dmg make verify-dmg
```

Optional live launch:

```sh
open dist/Paint.app
```

## Tagging

Create a release tag only after CI passes on `main`:

```sh
git tag -a v1.0.0 -m "Paint v1.0.0"
git push macpaint v1.0.0
```

The Release workflow will build and upload:

- `Paint-v1.0.0.dmg`
- `Paint-v1.0.0.dmg.sha256`

## Manual Release Workflow

The Release workflow can also be run manually with a tag input. This is useful when replacing assets for an existing tag after fixing release infrastructure.

If a just-created tag has to be moved before anybody consumes it, update the release metadata after the replacement assets publish:

```sh
gh release edit v1.0.0 \
  --repo darrell-goh/macpaint \
  --target "$(git rev-list -n 1 v1.0.0)"
```

## Post-Publish Verification

```sh
mkdir -p /tmp/paint-release-v1
gh release download v1.0.0 \
  --repo darrell-goh/macpaint \
  --dir /tmp/paint-release-v1 \
  --pattern 'Paint-v1.0.0.dmg*' \
  --clobber

cd /tmp/paint-release-v1
hdiutil verify Paint-v1.0.0.dmg
shasum -a 256 -c Paint-v1.0.0.dmg.sha256
```

Mount and verify the app:

```sh
mkdir -p /tmp/PaintReleaseV1Mount
hdiutil attach /tmp/paint-release-v1/Paint-v1.0.0.dmg \
  -mountpoint /tmp/PaintReleaseV1Mount \
  -nobrowse

codesign --verify --deep --strict --verbose=2 /tmp/PaintReleaseV1Mount/Paint.app
plutil -lint /tmp/PaintReleaseV1Mount/Paint.app/Contents/Info.plist
open -n /tmp/PaintReleaseV1Mount/Paint.app
hdiutil detach /tmp/PaintReleaseV1Mount
```

## Signing And Notarization

The default local scripts use ad-hoc signing:

```sh
codesign --force --deep --sign - Paint.app
```

For broader production distribution, use a Developer ID Application certificate:

```sh
CODESIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
VERSION=v1.0.0 \
./scripts/package_dmg.sh
```

Notarization is not automated yet. A production notarization pipeline should:

1. Sign the app with hardened runtime entitlements where needed.
2. Create the DMG.
3. Submit the DMG with `xcrun notarytool`.
4. Staple the notarization ticket.
5. Re-run `hdiutil verify`, `spctl`, and checksum verification.

## Troubleshooting

- If `shasum -c` fails after download, inspect the checksum file. It must contain the DMG basename, not an absolute CI runner path.
- If CI fails with Swift module cache errors locally, run through `make test` so cache paths stay inside the repo.
- If the app opens with stale behavior, rebuild with `make clean build`.
