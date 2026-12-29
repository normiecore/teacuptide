"""Adds what our own Android code needs to the manifest of Godot's app, before it is compiled. scripts/export-android.sh runs it.

    python3 scripts/android_manifest.py native/android_link path/to/AndroidManifest.xml
"""
import re
import sys
from pathlib import Path

link, manifest = map(Path, sys.argv[1:])
text = manifest.read_text()
asks = "".join(f'    <uses-permission android:name="{p}" />\n' for p in (link / "permissions.txt").read_text().split())
# What Android's own backup may keep is said in the two files these name, in res/xml.
kept = 'android:fullBackupContent="@xml/kept_only"\n        android:dataExtractionRules="@xml/kept_only_12"\n        '
places = {
    r"(?=^    <application$)": asks,
    r"(?<=^    <application\n        )": kept,
    r"(?=^    </application>$)": (link / "application.xml").read_text() + "\n",
}
for found, put in places.items():
    text, n = re.subn(found, lambda _: put, text, flags=re.M)
    if n != 1:
        sys.exit(f"{manifest}: expected one place for {found}, found {n}. Has Godot changed its template?")
manifest.write_text(text)
