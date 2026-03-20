#!/bin/bash
# Build BorgControl menu bar app
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="BorgControl"
BUILD_DIR="$SCRIPT_DIR/build"
APP_DIR="$BUILD_DIR/$APP_NAME.app/Contents"
AVATAR="$SCRIPT_DIR/../avatar.jpg"

echo "🔲 Building $APP_NAME..."

# Clean previous build
rm -rf "$BUILD_DIR"

# Create app bundle structure
mkdir -p "$APP_DIR/MacOS"
mkdir -p "$APP_DIR/Resources"

# Generate app icon from avatar.jpg
if [ -f "$AVATAR" ]; then
    echo "🔲 Generating app icon from avatar..."
    ICONSET="$BUILD_DIR/AppIcon.iconset"
    mkdir -p "$ICONSET"
    
    # Convert JPEG to PNG and crop to square (center crop)
    sips -s format png "$AVATAR" --out "$BUILD_DIR/avatar_raw.png" >/dev/null 2>&1
    # Get dimensions and crop to square from center
    W=$(sips -g pixelWidth "$BUILD_DIR/avatar_raw.png" | tail -1 | awk '{print $2}')
    H=$(sips -g pixelHeight "$BUILD_DIR/avatar_raw.png" | tail -1 | awk '{print $2}')
    if [ "$W" -lt "$H" ]; then
        OFFSET=$(( (H - W) / 2 ))
        sips -c "$W" "$W" --cropOffset "$OFFSET" 0 "$BUILD_DIR/avatar_raw.png" --out "$BUILD_DIR/avatar.png" >/dev/null 2>&1
    elif [ "$H" -lt "$W" ]; then
        OFFSET=$(( (W - H) / 2 ))
        sips -c "$H" "$H" --cropOffset 0 "$OFFSET" "$BUILD_DIR/avatar_raw.png" --out "$BUILD_DIR/avatar.png" >/dev/null 2>&1
    else
        cp "$BUILD_DIR/avatar_raw.png" "$BUILD_DIR/avatar.png"
    fi
    rm -f "$BUILD_DIR/avatar_raw.png"
    AVATAR_PNG="$BUILD_DIR/avatar.png"
    
    for SIZE in 16 32 128 256 512; do
        sips -z $SIZE $SIZE "$AVATAR_PNG" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null 2>&1
    done
    sips -z 32 32 "$AVATAR_PNG" --out "$ICONSET/icon_16x16@2x.png" >/dev/null 2>&1
    sips -z 64 64 "$AVATAR_PNG" --out "$ICONSET/icon_32x32@2x.png" >/dev/null 2>&1
    sips -z 256 256 "$AVATAR_PNG" --out "$ICONSET/icon_128x128@2x.png" >/dev/null 2>&1
    sips -z 512 512 "$AVATAR_PNG" --out "$ICONSET/icon_256x256@2x.png" >/dev/null 2>&1
    sips -z 1024 1024 "$AVATAR_PNG" --out "$ICONSET/icon_512x512@2x.png" >/dev/null 2>&1
    
    if iconutil -c icns "$ICONSET" -o "$APP_DIR/Resources/AppIcon.icns"; then
        echo "  ✅ App icon created from avatar"
    else
        echo "  ⚠️ iconutil failed for avatar — trying borg cube..."
        # Use borg cube for app icon instead
        BORG_CUBE="$SCRIPT_DIR/borg-cube.png"
        if [ -f "$BORG_CUBE" ]; then
            rm -rf "$ICONSET"
            mkdir -p "$ICONSET"
            sips -s format png "$BORG_CUBE" --out "$BUILD_DIR/cube.png" >/dev/null 2>&1
            # Borg cube is already ~square (1200x1203)
            sips -z 1024 1024 "$BUILD_DIR/cube.png" --out "$BUILD_DIR/cube_sq.png" >/dev/null 2>&1
            for SIZE in 16 32 128 256 512; do
                sips -z $SIZE $SIZE "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null 2>&1
            done
            sips -z 32 32 "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_16x16@2x.png" >/dev/null 2>&1
            sips -z 64 64 "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_32x32@2x.png" >/dev/null 2>&1
            sips -z 256 256 "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_128x128@2x.png" >/dev/null 2>&1
            sips -z 512 512 "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_256x256@2x.png" >/dev/null 2>&1
            sips -z 1024 1024 "$BUILD_DIR/cube_sq.png" --out "$ICONSET/icon_512x512@2x.png" >/dev/null 2>&1
            rm -f "$BUILD_DIR/cube.png" "$BUILD_DIR/cube_sq.png"
            if iconutil -c icns "$ICONSET" -o "$APP_DIR/Resources/AppIcon.icns"; then
                echo "  ✅ App icon created from borg cube"
            else
                echo "  ❌ iconutil failed completely"
            fi
        fi
    fi
    rm -rf "$ICONSET"
    
    # Menu bar icon (small circular avatar)
    sips -z 36 36 "$AVATAR_PNG" --out "$APP_DIR/Resources/MenuBarIcon.png" >/dev/null 2>&1
    echo "  ✅ Menu bar icon created"
    
    # High-res avatar for header (256px square PNG)
    sips -z 256 256 "$AVATAR_PNG" --out "$APP_DIR/Resources/AvatarHiRes.png" >/dev/null 2>&1
    echo "  ✅ Hi-res avatar created"
    
    # Clean up temp avatar
    rm -f "$AVATAR_PNG"
    
    # Copy borg cube image for UI + menu bar
    BORG_CUBE="$SCRIPT_DIR/borg-cube.png"
    if [ -f "$BORG_CUBE" ]; then
        cp "$BORG_CUBE" "$APP_DIR/Resources/BorgCube.png"
        echo "  ✅ Borg cube image added"
    fi
    
    ls -la "$APP_DIR/Resources/"
fi

# Compile Swift
echo "🔲 Compiling..."
swiftc -o "$APP_DIR/MacOS/$APP_NAME" \
    -framework SwiftUI \
    -framework AppKit \
    "$SCRIPT_DIR/$APP_NAME.swift"

# Create Info.plist
cat > "$APP_DIR/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>BorgControl</string>
    <key>CFBundleDisplayName</key>
    <string>LocuKris Control</string>
    <key>CFBundleIdentifier</key>
    <string>com.locukris.borgcontrol</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>BorgControl</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "✅ Built: $BUILD_DIR/$APP_NAME.app"
echo ""
echo "To install: cp -r $BUILD_DIR/$APP_NAME.app /Applications/"
echo "To run:     open $BUILD_DIR/$APP_NAME.app"
