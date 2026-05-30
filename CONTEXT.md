# Project Context

This file defines the shared vocabulary for the project. Keep these terms stable in issues, docs, tests, and code comments.

## Product

Paint is a local-first macOS desktop editor modeled after the familiar local workflow of Windows Paint. It is implemented with AppKit and Swift Package Manager.

The app deliberately excludes online, AI, and Microsoft-service features. It also avoids Microsoft-owned artwork and private file formats.

## Domain Terms

- Canvas - the editable rectangular pixel area. Canvas coordinates use a top-left origin.
- Pixel buffer - the RGBA backing store for one layer or image payload.
- Layer - a named pixel buffer with visibility and opacity.
- Composite - the visible flattened result of background, visible layers, and any floating selection.
- Selection - a rectangular or free-form mask over canvas pixels.
- Floating selection - a pasted or transformed selection that is visible and movable before commit.
- Tool settings - active tool, colors, brush, stroke width, opacity, fill tolerance, outline, fill, and text settings.
- Project file - a `.paintproj` package containing `manifest.json` and per-layer PNG files.
- Image export - a flattened or alpha-preserving image file written through macOS codecs.
- Release DMG - a signed app bundle staged into an Apple disk image with a portable SHA-256 checksum.

## Invariants

- Canvas coordinates are top-left-origin everywhere: drawing, display, import, paste, crop, resize, rotate, flip, selection, and tests.
- `PaintCore` owns document behavior and pixel semantics. `PaintApp` owns AppKit menus, dialogs, windows, and event handling.
- PNG and TIFF preserve alpha when the canvas background is hidden. JPEG, BMP, and GIF flatten against the visible background or white.
- The app icon must remain original. Do not copy Microsoft Paint assets.
- Release assets must pass both `hdiutil verify` and `shasum -a 256 -c`.
