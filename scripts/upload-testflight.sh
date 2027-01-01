#!/bin/bash
# Signs build/Shellbound.xcarchive and uploads it to TestFlight. macOS only. Reads ASC_KEY_ID,
# ASC_ISSUER_ID, ASC_KEY_P8 and APPLE_TEAM_ID from the environment.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
work="$(mktemp -d)"
# SHELLBOUND_SIGN=own signs with a certificate and profile made for this build alone (signing.py), for when Xcode's sign-in
# can't make a profile. Whatever happens, they are taken away again at the end.
own="${SHELLBOUND_SIGN:-}"
tidy() {
  if [ "$own" = own ]; then
    python3 scripts/signing.py remove "$work/signing" || echo "::warning::What was made for signing is still in the Apple account: a certificate or profile called Teacup Tide build"
    security delete-keychain "$work/build.keychain-db" 2> /dev/null || true
    rm -f "$HOME/private_keys/AuthKey_$ASC_KEY_ID.p8"
  fi
  rm -rf "$work"
}
trap tidy EXIT
key="$work/AuthKey_$ASC_KEY_ID.p8"
printf '%s\n' "$ASC_KEY_P8" > "$key"
# testFlightInternalTestingOnly: a build marked so can never go to outside testers or the App Store.
# SHELLBOUND_OUTSIDE=true leaves the mark off a testers' build, so friends outside the team can have it.
if [ -n "${SHELLBOUND_STORE:-}" ] || [ "${SHELLBOUND_OUTSIDE:-}" = true ]; then internal=false; else internal=true; fi
# SHELLBOUND_REHEARSE=true signs it the same way and keeps it here.
if [ "${SHELLBOUND_REHEARSE:-}" = true ] || [ "$own" = own ]; then destination=export; else destination=upload; fi
if [ "$own" = own ]; then
  python3 scripts/signing.py make "$work/signing"
  password="$(cat "$work/signing/signing.txt")"
  security create-keychain -p "$password" "$work/build.keychain-db"
  security set-keychain-settings -t 3600 "$work/build.keychain-db"
  security unlock-keychain -p "$password" "$work/build.keychain-db"
  security import "$work/signing/signing.p12" -k "$work/build.keychain-db" -P "$password" -T /usr/bin/codesign > /dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$work/build.keychain-db" > /dev/null 2>&1
  security list-keychains -d user -s "$work/build.keychain-db" "$HOME/Library/Keychains/login.keychain-db"
  uuid="$(cat "$work/signing/uuid.txt")"
  for place in "$HOME/Library/MobileDevice/Provisioning Profiles" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"; do
    mkdir -p "$place"
    cp "$work/signing/signing.mobileprovision" "$place/$uuid.mobileprovision"
  done
  style="<string>manual</string><key>signingCertificate</key><string>Apple Distribution</string><key>provisioningProfiles</key><dict><key>com.normiecore.shellbound</key><string>$uuid</string></dict>"
  account=()
else
  style="<string>automatic</string>"
  account=(-allowProvisioningUpdates -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
fi
cat > "$work/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$destination</string>
  <key>teamID</key><string>$APPLE_TEAM_ID</string>
  <key>signingStyle</key>$style
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>testFlightInternalTestingOnly</key><$internal/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -archivePath build/Shellbound.xcarchive \
  -exportOptionsPlist "$work/ExportOptions.plist" -exportPath "$work/export" \
  ${account[@]+"${account[@]}"} 2>&1 | sed -E 's/(Distribution|Development): [^"()]*/\1: .../g' | tee build/upload.log  # A certificate has its owner's name.
if [ "$destination" = export ]; then
  unzip -q "$work"/export/*.ipa -d "$work/ipa"
  codesign -d --entitlements "$work/signed.plist" --xml "$work"/ipa/Payload/*.app 2> /dev/null
  # Only the names of what was signed, never the values: they hold the team's number, and these logs are public.
  python3 - "$work/signed.plist" "${SHELLBOUND_CLOUDKIT:-0}" <<'PYTHON'
import plistlib
import sys
signed = plistlib.load(open(sys.argv[1], "rb"))
print("Signed with: " + ", ".join(sorted(signed)))
if signed.get("com.apple.developer.declared-age-range") is not True:
    sys.exit("::error::It was signed without Declared Age Range, so nobody could use friends")
if sys.argv[2] == "1" and "CloudKit" not in signed.get("com.apple.developer.icloud-services", []):
    sys.exit("::error::It was signed without iCloud's CloudKit")
if sys.argv[2] == "1" and signed.get("aps-environment") != "production":
    sys.exit("::error::It was signed without notifications (aps-environment)")
PYTHON
fi
if [ "${SHELLBOUND_REHEARSE:-}" = true ]; then
  echo "Rehearsed. It is signed, and nothing was uploaded."
  exit 0
fi
if [ "$own" = own ]; then
  mkdir -p "$HOME/private_keys"
  cp "$key" "$HOME/private_keys/"
  xcrun altool --upload-app -t ios -f "$work"/export/*.ipa --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" 2>&1 | tee build/upload.log
fi
echo "Uploaded. It appears in TestFlight once Apple finishes processing, usually 5 to 30 minutes."
