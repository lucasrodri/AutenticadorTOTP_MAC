#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h}"
SOURCE_DIR="$PROJECT_DIR/Sources/TOTPAuthenticator"
BUILD_DIR="$PROJECT_DIR/.build"
APP_DIR="$PROJECT_DIR/dist/Autenticador TOTP.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
ARCH="$(uname -m)"

mkdir -p "$BUILD_DIR" "$MACOS_DIR" "$RESOURCES_DIR"
mkdir -p "$BUILD_DIR/ModuleCache"

swiftc \
  -sdk "$SDK_PATH" \
  -target "$ARCH-apple-macos13.0" \
  -module-cache-path "$BUILD_DIR/ModuleCache" \
  -parse-as-library \
  -whole-module-optimization \
  "$SOURCE_DIR/Models.swift" \
  "$SOURCE_DIR/TOTPGenerator.swift" \
  "$SOURCE_DIR/OTPAuthParser.swift" \
  "$PROJECT_DIR/Tests/TOTPTests.swift" \
  -o "$BUILD_DIR/TOTPTests"

"$BUILD_DIR/TOTPTests"

swiftc \
  -sdk "$SDK_PATH" \
  -target "$ARCH-apple-macos13.0" \
  -module-cache-path "$BUILD_DIR/ModuleCache" \
  -parse-as-library \
  -whole-module-optimization \
  "$SOURCE_DIR"/*.swift \
  -o "$MACOS_DIR/AutenticadorTOTP"

cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
codesign --force --sign - --identifier com.lucasrc.TOTPAuthenticator "$APP_DIR"

echo ""
echo "Aplicativo criado em:"
echo "$APP_DIR"
echo ""
echo "Abra com dois cliques ou execute:"
echo "open '$APP_DIR'"
