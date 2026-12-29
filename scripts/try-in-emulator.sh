#!/bin/bash
# Plays the finished Android app in a phone that a Linux computer pretends to be. Fails if the game doesn't open, if a script
# in it goes wrong, if the phone's own Back doesn't put it away, or if the home isn't there the next time. It says nothing
# about speed or heat: everything is drawn by the computer's processor here.
#   scripts/try-in-emulator.sh build/android/teacup-tide.apk [Android, as a number: 36]
# The app has to be made with ANDROID_CPU=x86_64. Needs Python with Pillow, ANDROID_HOME and a computer that can run Android (/dev/kvm).
set -euo pipefail
cd "$(dirname "$0")/.."
apk="$1"
level="${2:-36}"
work=build/emulator
rm -rf "$work"
mkdir -p "$work"
tools="$ANDROID_HOME/cmdline-tools/latest/bin"
image="system-images;android-$level;google_apis;x86_64"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$PWD/$work/avd"
mkdir -p "$ANDROID_AVD_HOME"
(yes || true) | "$tools/sdkmanager" --licenses > /dev/null 2>&1 || true
"$tools/sdkmanager" "emulator" "platform-tools" "$image" > "$work/sdk.log" 2>&1 || { tail -20 "$work/sdk.log"; exit 1; }
echo no | "$tools/avdmanager" create avd --force --name teacup --package "$image" --device pixel_6 > "$work/avd.log" 2>&1 || { cat "$work/avd.log"; exit 1; }
# Fewer dots than a real phone, because the processor draws each of them.
printf 'hw.ramSize=4096\nhw.keyboard=no\nhw.lcd.width=360\nhw.lcd.height=800\nhw.lcd.density=160\n' >> "$ANDROID_AVD_HOME/teacup.avd/config.ini"

emulator -avd teacup -no-window -no-audio -no-boot-anim -no-snapshot -no-metrics -gpu swiftshader_indirect -accel on > "$work/emulator.log" 2>&1 &
phone=$!
# The pictures, small, as words in the log: a cloud session can read that and can't fetch what a run keeps.
pictures() {
  python3 - "$work" <<'PY' || true
import base64, io, sys
from pathlib import Path
from PIL import Image
for path in sorted(Path(sys.argv[1]).glob("*.png")):
    small = Image.open(path).convert("RGB")
    small.thumbnail((400, 640))
    out = io.BytesIO()
    small.save(out, "JPEG", quality=70)
    print(f"PICTURE {path.stem} {base64.b64encode(out.getvalue()).decode()}")
PY
}
tidy() { pictures; adb emu kill > /dev/null 2>&1 || true; kill $phone 2> /dev/null || true; rm -rf "$ANDROID_AVD_HOME"; }
trap tidy EXIT
booted=no
for _ in $(seq 150); do
  if [ "$(timeout 10 adb shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = 1 ]; then booted=yes; break; fi
  kill -0 $phone 2> /dev/null || break
  sleep 2
done
[ $booted = yes ] || { tail -40 "$work/emulator.log"; echo "::error::The pretend phone did not start"; exit 1; }
adb shell settings put secure immersive_mode_confirmations confirmed  # The phone's own words about how to leave a full screen.
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.hole || true  # A hole for the camera, to keep clear of.
timeout 600 adb install -r "$apk"
id="$(adb shell pm list packages com.teacuptide | tr -d '\r' | sed -n 's/^package://p' | head -1)"

seen() { timeout 60 adb exec-out screencap -p > "$work/$1.png" || true; }
running() { adb shell pidof "$id" | tr -d '\r' || true; }
drawn() {  # Something is on the screen: not one colour all over.
  for _ in $(seq 12); do
    seen "$1"
    if python3 -c 'import sys; from PIL import Image; sys.exit(max(b - a for a, b in Image.open(sys.argv[1]).convert("RGB").getextrema()) < 40)' "$work/$1.png"; then return 0; fi
    sleep 8
  done
  return 1
}
in_front() { adb shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q "$id"; }
fail() {
  seen failed
  echo "::error::$1"
  grep -E "godot|DEBUG|AndroidRuntime|ActivityManager.*$id" "$work/log.txt" | tail -60 || true
  exit 1
}
opened() {  # $1: how often the home must have been opened by now.
  adb shell monkey -p "$id" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
  for _ in $(seq 200); do
    if [ "$(grep -c "The home is open" "$work/log.txt")" -ge "$1" ]; then return 0; fi
    sleep 2
  done
  return 1
}
adb logcat -c || true
adb logcat -v time > "$work/log.txt" 2>&1 &

begun=$SECONDS
opened 1 || fail "The game did not open"
echo "ok      the game opened after $((SECONDS - begun)) s here"
sleep 90  # The picture from the start goes slowly here.
[ -n "$(running)" ] || fail "The game ended by itself"
drawn open || fail "Nothing is drawn"
adb shell input tap 360 900
sleep 10
seen touched
in_front || fail "The game is not in front"
echo "ok      it is still there a minute later"

adb shell input keyevent KEYCODE_BACK
sleep 8
if in_front; then fail "Back did not put the game away"; fi
[ -n "$(running)" ] || fail "Back ended the game, instead of putting it away"
echo "ok      Back puts it away and it goes on"
adb shell monkey -p "$id" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
sleep 10
in_front || fail "The game did not come back"
drawn back || fail "Nothing is drawn after it came back"
echo "ok      it comes back, and draws"

adb shell am force-stop "$id"
sleep 3
opened 2 || fail "The game did not open a second time"
sleep 20
drawn again || fail "Nothing is drawn the second time"
echo "ok      it opens a second time"
grep -m3 -iE "godot.*(vulkan|opengl)" "$work/log.txt" | cut -c1-200 || echo "It didn't say what it draws with"
if grep -E "SCRIPT ERROR|Fatal signal|FATAL EXCEPTION" "$work/log.txt" | grep -v "com.android\|com.google" ; then fail "Something in the game went wrong"; fi
echo "ok      no script went wrong"
