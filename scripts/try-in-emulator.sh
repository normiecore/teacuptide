#!/bin/bash
# Plays the finished Android app in a phone that a Linux computer pretends to be. Fails if the game doesn't open, if a script
# in it goes wrong, if the phone's own Back doesn't put it away, or if the home isn't there the next time. It says nothing
# about speed or heat: everything is drawn by the computer's processor here.
#   scripts/try-in-emulator.sh build/android/teacup-tide.apk [Android, as a number: 36]
# The app has to be made with ANDROID_CPU=x86_64. Needs Python with Pillow, ANDROID_HOME and a computer that can run Android (/dev/kvm).
set -euo pipefail
cd "$(dirname "$0")/.."
apk="$1"
source scripts/emulator.sh "${2:-}"
id="$(put_in "$apk")"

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
grep -q "Our server for friends: yes" "$work/log.txt" || fail "The game doesn't reach for friends by way of our server"
echo "ok      friends are found by way of our server"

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
