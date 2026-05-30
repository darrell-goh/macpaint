<p align="center">
  <img src="docs/assets/logo.svg" width="128" height="128" alt="Paint for macOS logo">
</p>

# Paint for macOS

Paint is a simple native drawing app for macOS. It brings the familiar local Paint-style workflow to the Mac: open an image, draw, fill, select, crop, resize, add text, use shapes, work with layers, and save or export common image formats.

Paint is local-first and does not use online services or AI features.

This project is not affiliated with Microsoft. It does not use Microsoft artwork, icons, services, or private file formats.

## Download

Download the latest release:

[Paint v1.0.0](https://github.com/darrell-goh/macpaint/releases/tag/v1.0.0)

Choose:

- `Paint-v1.0.0.dmg` - the Mac app installer image
- `Paint-v1.0.0.dmg.sha256` - optional checksum file

## Install

1. Download `Paint-v1.0.0.dmg`.
2. Double-click the DMG file.
3. Drag `Paint.app` into `Applications`.
4. Open Paint from Applications, Launchpad, Spotlight, or Finder.

If macOS blocks the app because it was downloaded from the internet, Control-click `Paint.app`, choose `Open`, then confirm. Current releases are ad-hoc signed but not notarized.

## Requirements

- macOS 12.0 or newer
- Apple Silicon Mac for the current release build

## What You Can Do

- Create a new canvas or open an existing image.
- Draw with pencil, brush, eraser, fill, color picker, text, magnifier, and shape tools.
- Use rectangles, rounded rectangles, ovals, polygons, triangles, arrows, stars, callouts, hearts, and lightning shapes.
- Select, cut, copy, paste, move, resize, delete, and crop selections.
- Work with layers: add, duplicate, delete, rename, reorder, hide/show, and merge down.
- Resize, skew, rotate, flip, crop, and adjust image properties.
- Zoom, fit to window, show rulers, and show gridlines.
- Save Paint project files or export regular image files.

## Supported Files

Paint can open and export:

- PNG
- JPEG/JPG
- BMP
- GIF
- TIFF/TIF

Paint projects save as `.paintproj` packages. These preserve layers and canvas metadata for later editing. `.paintproj` is Paint for macOS's own project format and is not Microsoft `.paint` compatibility.

## Verify A Download

Verification is optional, but useful if you want to confirm the DMG matches the published release.

After downloading both files to the same folder:

```sh
shasum -a 256 -c Paint-v1.0.0.dmg.sha256
```

Expected result:

```text
Paint-v1.0.0.dmg: OK
```

The v1.0.0 DMG SHA-256 is:

```text
9637bdbf0b926d4b5405e027ed81843d3ad0e294eae76e344d7bc8b018036b21
```

## Privacy

Paint is a local desktop app. It has no network feature surface and does not send your images or project files anywhere.

## Developers

Development documentation lives outside the consumer README:

- [Developer Guide](docs/DEVELOPMENT.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Feature Matrix](docs/FEATURES.md)
- [QA Plan](docs/QA.md)
- [Release Runbook](docs/RELEASE.md)
- [Contributing](CONTRIBUTING.md)

## License

Paint is available under the [MIT License](LICENSE).
