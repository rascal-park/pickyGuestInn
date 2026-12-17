#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
out="$ios/build"
mkdir -p "$out"
xcrun --sdk iphoneos swiftc -sdk "$sdk" -target arm64-apple-ios16.0 \
    -module-cache-path "$out/swift-cache" -O -emit-executable \
    -module-name PickyGuestsInn "$ios"/PickyGuestsInn/*.swift -o "$out/PickyGuestsInn-arm64"
file "$out/PickyGuestsInn-arm64"
