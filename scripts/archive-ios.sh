#!/bin/bash
# Builds build/Shellbound.xcarchive from the exported Xcode project. macOS only.
#   scripts/archive-ios.sh BUILD_NUMBER [extra xcodebuild settings]
set -euo pipefail
cd "$(dirname "$0")/.."
build_number="$1"
shift
# iCloud's entitlement has the team ID inside it, where Xcode's own settings do not reach.
if [ -n "${APPLE_TEAM_ID:-}" ]; then sed -i '' "s/TEAMID0000/$APPLE_TEAM_ID/g" build/ios/Shellbound/*.entitlements; fi
for file in build/ios/Shellbound/*.entitlements; do  # Friends are for 16 and over: native/apple_link/age.swift.
  plutil -insert 'com\.apple\.developer\.declared-age-range' -bool true "$file"
done
if [ "${SHELLBOUND_CLOUDKIT:-0}" = 1 ]; then
  for file in build/ios/Shellbound/*.entitlements; do
    plutil -insert 'com\.apple\.developer\.icloud-container-identifiers' -json '["iCloud.com.normiecore.shellbound"]' "$file"
    plutil -insert 'com\.apple\.developer\.icloud-services' -json '["CloudKit"]' "$file"
    plutil -insert 'com\.apple\.developer\.icloud-container-environment' -string Production "$file"
    plutil -insert 'aps-environment' -string production "$file"  # Notifications about friends, which iCloud sends.
  done
fi
# The project file is still called Shellbound, and iOS would take the app's short name from it.
plutil -replace CFBundleName -string "$(sed -n 's/^config\/name="\(.*\)"$/\1/p' game/project.godot)" build/ios/Shellbound/Shellbound-Info.plist
# Godot has one answer for every device, and it is "any way up" so that the game turns with an iPad. An iPhone stays upright.
plutil -replace UISupportedInterfaceOrientations -json '["UIInterfaceOrientationPortrait"]' build/ios/Shellbound/Shellbound-Info.plist
xcodebuild -project build/ios/Shellbound.xcodeproj -scheme Shellbound -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Shellbound.xcarchive \
  CURRENT_PROJECT_VERSION="$build_number" "$@" archive > build/archive.log 2>&1 \
  || { grep -m 30 -E 'error:|Undefined symbol' build/archive.log || true; tail -60 build/archive.log; exit 1; }
python3 scripts/check_bundle.py build/Shellbound.xcarchive/Products/Applications/Shellbound.app "$build_number"
