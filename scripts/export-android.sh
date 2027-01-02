#!/bin/bash
# Makes the Android app, build/android/teacup-tide.apk. Runs on Linux or macOS, on GitHub's machines and in cloud sessions.
#   scripts/export-android.sh [build number shown in the game]
# TRIAL=1        the app for trying the game on one phone: it never lowers the picture by itself (shellbound/full_picture),
#                and has an ID of its own, so that it can lie beside the one from Google Play, whose key is another.
# PLAYS=1        with TRIAL=1: in place of the game, plays a visit and the radio by itself (game/tests/on_phone.gd).
# ANDROID_CPU=x86_64   for an emulator on a computer. Phones need arm64-v8a, which is the usual.
# ANDROID_KEYSTORE, ANDROID_KEYSTORE_USER and ANDROID_KEYSTORE_PASS sign it. Without them it gets a key that is thrown away,
# and then a phone won't put the next one over it, only beside or instead of it.
# GRADLE=1       compiles the app from Godot's sources, as always happens once native/android_link/ is there. Without it Godot's
#                ready-made app is filled with the game, which takes a minute and no Android SDK.
# BUNDLE=1       makes build/android/teacup-tide.aab, the kind Google Play wants. It is compiled as well.
# Needs Java 17 or later, and either the Android SDK (ANDROID_HOME) or, for the ready-made app, Ubuntu's own
# `apt-get install apksigner`.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
godot="$(scripts/install-godot.sh android)"
out="$root/build/android"
rm -rf "$out"
mkdir -p "$out/settings/godot"
kept="$(mktemp -d)"
cp game/project.godot game/export_presets.cfg "$kept/"
tidy() {
  rm -f game/build.txt
  if [ -n "${compile:-}" ]; then rm -r game/android; fi  # Made below, never kept.
  cp "$kept/project.godot" "$kept/export_presets.cfg" game/
  rm -rf "$kept" "$out/settings" "$out/key"
}
trap tidy EXIT

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
link=native/android_link
if [ -d "$link" ] || [ -n "${GRADLE:-}${BUNDLE:-}" ]; then
  if [ -z "$sdk" ]; then echo "Compiling needs the Android SDK: set ANDROID_HOME" >&2; exit 1; fi
  if [ -e game/android ]; then echo "game/android is in the way: this script makes its own" >&2; exit 1; fi
  # Godot's own sources of the app, fresh each time, with ours put in before it compiles them.
  mkdir -p game/android/build
  compile=1
  unzip -qo "$(dirname "$godot")/android_source.zip" -d game/android/build
  echo 4.8.stable > game/android/.build_version
  touch game/android/.gdignore
  chmod +x game/android/build/gradlew
  if [ -d "$link" ]; then
    cp -R "$link/src/." game/android/build/src/main/java/
    mkdir -p game/android/build/res
    cp -R "$link/res/." game/android/build/res/
    # What our own code stands on, in the one place where Godot lists its own.
    python3 - "$link/libraries.txt" game/android/build/build.gradle <<'PY'
import re, sys
wanted = [l.strip() for l in open(sys.argv[1]) if l.strip() and not l.startswith("#")]
text = open(sys.argv[2]).read()
text, n = re.subn(r"(?m)^dependencies \{\n", lambda m: m[0] + "".join(f'    implementation "{w}"\n' for w in wanted), text)
if n != 1:
    sys.exit(f"{sys.argv[2]}: expected one place for libraries, found {n}. Has Godot changed its template?")
open(sys.argv[2], "w").write(text)
PY
    # The one piece that Java can't do. Google Play wants it to work with memory in pages of 16 KB.
    cpu="${ANDROID_CPU:-arm64-v8a}"
    case "$cpu" in arm64-v8a) target=aarch64 ;; x86_64) target=x86_64 ;; *) echo "No compiler chosen for $cpu" >&2; exit 1 ;; esac
    ndk="${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_HOME:-$(ls -d "$sdk"/ndk/* 2>/dev/null | sort -V | tail -1)}}"
    clang="$(ls "$ndk"/toolchains/llvm/prebuilt/*/bin/clang 2>/dev/null | head -1)"
    if [ -z "$clang" ]; then echo "Compiling needs Android's NDK: set ANDROID_NDK_HOME" >&2; exit 1; fi
    mkdir -p "game/android/build/libs/release/$cpu"
    "$clang" --target="$target-linux-android29" -O2 -Wall -Werror -shared -fPIC -Wl,-z,max-page-size=16384 -Wl,-soname,libhandback.so \
      -o "game/android/build/libs/release/$cpu/libhandback.so" "$link/c/hand_back.c"
    python3 scripts/android_manifest.py "$link" game/android/build/src/main/AndroidManifest.xml
  fi
fi
if [ -z "$sdk" ]; then
  # Godot only looks whether these are there while it uses its ready-made app, and never runs adb for an export.
  command -v apksigner >/dev/null || { echo "Set ANDROID_HOME, or: apt-get install apksigner" >&2; exit 1; }
  sdk="$out/settings/sdk"
  mkdir -p "$sdk/build-tools/36.1.0" "$sdk/platform-tools" "$sdk/platforms/android-36" "$sdk/cmdline-tools/latest/bin"
  ln -s "$(command -v apksigner)" "$sdk/build-tools/36.1.0/apksigner"
  printf '#!/bin/sh\nexit 0\n' > "$sdk/platform-tools/adb"
  chmod +x "$sdk/platform-tools/adb"
fi
java="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"

key="${ANDROID_KEYSTORE:-}"
user="${ANDROID_KEYSTORE_USER:-}"
pass="${ANDROID_KEYSTORE_PASS:-}"
if [ -z "$key" ]; then
  key="$out/key"
  user=throwaway
  pass=throwaway
  keytool -genkeypair -keystore "$key" -storepass "$pass" -keypass "$pass" -alias "$user" -keyalg RSA -keysize 2048 \
    -validity 10000 -dname "CN=Teacup Tide" 2>/dev/null
fi

# Godot keeps where these are in its editor's settings. This folder is used for this run alone.
cat > "$out/settings/godot/editor_settings-4.8.tres" <<TRES
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$java"
TRES

if [ $# -gt 0 ]; then echo "$1" > game/build.txt; fi
python3 - "${TRIAL:-}" "${ANDROID_CPU:-arm64-v8a}" "${1:-}" "${compile:-}" "${BUNDLE:-}" "$(ls -d "$link" 2>/dev/null || true)" "${PLAYS:-}" <<'PY'
import re, sys
trial, cpu, build, compiled, bundle, linked, plays = sys.argv[1:]
path = "game/export_presets.cfg"
text = open(path).read()
before, options = text.split('name="Android"')
swaps = {}
if trial:
    swaps |= {"custom_features": '"trial"', "package/unique_name": '"com.teacuptide.trial"', "package/name": '"Teacup Tide trial"'}
if cpu != "arm64-v8a":
    swaps |= {"architectures/arm64-v8a": "false", f"architectures/{cpu}": "true"}
if compiled:
    swaps |= {"gradle_build/use_gradle_build": "true", "gradle_build/export_format": "1" if bundle else "0"}
if linked:
    swaps["user_data_backup/allow"] = "true"
if re.fullmatch(r"\d{8}\.\d{1,4}", build):  # The day and the time. Android wants one whole number that only goes up: minutes since 2026.
    import datetime
    day, time = build.split(".")
    at = datetime.datetime.strptime(day + time.zfill(4), "%Y%m%d%H%M")
    swaps["version/code"] = str(int((at - datetime.datetime(2026, 1, 1)).total_seconds() // 60))
if plays:
    swaps["exclude_filter"] = '""'
    game = open("game/project.godot").read()
    for old, new in {
        "[application]\n": '[application]\n\nrun/main_loop_type="OnPhone"\n',
        '"res://main.tscn"': '"res://tests/nothing.tscn"',
        # Nothing is drawn, and Vulkan would still get ready for it, for minutes on a pretend phone.
        "[rendering]\n": '[rendering]\n\nrenderer/rendering_method.mobile="gl_compatibility"\n',
    }.items():
        if game.count(old) != 1:
            sys.exit(f"game/project.godot: expected {old!r} once")
        game = game.replace(old, new)
    open("game/project.godot", "w").write(game)
for name, value in swaps.items():
    options, n = re.subn(rf"^{re.escape(name)}=.*$", f"{name}={value}", options, flags=re.M)
    if n != 1:
        sys.exit(f"{path}: expected one line {name}= for Android, found {n}")
open(path, "w").write(before + 'name="Android"' + options)
PY

export XDG_CONFIG_HOME="$out/settings"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$key" GODOT_ANDROID_KEYSTORE_RELEASE_USER="$user" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$pass"
# As in export-ios.sh, Godot 4.8 can crash as it closes after the very first import. The work is done by then.
"$godot" --headless --path game --import > "$out/import.log" 2>&1 || "$godot" --headless --path game --import > "$out/import.log" 2>&1
kind=apk
if [ -n "${BUNDLE:-}" ]; then kind=aab; fi
apk="$out/teacup-tide.$kind"
"$godot" --headless --path game --export-release Android "$apk" > "$out/export.log" 2>&1 || { tail -60 "$out/export.log"; exit 1; }
# Godot can report an export problem and still exit with success.
# Two lines are left out. Godot looks for phones on a thread of its own, which can ask where the SDK is before the settings are
# read, and asks again as it closes. The app is made after they are read. What is wrong with it is found below and in check_apk.py.
if grep -E '^(.\[[0-9;]*m)*(SCRIPT )?ERROR:' "$out/export.log" | grep -vE 'EditorSettings not instantiated yet when getting setting "export/android/android_sdk_path"|getting setting "export/android/shutdown_adb_on_exit"'; then echo "Godot reported export errors" >&2; exit 1; fi
[ -s "$apk" ] || { echo "No app was made" >&2; tail -60 "$out/export.log"; exit 1; }
echo "Made ${apk#"$root"/}, $(du -m "$apk" | cut -f1) MB"
