# QA Plan

QA has three layers: unit tests, package verification, and live app checks. A release is not ready unless all three are green.

## Automated Tests

Run:

```sh
make test
```

Coverage areas currently include:

- Top-left canvas coordinates
- Display orientation in flipped AppKit contexts
- PNG import orientation
- PixelBuffer to NSImage round trip
- Fill tolerance
- Crop to selection
- Resize image and canvas
- Rotate and flip
- Selection transforms
- Layer compositing and alpha
- Brush kind output differences
- Transparent floating selections
- Free-form selection mask copy
- Text attributes
- Image export formats
- PNG alpha preservation and JPEG flattening
- Project save/load
- Undo/redo
- Document modified state

## Bundle Verification

Run:

```sh
make build
make verify-app
```

This verifies:

- `dist/Paint.app` exists.
- `Info.plist` is valid.
- The binary is present.
- The app icon is present.
- The bundle satisfies codesign verification.

## DMG Verification

Run:

```sh
VERSION=local make package
DMG_PATH=dist/Paint-local.dmg make verify-dmg
```

This verifies:

- DMG exists.
- Portable checksum exists.
- `hdiutil verify` passes.
- `shasum -a 256 -c` passes from the DMG directory.

## Live App Smoke Test

Before a release:

1. Launch `dist/Paint.app`.
2. Confirm the toolbar is left aligned and visible.
3. Draw in the top half of the canvas and confirm pixels appear under the cursor, not mirrored.
4. Paste a red-over-blue fixture and confirm the pasted image is not flipped.
5. Open Resize and Skew and confirm all fields render.
6. Create a selection, crop, and confirm the canvas size changes.
7. Drag canvas resize handles and confirm dimensions update.
8. Save a `.paintproj`, reopen it, and confirm layers/background remain correct.
9. Export PNG and JPEG and confirm PNG alpha behavior and JPEG flattening.
10. Make an unsaved edit and quit. Confirm the Save / Don't Save / Cancel warning appears.
11. Mount the release DMG, launch `Paint.app` from the mounted volume, and confirm it opens.
12. Install the release app into `~/Applications/Paint.app` and verify codesign.

## CI Requirements

The CI workflow must pass on `main` before creating or moving a release tag.

The release workflow must pass for the tag before the release is considered published.

After publication, download the public release assets and run:

```sh
cd /tmp/paint-release-v1
hdiutil verify Paint-v1.0.0.dmg
shasum -a 256 -c Paint-v1.0.0.dmg.sha256
```
