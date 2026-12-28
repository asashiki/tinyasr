#!/bin/bash
# Builds TinyASR.xcframework.zip for Macs with Apple silicon: apple/build.sh OUTPUT_FOLDER (must not exist yet).
set -euo pipefail
out=${1:?"usage: apple/build.sh OUTPUT_FOLDER"}
mkdir "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/.."

export MACOSX_DEPLOYMENT_TARGET=14.0
cargo build --release --features c-api --target aarch64-apple-darwin

# One object that shows only the C functions: other libraries of an app can contain Rust's runtime too.
printf '_tinyasr_*\n_tinylid_*\n' > "$out/exported.txt"
xcrun ld -r -arch arm64 -platform_version macos 14.0 14.0 -exported_symbols_list "$out/exported.txt" \
    -force_load target/aarch64-apple-darwin/release/libtinyasr.a -o "$out/tinyasr.o"
xcrun libtool -static -o "$out/libtinyasr.a" "$out/tinyasr.o"

mkdir -p "$out/include/CTinyASR"
cp include/tinyasr.h include/tinylid.h apple/module.modulemap "$out/include/CTinyASR/"
xcodebuild -create-xcframework -library "$out/libtinyasr.a" -headers "$out/include" -output "$out/TinyASR.xcframework"
cp LICENSE "$out/TinyASR.xcframework/"
(cd "$out" && ditto -c -k --keepParent TinyASR.xcframework TinyASR.xcframework.zip)
shasum -a 256 "$out/TinyASR.xcframework.zip"
