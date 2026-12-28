#!/bin/bash
# Builds CTinyASR.xcframework.zip for Macs with Apple silicon: apple/build.sh OUTPUT_FOLDER (must not exist yet).
# A dynamic framework: Apple's linker takes three languages' unwinding in one binary, and an app can be there already.
set -euo pipefail
out=${1:?"usage: apple/build.sh OUTPUT_FOLDER"}
mkdir "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/.."

export MACOSX_DEPLOYMENT_TARGET=14.0
cargo build --release --features c-api --target aarch64-apple-darwin

framework="$out/CTinyASR.framework"
version="$framework/Versions/A"
mkdir -p "$version/Headers" "$version/Modules" "$version/Resources"
cp include/tinyasr.h include/tinylid.h "$version/Headers/"
cp apple/module.modulemap "$version/Modules/"
cp apple/Info.plist LICENSE "$version/Resources/"

printf '_tinyasr_*\n_tinylid_*\n' > "$out/exported.txt"
xcrun clang -dynamiclib -arch arm64 -mmacosx-version-min=14.0 -Wl,-force_load,target/aarch64-apple-darwin/release/libtinyasr.a \
    -Wl,-exported_symbols_list,"$out/exported.txt" -Wl,-dead_strip -Wl,-x \
    -install_name @rpath/CTinyASR.framework/Versions/A/CTinyASR -o "$version/CTinyASR"

ln -s A "$framework/Versions/Current"
for name in CTinyASR Headers Modules Resources; do ln -s "Versions/Current/$name" "$framework/$name"; done
codesign --force --sign - "$framework"

xcodebuild -create-xcframework -framework "$framework" -output "$out/CTinyASR.xcframework"
(cd "$out" && ditto -c -k --keepParent CTinyASR.xcframework CTinyASR.xcframework.zip)
shasum -a 256 "$out/CTinyASR.xcframework.zip"
