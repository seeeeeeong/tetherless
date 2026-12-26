#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
readonly APP=build/Tetherless.app
readonly ARCHIVE=build/Tetherless-macos.zip
readonly BUILD=(swift build --configuration release --product Tetherless --arch arm64 --arch x86_64)
version=$(sed -n 's/^readonly VERSION=//p' ../cli/tetherless)

"${BUILD[@]}"
rm -rf "$APP" "$ARCHIVE"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$("${BUILD[@]}" --show-bin-path)/Tetherless" "$APP/Contents/MacOS/"
cp -R Resources/AppIcon.icns Resources/en.lproj "$APP/Contents/Resources/"
sed "s/@VERSION@/$version/" Resources/Info.plist >"$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
ditto -c -k --keepParent "$APP" "$ARCHIVE"
