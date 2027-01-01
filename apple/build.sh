#!/bin/bash
# Builds CTinyASR.xcframework.zip for Macs with Apple silicon, iPhone, iPad and their simulator:
# apple/build.sh OUTPUT_FOLDER (must not exist yet).
# Dynamic frameworks: Apple's linker takes three languages' unwinding in one binary, and an app can be there already.
set -euo pipefail
out=${1:?"usage: apple/build.sh OUTPUT_FOLDER"}
mkdir "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/.."
printf '_tinyasr_*\n_tinylid_*\n' > "$out/exported.txt"

# Rust's target, Apple's SDK, the platform's name in the plist, clang's target, and where the library says it is.
framework() {
  local rust=$1 sdk=$2 platform=$3 clang=$4 name=$5
  local framework="$out/$sdk/CTinyASR.framework" files headers modules resources
  cargo build --release --features c-api --target "$rust"
  if [[ "$sdk" == macosx ]]; then
    files="$framework/Versions/A" resources="$framework/Versions/A/Resources"
  else
    files="$framework" resources="$framework"
  fi
  headers="$files/Headers" modules="$files/Modules"
  mkdir -p "$headers" "$modules" "$resources"
  cp include/tinyasr.h include/tinylid.h "$headers/"
  cp apple/module.modulemap "$modules/"
  cp apple/Info.plist LICENSE "$resources/"
  plutil -replace CFBundleSupportedPlatforms -json "[\"$platform\"]" "$resources/Info.plist"
  if [[ "$sdk" != macosx ]]; then
    plutil -remove LSMinimumSystemVersion "$resources/Info.plist"
    plutil -insert MinimumOSVersion -string "$IPHONEOS_DEPLOYMENT_TARGET" "$resources/Info.plist"
  fi
  xcrun --sdk "$sdk" clang -dynamiclib -target "$clang" -Wl,-force_load,"target/$rust/release/libtinyasr.a" \
    -Wl,-exported_symbols_list,"$out/exported.txt" -Wl,-dead_strip -Wl,-x -install_name "@rpath/CTinyASR.framework/$name" -o "$files/CTinyASR"
  if [[ "$sdk" == macosx ]]; then
    ln -s A "$framework/Versions/Current"
    for link in CTinyASR Headers Modules Resources; do ln -s "Versions/Current/$link" "$framework/$link"; done
  fi
  codesign --force --sign - "$framework"
}

export MACOSX_DEPLOYMENT_TARGET=14.0 IPHONEOS_DEPLOYMENT_TARGET=17.4
framework aarch64-apple-darwin macosx MacOSX arm64-apple-macos14.0 Versions/A/CTinyASR
framework aarch64-apple-ios iphoneos iPhoneOS arm64-apple-ios17.4 CTinyASR
framework aarch64-apple-ios-sim iphonesimulator iPhoneSimulator arm64-apple-ios17.4-simulator CTinyASR

xcodebuild -create-xcframework -framework "$out/macosx/CTinyASR.framework" -framework "$out/iphoneos/CTinyASR.framework" \
  -framework "$out/iphonesimulator/CTinyASR.framework" -output "$out/CTinyASR.xcframework"
(cd "$out" && ditto -c -k --keepParent CTinyASR.xcframework CTinyASR.xcframework.zip)
shasum -a 256 "$out/CTinyASR.xcframework.zip"
