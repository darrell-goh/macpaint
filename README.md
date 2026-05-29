# Paint

A native macOS Paint app focused on Windows 11 Paint's local, non-AI editing workflow.

## Build

```sh
./build.sh
```

The app bundle is created at `dist/Paint.app`.

## Package DMG

```sh
VERSION=v1.0.0 ./scripts/package_dmg.sh
```

The installer image and checksum are created in `dist/`.

## Test

```sh
SWIFT_MODULE_CACHE_PATH=build/ModuleCache CLANG_MODULE_CACHE_PATH=build/ModuleCache swift test --disable-sandbox --scratch-path build/spm-test --cache-path build/spm-cache
```

## Install

Copy `dist/Paint.app` into `/Applications`.

## CI/CD

GitHub Actions runs tests, builds `Paint.app`, validates the bundle, creates a DMG, and uploads CI artifacts on pushes and pull requests.

Release DMGs are published through `.github/workflows/release.yml`. Push a version tag such as `v1.0.0`, or run the Release workflow manually with a tag. The workflow uploads `Paint-<tag>.dmg` and its SHA-256 checksum to the GitHub Release.
