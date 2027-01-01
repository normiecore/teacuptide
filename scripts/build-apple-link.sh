#!/bin/bash
# Compiles native/apple_link (Game Center and iCloud) into game/apple_link, where Godot picks it up. macOS only.
# Without it the game still runs; it just has no Apple services, as in the browser and on Linux.
#   SHELLBOUND_CLOUDKIT=1 adds the copies friends can visit. It needs the iCloud container in docs/TESTFLIGHT.md.
set -euo pipefail
cd "$(dirname "$0")/.."
from=native/apple_link to=game/apple_link work=build/apple_link
rm -rf "$to" "$work"
mkdir -p "$to" "$work"
compile() {  # folder, sdk, target
  mkdir -p "$work/$1"
  local flags=(-isysroot "$(xcrun --sdk "$2" --show-sdk-path)" -target "$3" -O2 -Wall -Wno-unused-function "-DSHELLBOUND_CLOUDKIT=${SHELLBOUND_CLOUDKIT:-0}")
  xcrun --sdk "$2" clang "${flags[@]}" -c "$from/binding.c" -o "$work/$1/binding.o"
  xcrun --sdk "$2" clang "${flags[@]}" -fobjc-arc -fmodules -c "$from/apple.m" -o "$work/$1/apple.o"
  xcrun --sdk "$2" clang "${flags[@]}" -fobjc-arc -fmodules -c "$from/lock.m" -o "$work/$1/lock.o"
  xcrun --sdk "$2" swiftc -emit-object -parse-as-library -whole-module-optimization -O -swift-version 5 -module-name TeacupAge \
    -sdk "$(xcrun --sdk "$2" --show-sdk-path)" -target "$3" "$from/age.swift" -o "$work/$1/age.o"
  xcrun libtool -static -o "$work/$1/libapple_link.a" "$work/$1/binding.o" "$work/$1/apple.o" "$work/$1/lock.o" "$work/$1/age.o"
}
xcrun clang -fobjc-arc -fmodules -Wall -framework Foundation -framework Security -o "$work/lock_test" "$from/lock.m" "$from/lock_test.m"
"$work/lock_test"
compile phone iphoneos arm64-apple-ios15.0
compile simulator iphonesimulator arm64-apple-ios15.0-simulator
xcodebuild -create-xcframework -library "$work/phone/libapple_link.a" -library "$work/simulator/libapple_link.a" \
  -output "$to/libapple_link.xcframework" > "$work/framework.log" || { cat "$work/framework.log"; exit 1; }
# Godot's editor, which does the export, wants to load the class too. It gets the stand-in that only echoes.
xcrun clang -dynamiclib -O1 -o "$to/libapple_link.macos.dylib" "$from/binding.c" "$from/echo.c"
cat > "$to/apple_link.gdextension" <<'X'
[configuration]
entry_symbol = "apple_link_start"
compatibility_minimum = "4.8"
[libraries]
macos = "res://apple_link/libapple_link.macos.dylib"
ios = "res://apple_link/libapple_link.xcframework"
X
echo "Built $to"
