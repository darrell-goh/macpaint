# Changelog

## Unreleased

- Hardened GitHub Actions by pinning official Node 24-compatible actions to immutable commits, disabling persisted checkout credentials, validating release tags, and adding Dependabot coverage for workflow updates.
- Removed the static release checksum from the README so rebuilt release assets cannot leave stale consumer documentation.
- Expanded production documentation and maintenance runbooks.
- Split the public consumer README from contributor/developer documentation.
- Added MIT license and public logo asset.
- Added Makefile targets for test, build, package, and verification.
- Hardened icon generation so it does not depend on the caller's working directory.
- Updated bundle metadata to a production reverse-DNS identifier and full semantic version string.

## v1.0.0

- Released native macOS Paint app with local Windows Paint-style editing workflow.
- Added AppKit app bundle, icon, menus, toolbar, canvas, layers panel, dialogs, and status bar.
- Added pixel engine with top-left coordinate system, layers, selections, fill, drawing tools, shapes, transforms, image import/export, project files, and undo/redo.
- Added CI and release workflows that build, validate, package, checksum, and publish DMGs.
- Verified public release DMG and checksum after download.
