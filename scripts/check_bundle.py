"""Checks a built Shellbound.app for what App Store Connect rejects, before spending an upload on it.

    python3 scripts/check_bundle.py path/to/Shellbound.app BUILD_NUMBER
"""
import os
import plistlib
import re
import subprocess
import sys
from pathlib import Path

app, build = Path(sys.argv[1]), sys.argv[2]
info = plistlib.loads((app / "Info.plist").read_bytes())
icons = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
linked = subprocess.run(["otool", "-L", str(app / "Shellbound")], check=True, capture_output=True, text=True).stdout
checks = {
    "bundle ID is com.normiecore.shellbound": info.get("CFBundleIdentifier") == "com.normiecore.shellbound",
    f"build number is {build}": info.get("CFBundleVersion") == build,
    "version is filled in": info.get("CFBundleShortVersionString", "$")[0].isdigit(),
    # Both, because the project file still has the game's first name and iOS uses the short name in a few places.
    "both names are Teacup Tide": [info.get(k) for k in ("CFBundleDisplayName", "CFBundleName")] == ["Teacup Tide"] * 2,
    "no permission text has the old name": not any("shellbound" in str(v).lower() for k, v in info.items() if k.endswith("UsageDescription")),
    "iPhone only": info.get("UIDeviceFamily") == [1],
    "stays upright on an iPhone": info.get("UISupportedInterfaceOrientations") == ["UIInterfaceOrientationPortrait"],
    # An app for iPhones runs on iPads too. If it says it can only stand upright there, iPadOS 27 draws it on its side.
    "turns with an iPad": len(set(info.get("UISupportedInterfaceOrientations~ipad", []))) == 4,
    "launch screen": "UILaunchStoryboardName" in info,
    "encryption answer": info.get("ITSAppUsesNonExemptEncryption") is False,
    "permission texts are not blank": all(v for k, v in info.items() if k.endswith("UsageDescription")),
    "can save a postcard to photos": bool(info.get("NSPhotoLibraryAddUsageDescription")),
    "app icon": bool(icons.get("CFBundleIconFiles")) and (app / "Assets.car").exists(),
    "privacy manifest": (app / "PrivacyInfo.xcprivacy").exists(),
    "game data": (app / "Shellbound.pck").exists(),
    # Without this Godot opens the game data by a path that starts where the program stands, and saving moves that for a moment.
    # Whatever is read just then comes back as nothing, which ends the game. See scripts/read-while-saving.gd.
    "game data is opened by its whole path": info.get("godot_path") == ".",
    "an invitation can open it": [t.get("CFBundleURLSchemes") for t in info.get("CFBundleURLTypes", [])] == [["teacuptide"]],
    "it may open TestFlight for an update": "itms-beta" in info.get("LSApplicationQueriesSchemes", []),
    "program": (app / "Shellbound").exists(),
    # Without this the game runs but has no iCloud, Game Center or share page, and nothing else says so.
    "link to Apple is inside the program": b"AppleLinkSide" in (app / "Shellbound").read_bytes(),
    # The iPhone's own age answer, which friends need. An iPhone before iOS 26 doesn't have it, and has to open the game all the same.
    "asks for an age group only where iOS has one": "DeclaredAgeRange.framework/DeclaredAgeRange (compatibility version" in linked and re.search(r"DeclaredAgeRange\.framework/DeclaredAgeRange \([^)]*\bweak\)", linked) is not None,
    "game data loads the link to Apple": all(name in (app / "Shellbound.pck").read_bytes()
                                             for name in (b"extension_list.cfg", b"apple_link.gdextension")),
}
if os.environ.get("SHELLBOUND_STORE"):
    checks["store version is " + os.environ["SHELLBOUND_STORE"]] = info.get("CFBundleShortVersionString") == os.environ["SHELLBOUND_STORE"]
for name, passed in checks.items():
    print(("ok      " if passed else "::error::FAILED: ") + name)
print(f"{info.get('CFBundleDisplayName')} {info.get('CFBundleShortVersionString')} ({info.get('CFBundleVersion')}), "
      f"iOS {info.get('MinimumOSVersion')} or later, SDK {info.get('DTSDKName')}")
sys.exit(0 if all(checks.values()) else 1)
