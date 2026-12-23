BUILD = .build
BUNDLE = $(BUILD)/MacDefaultApps.app
CORE = Sources/Catalog.swift Sources/Types.swift Sources/Model.swift
SOURCES = $(CORE) Sources/App.swift Sources/UI.swift Sources/Sheets.swift
COMPILE = /bin/bash Tools/compile.sh

.PHONY: build test clean
build: $(BUILD)/MacDefaultApps $(BUILD)/Manager.icns Resources/Info.plist
	mkdir -p $(BUNDLE)/Contents/MacOS $(BUNDLE)/Contents/Resources
	cp $(BUILD)/MacDefaultApps $(BUNDLE)/Contents/MacOS/
	cp $(BUILD)/Manager.icns $(BUNDLE)/Contents/Resources/
	cp Resources/Info.plist $(BUNDLE)/Contents/
	plutil -lint $(BUNDLE)/Contents/Info.plist
	codesign --force --sign - $(BUNDLE)
	codesign --verify --strict $(BUNDLE)

$(BUILD)/MacDefaultApps: $(SOURCES) Tools/compile.sh Makefile
	mkdir -p $(BUILD)
	$(COMPILE) -O $(SOURCES) -o $@

$(BUILD)/Manager.icns: Tools/DrawIcon.m Makefile
	mkdir -p $(BUILD)/Manager.iconset
	xcrun clang -fobjc-arc -framework AppKit Tools/DrawIcon.m -o $(BUILD)/DrawIcon
	cd $(BUILD) && ./DrawIcon && iconutil -c icns Manager.iconset

test: $(BUILD)/Tests
	$(BUILD)/Tests

$(BUILD)/Tests: $(CORE) Tests/Tests.swift Tools/compile.sh Makefile
	mkdir -p $(BUILD)
	$(COMPILE) $(CORE) Tests/Tests.swift -o $@

clean:
	rm -rf .build
