SWIFT_CACHE_ENV = SWIFT_MODULE_CACHE_PATH=build/ModuleCache CLANG_MODULE_CACHE_PATH=build/ModuleCache
SWIFT_TEST = $(SWIFT_CACHE_ENV) swift test --disable-sandbox --scratch-path build/spm-test --cache-path build/spm-cache
VERSION ?= local
DMG_PATH ?= dist/Paint-$(VERSION).dmg

.PHONY: test build package verify-app verify-dmg clean

test:
	$(SWIFT_TEST)

build:
	$(SWIFT_CACHE_ENV) ./build.sh

package:
	VERSION="$(VERSION)" ./scripts/package_dmg.sh

verify-app:
	test -d dist/Paint.app
	plutil -lint dist/Paint.app/Contents/Info.plist
	codesign --verify --deep --strict --verbose=2 dist/Paint.app
	file dist/Paint.app/Contents/MacOS/Paint
	file dist/Paint.app/Contents/Resources/AppIcon.icns

verify-dmg:
	test -f "$(DMG_PATH)"
	test -f "$(DMG_PATH).sha256"
	hdiutil verify "$(DMG_PATH)"
	cd "$$(dirname "$(DMG_PATH)")" && shasum -a 256 -c "$$(basename "$(DMG_PATH)").sha256"

clean:
	rm -rf build dist .build .swiftpm
