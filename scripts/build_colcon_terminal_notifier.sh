#!/bin/sh
# Rebuild colcon_terminal_notifier.app from terminal-notifier's source.
#
#   scripts/build_colcon_terminal_notifier.sh
#
# Needs macOS with the Command Line Tools (xcode-select --install); Xcode is not
# needed. Writes colcon_terminal_notifier.app at the top of this repository: a
# universal (arm64 + x86_64) build of terminal-notifier 3.1.0, which uses the
# UserNotifications framework, under colcon's name, bundle identifier and icon,
# ad hoc signed.
set -eu

TN_URL=https://github.com/julienXX/terminal-notifier.git
TN_TAG=3.1.0
TN_COMMIT=ac959e57d059cc799af0929842fb0169ff458315

HERE=$(cd "$(dirname "$0")/.." && pwd)
APP="$HERE/colcon_terminal_notifier.app"
ICON="$HERE/colcon_terminal_notifier.app/Contents/Resources/colcon.icns"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

cp "$ICON" "$WORK/colcon.icns"
git clone --quiet --depth 1 --branch "$TN_TAG" "$TN_URL" "$WORK/src"
test "$(git -C "$WORK/src" rev-parse HEAD)" = "$TN_COMMIT"
make -C "$WORK/src" app

built="$WORK/src/build/terminal-notifier.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/en.lproj"
cp "$built/Contents/MacOS/terminal-notifier" "$APP/Contents/MacOS/colcon_terminal_notifier"
cp "$built/Contents/Info.plist" "$built/Contents/PkgInfo" "$APP/Contents/"
cp "$built/Contents/Resources/en.lproj/InfoPlist.strings" "$APP/Contents/Resources/en.lproj/"
cp "$WORK/colcon.icns" "$APP/Contents/Resources/colcon.icns"
cp "$WORK/src/LICENSE.md" "$APP/Contents/Resources/LICENSE-terminal-notifier.md"

plist="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy \
  -c 'Set :CFBundleExecutable colcon_terminal_notifier' \
  -c 'Set :CFBundleName colcon_terminal_notifier' \
  -c 'Set :CFBundleIdentifier com.github.colcon.terminal-notifier' \
  -c 'Set :CFBundleIconFile colcon' \
  "$plist"

codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
lipo -info "$APP/Contents/MacOS/colcon_terminal_notifier"
