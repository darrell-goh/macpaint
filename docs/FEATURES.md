# Feature Matrix

This matrix documents the current local Paint-style scope. It is intentionally honest about areas that are approximated or out of scope.

## Implemented

### File

- New
- Open
- Save
- Save As
- Export
- Page Setup
- Print
- Unsaved-change warning on close, quit, New, and Open

Supported image formats:

- PNG
- JPEG/JPG
- BMP
- GIF
- TIFF/TIF

Project format:

- `.paintproj` package with `manifest.json` and per-layer PNG files

### Canvas And Image Operations

- Image resize
- Skew
- Canvas resize through image properties
- Canvas resize handles
- Crop to selection
- Rotate right, rotate left, rotate 180
- Flip horizontal and vertical
- Transparent background mode
- Background color mode

### Tools

- Pencil
- Brush
- Eraser
- Fill
- Color picker
- Text
- Magnifier
- Rectangular selection
- Free-form selection
- Line
- Curve
- Rectangle
- Rounded rectangle
- Oval
- Polygon
- Triangle
- Right triangle
- Diamond
- Pentagon
- Hexagon
- Arrows
- 4-point star
- 5-point star
- Callout
- Heart
- Lightning

### Tool Settings

- Color 1 and Color 2
- Color palette and edit color entry point
- Stroke width
- Brush kind
- Brush opacity
- Fill tolerance
- Outline mode
- Fill mode
- Text font, size, bold, italic, underline, alignment, and opaque/transparent text background

### Selection And Clipboard

- Select all
- Rectangular selection
- Free-form selection mask
- Move selection
- Resize selection
- Delete selection
- Cut
- Copy active layer selection
- Copy visible layers
- Paste from pasteboard as floating selection
- Paste from file
- Transparent selection mode
- Context menu for common selection commands

### Layers

- Add layer
- Duplicate layer
- Delete layer
- Rename layer
- Reorder layer up/down
- Hide/show layer
- Merge down
- Active layer selection
- Layer opacity in the model/project format

### View

- Zoom in/out
- Actual size
- Fit to window
- Zoom slider
- Gridlines at high zoom
- Rulers
- Status bar with size, coordinates, zoom, selection size, and modified state
- Toolbar visibility toggle

## Known Limitations

- The app is not a byte-for-byte clone of Microsoft Paint and does not use Microsoft private formats.
- `.paintproj` is local to this project and is not Microsoft `.paint` compatibility.
- Polygon currently renders as a deterministic regular polygon path rather than a multi-click arbitrary polygon editor.
- Curve currently renders a deterministic Bezier path rather than the exact multi-step Windows Paint curve editing flow.
- The toolbar is AppKit-native and Paint-inspired. It is not a copied Windows ribbon.
- Release DMGs are ad-hoc signed by default. Developer ID signing and notarization are documented but not automated.
- Online and AI features are out of scope: Image Creator, Cocreator, Object Select, generative fill/erase, background removal, and other service-backed features.

## Regression Rules

When fixing a user-visible bug, add a test at the closest stable seam:

- Pixel or document behavior - `Tests/PaintCoreTests`.
- Release packaging behavior - `scripts/package_dmg.sh`, workflow validation, or manual release checklist.
- AppKit-only behavior - live QA evidence until a UI automation seam exists.
