# Contributing

Start with the [Developer Guide](docs/DEVELOPMENT.md) for setup, commands, build outputs, and CI/CD details.

## Development Rules

- Keep `PaintCore` behavior testable without launching AppKit.
- Preserve the top-left-origin canvas invariant.
- Add or update tests for drawing, fill, selection, transform, import/export, project, or history changes.
- Keep generated build outputs out of Git.
- Do not add Microsoft-owned assets, icons, screenshots, or private formats.
- Prefer AppKit-native controls for the macOS shell and keep Paint-specific behavior in `PaintCore`.

## Local Checks

Before opening a pull request:

```sh
make test
make build
make verify-app
VERSION=local make package
DMG_PATH=dist/Paint-local.dmg make verify-dmg
```

For UI-impacting changes, also run the live smoke checks in [docs/QA.md](docs/QA.md).

## Commit Style

Use short imperative commit messages:

```text
Fix paste orientation
Add project round-trip tests
Document release verification
```

## Pull Request Checklist

- Tests pass locally.
- CI passes.
- User-visible behavior is documented.
- Release scripts or workflows are updated when packaging behavior changes.
- Screenshots or manual QA notes are included for AppKit UI changes.
