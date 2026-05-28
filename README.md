# Paint

A native macOS Paint app focused on Windows 11 Paint's local, non-AI editing workflow.

## Build

```sh
./build.sh
```

The app bundle is created at `dist/Paint.app`.

## Test

```sh
SWIFT_MODULE_CACHE_PATH=build/ModuleCache CLANG_MODULE_CACHE_PATH=build/ModuleCache swift test --disable-sandbox --scratch-path build/spm-test --cache-path build/spm-cache
```

## Install

Copy `dist/Paint.app` into `/Applications`.
