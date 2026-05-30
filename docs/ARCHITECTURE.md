# Architecture

Paint is split into two Swift targets:

- `PaintCore` - document model, pixel engine, layers, selections, codecs, project packages, shape paths, and undo/redo.
- `PaintApp` - AppKit application shell, menus, window controller, toolbar, dialogs, canvas view, pasteboard integration, and live event handling.

The main architectural seam is between `CanvasModel` and `PaintWindowController`. AppKit code mutates the model through a small set of document operations, while pixel behavior remains testable without launching the app.

## Module Map

### PaintCore

- `Types.swift` - canvas coordinates, rectangles, RGBA colors, tool enums, brush enums, fill and outline enums.
- `PixelBuffer.swift` - RGBA storage, blending, drawing, image conversion, transforms, resizing, crop, skew, and flood fill.
- `CanvasModel.swift` - document-level behavior: layers, selections, tools, drawing, paste, crop, transforms, resize, fill, text, and compositing.
- `PaintLayer.swift` - layer identity, visibility, opacity, name, and pixel buffer.
- `SelectionModel.swift` - rectangular/free-form masks and floating selection state.
- `ToolSettings.swift` - active tool options and text attributes.
- `ShapeFactory.swift` - deterministic Core Graphics paths for shape tools.
- `ImageCodec.swift` - image import/export through AppKit and Uniform Type Identifiers.
- `ProjectFile.swift` - `.paintproj` package save/load.
- `PaintDocument.swift` and `HistoryStack.swift` - file URL, modified state, undo, and redo.
- `ClipboardPayload.swift` - pasteboard image read/write.

### PaintApp

- `main.swift` - AppKit app bootstrap.
- `AppDelegate.swift` - app lifecycle and native menus.
- `PaintWindowController.swift` - main window, toolbar, controls, layer panel, document commands, save/export, close prompts.
- `PaintCanvasView.swift` - canvas display, mouse/key interaction, cursors, selection handles, canvas resize handles, rulers, gridlines.
- `Dialogs.swift` - modal text, resize/skew, properties, and text settings dialogs.

## Coordinate Model

The most important implementation invariant is that all canvas operations use a top-left origin.

The pixel buffer stores rows from top to bottom. AppKit views are flipped where needed, and `CanvasDisplayRenderer` is responsible for drawing images without reintroducing bottom-left Core Graphics assumptions. Tests cover import, display, paste, drawing, resize, crop, rotate, and flip orientation.

When changing anything that touches coordinates, add or update a test in `PaintCoreTests`.

## Data Flow

1. User input enters through `PaintCanvasView`, menu actions, or toolbar controls.
2. `PaintWindowController` pushes an undo snapshot before mutating.
3. `CanvasModel` applies the operation to active layer, selection, or all layers.
4. `PaintCanvasView` redraws the composited buffer.
5. Save/export uses `ProjectFile` or `ImageCodec`.

## File Formats

### `.paintproj`

`.paintproj` is a local package format, not Microsoft `.paint` compatibility.

Package contents:

- `manifest.json` - canvas metadata, background state, active layer, and layer metadata.
- `layer-<index>-<uuid>.png` - one alpha-preserving PNG per layer.

### Image Formats

Image import/export is delegated to macOS image codecs where possible:

- PNG
- JPEG/JPG
- BMP
- GIF
- TIFF/TIF

Alpha behavior is documented in [FEATURES.md](FEATURES.md).

## Deepening Opportunities

These are the main future architecture improvements:

1. Split `PaintWindowController` into smaller modules around document commands, toolbar construction, and layer panel behavior. The current controller is functional but broad.
2. Add a UI automation seam for AppKit smoke tests. Current live QA uses manual/AppleScript checks; deeper automation would improve locality for close prompts, menus, and canvas handles.
3. Make `ProjectFile` version migration explicit before adding a version 2 format.
4. Introduce a release signing adapter for Developer ID and notarization rather than relying on ad-hoc signing in shell scripts.
