"""Checks a finished Android app for what a phone or Google Play would refuse, and for what must never change.

    python3 scripts/check_apk.py path/to/teacup-tide.apk [--trial] [--cpu x86_64]

Needs aapt and apksigner, from the Android SDK (ANDROID_HOME) or Ubuntu's packages of those names.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

LINK = Path(__file__).resolve().parent.parent / "native/android_link"  # Our own code for Android, once it is there.
ASKS = {"android.permission.INTERNET", "android.permission.VIBRATE"}  # Anything more is seen by whoever installs it.


def tool(name):
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    kept = sorted(Path(sdk).glob(f"build-tools/*/{name}"), key=lambda p: [int(n) for n in re.findall(r"\d+", p.parent.name)]) if sdk else []
    found = str(kept[-1]) if kept else shutil.which(name)
    return found or sys.exit(f"::error::{name} is not here. Set ANDROID_HOME, or: apt-get install {name}")


def said(*command):
    # Ubuntu's aapt is older than some of what it reads, says so and ends with a failure after printing everything.
    return subprocess.run(command, capture_output=True, encoding="utf-8", errors="replace").stdout


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("apk", type=Path)
    ask.add_argument("--trial", action="store_true")
    ask.add_argument("--cpu", default="arm64-v8a")
    o = ask.parse_args()
    badge = said(tool("aapt"), "dump", "badging", str(o.apk))
    tree = said(tool("aapt"), "dump", "xmltree", str(o.apk), "AndroidManifest.xml")
    signed = said(tool("apksigner"), "verify", "--verbose", str(o.apk))
    one = lambda pattern, text=badge: (re.findall(pattern, text, re.M) or [""])[0]
    with zipfile.ZipFile(o.apk) as z:
        names = z.namelist()
    cpus = {n.split("/")[1] for n in names if n.startswith("lib/")}
    # From the manifest itself, because Ubuntu's aapt gives up before it lists these in the other page.
    asked = {re.search(r'"([^"]+)"', part).group(1) for part in re.split(r"E: uses-permission\S*", tree)[1:]}
    own = one(r"^package: name='([^']+)'")
    asked = {p for p in asked if not p.startswith(own + ".")}  # One that Android's own library makes for the app itself.
    lowest = one(r"^(?:minSdkVersion|sdkVersion):'(\d+)'")
    wanted = ASKS | set((LINK / "permissions.txt").read_text().split() if LINK.exists() else [])
    checks = {
        "the ID is " + ("the trial's" if o.trial else "com.teacuptide.game"): own == ("com.teacuptide.trial" if o.trial else "com.teacuptide.game"),
        "the name is Teacup Tide": one(r"^application-label:'([^']+)'") == ("Teacup Tide trial" if o.trial else "Teacup Tide"),
        # Godot's ready-made app says 24, Android 7. One that is compiled says 29, Android 10, the first with a Vulkan to count on.
        "it says from which Android it opens": lowest in ("24", "29"),
        "it is made for a version of Android that Google Play takes": int(one(r"^targetSdkVersion:'(\d+)'") or 0) >= 36,
        "version is filled in": one(r"versionName='([^']*)'")[:1].isdigit(),
        "it asks for the internet, for vibration and for what our own code needs": asked == wanted,
        "it stays upright": re.search(r"screenOrientation\([^)]*\)=\(type 0x10\)0x1\b", tree) is not None,
        f"it is for {o.cpu} alone": cpus == {o.cpu},
        "it can't be debugged": "E: application" in tree and not re.search(r"debuggable\([^)]*\)=\(type 0x12\)0xf", tree),
        "it is signed for all of it, not only file by file": re.search(r"Scheme v[23]\): true", signed) is not None,
        "game data": any(n.startswith("assets/") and n.endswith(("project.binary", ".pck")) for n in names),
        "tests stay out of it": not any(n.startswith("assets/tests/") for n in names),
    }
    if LINK.exists():
        with zipfile.ZipFile(o.apk) as z:
            code = b"".join(z.read(n) for n in names if re.fullmatch(r"classes\d*\.dex", n))
        checks |= {
            "our own code is inside": b"Lcom/teacuptide/link/AndroidLink;" in code and "org.godotengine.plugin.v2.AndroidLink" in tree,
            "it can hand memory back": f"lib/{o.cpu}/libhandback.so" in names,
            "Android's own backup keeps only what we chose": "fullBackupContent" in tree and "dataExtractionRules" in tree,
            "an invitation can open it": '"teacuptide"' in tree,
        }
    for name, passed in checks.items():
        print(("ok      " if passed else "::error::FAILED: ") + name)
    print(f"{own} {one(r"versionName='([^']*)")} ({one(r'versionCode=.(\d+).')}), {o.apk.stat().st_size / 1e6:.0f} MB, for SDK {lowest} and later, asks for {', '.join(sorted(asked)) or 'nothing'}")
    sys.exit(0 if all(checks.values()) else 1)


main()
