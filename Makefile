.DEFAULT_GOAL := app
APP = .build/Scapes.app
CONFIG ?= release
ARCH := $(shell uname -m)

.PHONY: bundle app run check zip universal release
bundle:
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Resources/Info.plist $(APP)/Contents/
	cp Resources/Scapes.icns $(APP)/Contents/Resources/
	@bash Scripts/configure-key.sh $(APP)

app: bundle
	swift build -c $(CONFIG)
	cp .build/$(CONFIG)/Scapes $(APP)/Contents/MacOS/
	codesign --force --sign - $(APP)
	codesign --verify --strict $(APP)

run: app
	open $(APP)

check:
	mkdir -p .build
	swiftc -target $(ARCH)-apple-macosx14.0 Sources/Scapes/Photo.swift Sources/Scapes/Preferences.swift Sources/Scapes/Wallpaper.swift Tests/Checks.swift -o .build/checks
	.build/checks

zip: app
	ditto -c -k --keepParent $(APP) .build/Scapes-$(ARCH).zip

universal: bundle
	swift build -c $(CONFIG) --arch arm64
	swift build -c $(CONFIG) --arch x86_64
	lipo -create .build/arm64-apple-macosx/$(CONFIG)/Scapes .build/x86_64-apple-macosx/$(CONFIG)/Scapes -output $(APP)/Contents/MacOS/Scapes
	lipo $(APP)/Contents/MacOS/Scapes -verify_arch arm64 x86_64
	codesign --force --sign - $(APP)
	codesign --verify --strict --all-architectures $(APP)
	ditto -c -k --keepParent $(APP) .build/Scapes-universal.zip
	unzip -tq .build/Scapes-universal.zip

release: universal
	bash Scripts/package-release.sh $(APP) .build
