APP_NAME := KeyboardLightMenu
BUILD_DIR := build
APP_DIR := $(BUILD_DIR)/$(APP_NAME).app
MACOS_DIR := $(APP_DIR)/Contents/MacOS
RESOURCES_DIR := $(APP_DIR)/Contents/Resources
DMG_STAGING_DIR := $(BUILD_DIR)/dmg
DMG := $(BUILD_DIR)/$(APP_NAME).dmg
SOURCES := $(wildcard Sources/*.m)
ICON := $(RESOURCES_DIR)/AppIcon.icns

.PHONY: all clean run install-user dmg

all: $(MACOS_DIR)/$(APP_NAME) $(ICON)

$(MACOS_DIR)/$(APP_NAME): $(SOURCES) Info.plist $(ICON)
	mkdir -p "$(MACOS_DIR)"
	cp Info.plist "$(APP_DIR)/Contents/Info.plist"
	clang -fobjc-arc -Wall -Wextra -Wno-unused-parameter \
		-framework Cocoa \
		-o "$@" $(SOURCES)
	codesign --force --sign - "$(APP_DIR)"

$(ICON): Tools/IconMaker.m
	mkdir -p "$(RESOURCES_DIR)"
	clang -fobjc-arc -Wall -Wextra -framework Cocoa -o "$(BUILD_DIR)/IconMaker" Tools/IconMaker.m
	"$(BUILD_DIR)/IconMaker" "$(BUILD_DIR)/AppIcon.iconset"
	iconutil -c icns "$(BUILD_DIR)/AppIcon.iconset" -o "$(ICON)"

run: all
	open "$(APP_DIR)"

install-user: all
	mkdir -p "$(HOME)/Applications"
	rm -rf "$(HOME)/Applications/$(APP_NAME).app"
	cp -R "$(APP_DIR)" "$(HOME)/Applications/$(APP_NAME).app"
	/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$(HOME)/Applications/$(APP_NAME).app"

dmg: all
	rm -rf "$(DMG_STAGING_DIR)" "$(DMG)"
	mkdir -p "$(DMG_STAGING_DIR)"
	cp -R "$(APP_DIR)" "$(DMG_STAGING_DIR)/$(APP_NAME).app"
	ln -s /Applications "$(DMG_STAGING_DIR)/Applications"
	cp "Packaging/README - Install.txt" "$(DMG_STAGING_DIR)/README - Install.txt"
	hdiutil create -volname "$(APP_NAME)" -srcfolder "$(DMG_STAGING_DIR)" -ov -format UDZO "$(DMG)"

clean:
	rm -rf "$(BUILD_DIR)"
